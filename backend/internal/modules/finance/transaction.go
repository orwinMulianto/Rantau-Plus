package finance

import (
	"context"
	"encoding/json"
	"errors"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/jackc/pgx/v5/pgtype"
	"gorm.io/gorm"

	"rantauplus/backend/database/entities"
	domain "rantauplus/backend/internal/domain/finance"
)

const (
	transactionPageSize = 50
	maxNoteLength       = 200
	maxQueryLength      = 100
)

var (
	errSetupRequired       = errors.New("periode aktif belum ada")
	errTransactionNotFound = errors.New("transaksi tidak ditemukan")
	errPeriodClosed        = errors.New("transaksi berada di periode sebelumnya")
	errObligationPayment   = errors.New("transaksi pelunasan kewajiban")
)

type transactionValidation string

func (e transactionValidation) Error() string { return string(e) }

type transactionInput struct {
	Type       string  `json:"type"`
	Amount     int64   `json:"amount"`
	CategoryID string  `json:"category_id"`
	Date       string  `json:"date"`
	Note       *string `json:"note"`
}

// transactionPatch changes only the fields that are sent.
type transactionPatch struct {
	Type       *string        `json:"type"`
	Amount     *int64         `json:"amount"`
	CategoryID *string        `json:"category_id"`
	Date       *string        `json:"date"`
	Note       optionalString `json:"note"`
}

// optionalString tells a missing field (keep it) from a sent one, including
// null, which clears it.
type optionalString struct {
	Set   bool
	Value *string
}

func (n *optionalString) UnmarshalJSON(data []byte) error {
	n.Set = true
	return json.Unmarshal(data, &n.Value)
}

type categoryItem struct {
	ID        string `json:"id"`
	Name      string `json:"name"`
	Type      string `json:"type"`
	IsDefault bool   `json:"is_default"`
}

type transactionCategory struct {
	ID   string `json:"id"`
	Name string `json:"name"`
}

type transactionItem struct {
	ID       string              `json:"id"`
	Type     string              `json:"type"`
	Amount   int64               `json:"amount"`
	Date     string              `json:"date"`
	Note     *string             `json:"note"`
	Title    string              `json:"title"`
	Category transactionCategory `json:"category"`
	// ObligationPayment marks the payment of an obligation, which cannot be deleted.
	ObligationPayment bool `json:"obligation_payment"`
}

type transactionPage struct {
	Items   []transactionItem `json:"items"`
	Page    int               `json:"page"`
	HasMore bool              `json:"has_more"`
}

type savedTransaction struct {
	Transaction transactionItem `json:"transaction"`
	Summary     *domain.Summary `json:"summary"`
}

type transactionFilter struct {
	Type       string
	CategoryID string
	Text       string // Matched against the note and category name.
	Amount     *int64 // Set when the query is a rupiah amount.
	Page       int
}

type TransactionService struct {
	db *gorm.DB
}

func NewTransactionService(db *gorm.DB) *TransactionService { return &TransactionService{db: db} }

// transactionTitle follows the design: the note, or the category name without one.
func transactionTitle(note *string, category string) string {
	if note != nil && *note != "" {
		return *note
	}
	return category
}

func validUUID(value string) (string, bool) {
	var id pgtype.UUID
	if err := id.Scan(value); err != nil || !id.Valid {
		return "", false
	}
	return id.String(), true
}

func validDate(value string) bool {
	date, err := time.Parse(setupDateLayout, value)
	return err == nil && date.Format(setupDateLayout) == value
}

