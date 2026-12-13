package finance

import (
	"context"
	"errors"
	"strings"
	"time"
	"unicode/utf8"

	"gorm.io/gorm"

	"rantauplus/backend/database/entities"
	domain "rantauplus/backend/internal/domain/finance"
)

const (
	frequencyWeekly  = "WEEKLY"
	frequencyMonthly = "MONTHLY"
	maxDueDaysAhead  = 366
)

var (
	errObligationNotFound = errors.New("tagihan tidak ditemukan")
	errObligationPaid     = errors.New("tagihan sudah lunas")
)

type obligationValidation string

func (e obligationValidation) Error() string { return string(e) }

type obligationInput struct {
	Name      string  `json:"name"`
	Amount    int64   `json:"amount"`
	DueDate   string  `json:"due_date"`
	Note      *string `json:"note"`
	Frequency *string `json:"frequency"`
}

// obligationPatch changes only the fields that are sent; null clears the note or repetition.
type obligationPatch struct {
	Name      *string        `json:"name"`
	Amount    *int64         `json:"amount"`
	DueDate   *string        `json:"due_date"`
	Note      optionalString `json:"note"`
	Frequency optionalString `json:"frequency"`
}

type obligationItem struct {
	ID        string  `json:"id"`
	Name      string  `json:"name"`
	Amount    int64   `json:"amount"`
	DueDate   string  `json:"due_date"`
	Note      *string `json:"note"`
	Frequency *string `json:"frequency"`
	Status    string  `json:"status"`
	// PaidDate and PaidTransactionID are set once the bill is paid.
	PaidDate          *string `json:"paid_date"`
	PaidTransactionID *string `json:"paid_transaction_id"`
	// FromSetup marks an obligation managed by Financial Setup, which keeps it
	// due by the next income date.
	FromSetup bool `json:"from_setup"`
}

type obligationPage struct {
	Items        []obligationItem `json:"items"`
	TotalPending int64            `json:"total_pending"`
}

type savedObligation struct {
	Obligation obligationItem  `json:"obligation"`
	Summary    *domain.Summary `json:"summary"`
}

type obligationPayment struct {
	Obligation  obligationItem  `json:"obligation"`
	Transaction transactionItem `json:"transaction"`
	// Next is the following occurrence of a recurring bill.
	Next    *obligationItem `json:"next"`
	Summary *domain.Summary `json:"summary"`
}

type ObligationService struct {
	db *gorm.DB
}

func NewObligationService(db *gorm.DB) *ObligationService { return &ObligationService{db: db} }

func optionalText(value *string) *string {
	if value == nil {
		return nil
	}
	text := strings.TrimSpace(*value)
	if text == "" {
		return nil
	}
	return &text
}

func normalizeObligation(input obligationInput, today string) (obligationInput, error) {
	input.Name = strings.TrimSpace(input.Name)
	if input.Name == "" || utf8.RuneCountInString(input.Name) > 100 || strings.ContainsRune(input.Name, 0) {
		return input, obligationValidation("Isi nama tagihan, maksimal 100 karakter.")
	}
	if input.Amount <= 0 {
		return input, obligationValidation("Nominal tagihan harus lebih dari 0.")
	}
	if !validDate(input.DueDate) {
		return input, obligationValidation("Jatuh tempo harus berformat YYYY-MM-DD.")
	}
	limit, _ := time.Parse(setupDateLayout, today)
	if input.DueDate > limit.AddDate(0, 0, maxDueDaysAhead).Format(setupDateLayout) {
		return input, obligationValidation("Jatuh tempo maksimal satu tahun dari hari ini.")
	}
	input.Note = optionalText(input.Note)
	if input.Note != nil && (utf8.RuneCountInString(*input.Note) > maxNoteLength || strings.ContainsRune(*input.Note, 0)) {
		return input, obligationValidation("Catatan tagihan maksimal 200 karakter.")
	}
	input.Frequency = optionalText(input.Frequency)
	if input.Frequency != nil && *input.Frequency != frequencyWeekly && *input.Frequency != frequencyMonthly {
		return input, obligationValidation("Pengulangan harus WEEKLY, MONTHLY, atau kosong.")
	}
	return input, nil
}

// nextDueDate moves a due date one week or one month ahead. A monthly date
// past the end of the next month moves to its last day.
func nextDueDate(due, frequency string) string {
	date, _ := time.Parse(setupDateLayout, due)
	if frequency == frequencyWeekly {
		return date.AddDate(0, 0, 7).Format(setupDateLayout)
	}
	firstOfNext := time.Date(date.Year(), date.Month()+1, 1, 0, 0, 0, 0, time.UTC)
	lastDay := firstOfNext.AddDate(0, 1, -1).Day()
	return time.Date(firstOfNext.Year(), firstOfNext.Month(), min(date.Day(), lastDay), 0, 0, 0, 0, time.UTC).Format(setupDateLayout)
}

// checkSetupDue keeps a setup obligation due by the active period's next
// income, as Financial Setup requires, so the setup form can still save it.
func checkSetupDue(db *gorm.DB, userID, today string, input obligationInput) error {
	period, err := activePeriod(db, userID, today)
	if err != nil || period == nil {
		return err
	}
	if input.DueDate > period.NextIncomeDate.Time.Format(setupDateLayout) {
		return obligationValidation("Jatuh tempo kewajiban dari Financial Setup harus pada atau sebelum tanggal pemasukan berikutnya.")
	}
	return nil
}

func (s *ObligationService) list(ctx context.Context, userID, today, status string) (obligationPage, error) {
	result := obligationPage{Items: []obligationItem{}}
	if status != "" && status != string(entities.ObligationStatusPending) && status != string(entities.ObligationStatusPaid) {
		return result, obligationValidation("Filter status harus PENDING atau PAID.")
	}
	db := s.db.WithContext(ctx)
	period, err := activePeriod(db, userID, today)
	if err != nil {
		return result, err
	}
	periodID := ""
	if period != nil {
		periodID = period.ID.String()
	}
	result.Items, err = listObligations(db, userID, periodID, status)
	for _, item := range result.Items {
		if item.Status == string(entities.ObligationStatusPending) {
			result.TotalPending += item.Amount
		}
	}
	return result, err
}

func (s *ObligationService) create(ctx context.Context, userID, today string, input obligationInput) (savedObligation, error) {
	var result savedObligation
	draft, err := normalizeObligation(input, today)
	if err != nil {
		return result, err
	}
	err = s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		item, err := insertObligation(tx, userID, draft)
		if err != nil {
			return err
		}
		result.Obligation = item
		result.Summary, err = periodSummary(tx, userID, today)
		return err
	})
	return result, err
}

// lockUserObligation reads one of the user's bills and locks it until the database
// transaction ends.
func lockUserObligation(db *gorm.DB, userID, id string) (*obligationItem, error) {
	id, ok := validUUID(id)
	if !ok {
		return nil, errObligationNotFound
	}
	item, err := lockObligation(db, userID, id)
	if err == nil && item == nil {
		err = errObligationNotFound
	}
	return item, err
}

// update changes a bill that is not paid yet.
func (s *ObligationService) update(ctx context.Context, userID, today, id string, patch obligationPatch) (savedObligation, error) {
	var result savedObligation
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		item, err := lockUserObligation(tx, userID, id)
		if err != nil {
			return err
		}
		if item.Status == string(entities.ObligationStatusPaid) {
			return errObligationPaid
		}
		merged := obligationInput{Name: item.Name, Amount: item.Amount, DueDate: item.DueDate, Note: item.Note, Frequency: item.Frequency}
		if patch.Name != nil {
			merged.Name = *patch.Name
		}
		if patch.Amount != nil {
			merged.Amount = *patch.Amount
		}
		if patch.DueDate != nil {
			merged.DueDate = *patch.DueDate
		}
		if patch.Note.Set {
			merged.Note = patch.Note.Value
		}
		if patch.Frequency.Set {
			merged.Frequency = patch.Frequency.Value
		}
		draft, err := normalizeObligation(merged, today)
		if err != nil {
			return err
		}
		if item.FromSetup {
			if err := checkSetupDue(tx, userID, today, draft); err != nil {
				return err
			}
		}
		if err := updateObligation(tx, userID, item.ID, draft); err != nil {
			return err
		}
		item.Name, item.Amount, item.DueDate, item.Note, item.Frequency = draft.Name, draft.Amount, draft.DueDate, draft.Note, draft.Frequency
		result.Obligation = *item
		result.Summary, err = periodSummary(tx, userID, today)
		return err
	})
	return result, err
}

// remove deletes a bill. The expense of a paid bill stays in the history.
func (s *ObligationService) remove(ctx context.Context, userID, today, id string) (*domain.Summary, error) {
	var summary *domain.Summary
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		item, err := lockUserObligation(tx, userID, id)
		if err != nil {
			return err
		}
		if err := deleteObligation(tx, userID, item.ID); err != nil {
			return err
		}
		summary, err = periodSummary(tx, userID, today)
		return err
	})
	return summary, err
}

// pay marks a bill as paid in one database transaction: it records the
// expense in the active period under "Tagihan", links it to the bill, and
// schedules the next occurrence of a recurring bill. The row lock makes a
// second, concurrent payment see the bill as paid.
func (s *ObligationService) pay(ctx context.Context, userID, today, id string) (obligationPayment, error) {
	var result obligationPayment
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		item, err := lockUserObligation(tx, userID, id)
		if err != nil {
			return err
		}
		if item.Status == string(entities.ObligationStatusPaid) {
			return errObligationPaid
		}
		period, err := activePeriod(tx, userID, today)
		if err != nil {
			return err
		}
		if period == nil {
			return errSetupRequired
		}
		category, err := billCategory(tx)
		if err != nil {
			return err
		}
		name := item.Name
		payment, err := insertTransaction(tx, userID, period.ID.String(), transactionInput{
			Type: string(entities.TransactionTypeExpense), Amount: item.Amount, CategoryID: category.ID, Date: today, Note: &name,
		}, *category)
		if err != nil {
			return err
		}
		if err := markObligationPaid(tx, userID, item.ID, payment.ID); err != nil {
			return err
		}
		payment.ObligationPayment = true
		item.Status, item.PaidDate, item.PaidTransactionID = string(entities.ObligationStatusPaid), &payment.Date, &payment.ID
		result.Obligation, result.Transaction = *item, payment

		if item.Frequency != nil {
			next, err := insertObligation(tx, userID, obligationInput{
				Name: item.Name, Amount: item.Amount, DueDate: nextDueDate(item.DueDate, *item.Frequency),
				Note: item.Note, Frequency: item.Frequency,
			})
			if err != nil {
				return err
			}
			result.Next = &next
		}
		result.Summary, err = periodSummary(tx, userID, today)
		return err
	})
	return result, err
}