// normalizeTransaction checks the request on its own; the period and category
// are checked against the database afterwards.
func normalizeTransaction(input transactionInput, today string) (transactionInput, error) {
	if input.Type != string(entities.TransactionTypeIncome) && input.Type != string(entities.TransactionTypeExpense) {
		return input, transactionValidation("Jenis transaksi harus INCOME atau EXPENSE.")
	}
	if input.Amount <= 0 {
		return input, transactionValidation("Nominal harus lebih dari 0.")
	}
	id, ok := validUUID(input.CategoryID)
	if !ok {
		return input, transactionValidation("Pilih kategori yang valid.")
	}
	input.CategoryID = id
	if input.Date == "" {
		input.Date = today
	}
	if !validDate(input.Date) {
		return input, transactionValidation("Tanggal transaksi harus berformat YYYY-MM-DD.")
	}
	if input.Date > today {
		return input, transactionValidation("Tanggal transaksi tidak boleh di masa depan.")
	}
	if input.Note != nil {
		note := strings.TrimSpace(*input.Note)
		if utf8.RuneCountInString(note) > maxNoteLength || strings.ContainsRune(note, 0) {
			return input, transactionValidation("Catatan maksimal 200 karakter.")
		}
		input.Note = &note
		if note == "" {
			input.Note = nil
		}
	}
	return input, nil
}

// parseAmountQuery reads "25000", "25.000", or "Rp25.000" as a rupiah amount.
func parseAmountQuery(query string) (int64, bool) {
	value := strings.TrimSpace(query)
	if len(value) >= 2 && strings.EqualFold(value[:2], "rp") {
		value = strings.TrimSpace(value[2:])
	}
	value = strings.ReplaceAll(value, ".", "")
	if value == "" || strings.TrimLeft(value, "0123456789") != "" {
		return 0, false
	}
	amount, err := strconv.ParseInt(value, 10, 64)
	return amount, err == nil
}

func parseTransactionFilter(kind, categoryID, query, page string) (transactionFilter, error) {
	filter := transactionFilter{Type: kind, Page: 1}
	if kind != "" && kind != string(entities.TransactionTypeIncome) && kind != string(entities.TransactionTypeExpense) {
		return filter, transactionValidation("Filter jenis harus INCOME atau EXPENSE.")
	}
	if categoryID != "" {
		id, ok := validUUID(categoryID)
		if !ok {
			return filter, transactionValidation("Filter kategori tidak valid.")
		}
		filter.CategoryID = id
	}
	filter.Text = strings.TrimSpace(query)
	if utf8.RuneCountInString(filter.Text) > maxQueryLength || strings.ContainsRune(filter.Text, 0) {
		return filter, transactionValidation("Kata pencarian maksimal 100 karakter.")
	}
	if amount, ok := parseAmountQuery(filter.Text); ok {
		filter.Amount = &amount
	}
	if page != "" {
		number, err := strconv.Atoi(page)
		if err != nil || number < 1 || number > 10_000 {
			return filter, transactionValidation("Nomor halaman tidak valid.")
		}
		filter.Page = number
	}
	return filter, nil
}

func (s *TransactionService) categories(ctx context.Context, userID string) ([]categoryItem, error) {
	return listCategories(s.db.WithContext(ctx), userID)
}

func (s *TransactionService) list(ctx context.Context, userID, today string, filter transactionFilter) (transactionPage, error) {
	result := transactionPage{Items: []transactionItem{}, Page: filter.Page}
	db := s.db.WithContext(ctx)
	period, err := activePeriod(db, userID, today)
	if err != nil || period == nil {
		return result, err
	}
	items, err := listTransactions(db, userID, period.ID.String(), filter, transactionPageSize+1)
	if err != nil {
		return result, err
	}
	if len(items) > transactionPageSize {
		result.HasMore, items = true, items[:transactionPageSize]
	}
	result.Items = items
	return result, nil
}

// record saves a transaction in the active period and returns the new summary.
// Both happen in one database transaction, so a total the Financial Engine
// cannot calculate is never stored.
func (s *TransactionService) record(ctx context.Context, userID, today string, input transactionInput) (savedTransaction, error) {
	var result savedTransaction
	draft, err := normalizeTransaction(input, today)
	if err != nil {
		return result, err
	}
	err = s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		period, err := activePeriod(tx, userID, today)
		if err != nil {
			return err
		}
		if period == nil {
			return errSetupRequired
		}
		category, err := checkDraft(tx, userID, period, draft)
		if err != nil {
			return err
		}
		item, err := insertTransaction(tx, userID, period.ID.String(), draft, *category)
		if err != nil {
			return err
		}
		result.Transaction = item
		result.Summary, err = periodSummary(tx, userID, today)
		return err
	})
	return result, err
}

// checkDraft checks a normalized draft against the period and returns its category.
func checkDraft(db *gorm.DB, userID string, period *entities.FinancialPeriod, draft transactionInput) (*categoryItem, error) {
	if draft.Date < period.StartDate.Time.Format(setupDateLayout) {
		return nil, transactionValidation("Tanggal transaksi tidak boleh sebelum awal periode.")
	}
	category, err := findCategory(db, userID, draft.CategoryID, draft.Type)
	if err == nil && category == nil {
		err = transactionValidation("Kategori tidak ditemukan atau tidak sesuai dengan jenis transaksi.")
	}
	return category, err
}

// lockEditable locks one of the user's transactions in the active period.
func lockEditable(db *gorm.DB, userID, today, id string) (*transactionRow, *entities.FinancialPeriod, error) {
	id, ok := validUUID(id)
	if !ok {
		return nil, nil, errTransactionNotFound
	}
	row, err := lockTransaction(db, userID, id)
	if err != nil {
		return nil, nil, err
	}
	if row == nil {
		return nil, nil, errTransactionNotFound
	}
	period, err := activePeriod(db, userID, today)
	if err != nil {
		return nil, nil, err
	}
	if period == nil || period.ID.String() != row.PeriodID {
		return nil, nil, errPeriodClosed
	}
	return row, period, nil
}

// update applies a patch to a transaction of the active period and returns the
// new summary. An obligation payment keeps its type, amount, category, and
// date, so only its note may change.
func (s *TransactionService) update(ctx context.Context, userID, today, id string, patch transactionPatch) (savedTransaction, error) {
	var result savedTransaction
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		row, period, err := lockEditable(tx, userID, today, id)
		if err != nil {
			return err
		}
		merged := transactionInput{Type: row.Type, Amount: row.Amount, CategoryID: row.CategoryID, Date: row.Date, Note: row.Note}
		if patch.Type != nil {
			merged.Type = *patch.Type
		}
		if patch.Amount != nil {
			merged.Amount = *patch.Amount
		}
		if patch.CategoryID != nil {
			merged.CategoryID = *patch.CategoryID
		}
		if patch.Date != nil {
			if *patch.Date == "" {
				return transactionValidation("Tanggal transaksi harus berformat YYYY-MM-DD.")
			}
			merged.Date = *patch.Date
		}
		if patch.Note.Set {
			merged.Note = patch.Note.Value
		}
		draft, err := normalizeTransaction(merged, today)
		if err != nil {
			return err
		}
		if row.ObligationPayment && (draft.Type != row.Type || draft.Amount != row.Amount ||
			draft.CategoryID != row.CategoryID || draft.Date != row.Date) {
			return errObligationPayment
		}
		category, err := checkDraft(tx, userID, period, draft)
		if err != nil {
			return err
		}
		if err := updateTransaction(tx, userID, row.ID, draft, *category); err != nil {
			return err
		}
		updated := transactionRow{
			ID: row.ID, Type: draft.Type, Amount: draft.Amount, Date: draft.Date, Note: draft.Note,
			CategoryID: category.ID, CategoryName: category.Name, ObligationPayment: row.ObligationPayment,
		}
		result.Transaction = updated.item()
		result.Summary, err = periodSummary(tx, userID, today)
		return err
	})
	return result, err
}

// remove deletes a transaction of the active period and returns the new summary.
// Obligation payments stay, because the obligation points to them.
func (s *TransactionService) remove(ctx context.Context, userID, today, id string) (*domain.Summary, error) {
	var summary *domain.Summary
	err := s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		row, _, err := lockEditable(tx, userID, today, id)
		if err != nil {
			return err
		}
		if row.ObligationPayment {
			return errObligationPayment
		}
		if err := deleteTransaction(tx, userID, row.ID); err != nil {
			return err
		}
		summary, err = periodSummary(tx, userID, today)
		return err
	})
	return summary, err
}
