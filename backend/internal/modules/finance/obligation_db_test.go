package finance

import (
	"errors"
	"os"
	"strings"
	"sync"
	"testing"
)

// Bills must count toward the summary, survive a setup save, and be paid
// exactly once in one database transaction that records the expense and
// schedules the next occurrence of a recurring bill.
func TestObligationLifecycle(t *testing.T) {
	dsn := os.Getenv("FINANCE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set FINANCE_TEST_DATABASE_URL to run against PostgreSQL")
	}
	ctx := t.Context()
	db := financeTestDB(t, dsn)
	bills := NewObligationService(db)
	transactions := NewTransactionService(db)
	const today = "2026-11-11"

	owner := createFinanceUser(t, db, "tagihan@example.test")
	other := createFinanceUser(t, db, "tagihan-lain@example.test")
	createPeriod(t, db, owner) // 2.300.000 opening, 150.000 reserve, next income 2026-12-01.

	note, monthly := "Indihome", "MONTHLY"
	internet, err := bills.create(ctx, owner, today, obligationInput{Name: "Internet", Amount: 100_000, DueDate: "2026-11-20", Note: &note, Frequency: &monthly})
	if err != nil || internet.Obligation.Status != "PENDING" || internet.Summary == nil || internet.Summary.UnpaidObligations != 100_000 {
		t.Fatalf("new bill not counted: %+v, %v", internet, err)
	}
	later, err := bills.create(ctx, owner, today, obligationInput{Name: "Kos Desember", Amount: 500_000, DueDate: "2026-12-05"})
	if err != nil || later.Summary.UnpaidObligations != 100_000 {
		t.Fatalf("a bill due after the next income must not reduce this period: %+v, %v", later.Summary, err)
	}
	var invalid obligationValidation
	if _, err := bills.create(ctx, owner, today, obligationInput{Name: "", Amount: 1, DueDate: today}); !errors.As(err, &invalid) {
		t.Errorf("invalid bill accepted: %v", err)
	}

	// Saving setup replaces setup obligations only; bills from this API stay.
	if _, err := NewSetupService(db).save(ctx, owner, today, setupInput{OpeningBalance: 2_300_000, NextIncomeDate: "2026-12-01",
		ReserveAmount: 150_000, Obligations: []setupObligation{{Name: "Listrik", Amount: 50_000}}}); err != nil {
		t.Fatal(err)
	}
	page, err := bills.list(ctx, owner, today, "")
	if err != nil || len(page.Items) != 3 || page.TotalPending != 650_000 {
		t.Fatalf("setup save removed bills: %+v, %v", page, err)
	}
	var listrik obligationItem
	for _, item := range page.Items {
		if item.Name == "Listrik" {
			listrik = item
		}
	}
	if !listrik.FromSetup || listrik.DueDate != "2026-12-01" {
		t.Fatalf("setup obligation not listed: %+v", page.Items)
	}

	amount := int64(120_000)
	changed, err := bills.update(ctx, owner, today, internet.Obligation.ID, obligationPatch{Amount: &amount, Frequency: optionalString{Set: true}})
	if err != nil || changed.Obligation.Amount != 120_000 || changed.Obligation.Frequency != nil || changed.Obligation.Note == nil ||
		changed.Summary.UnpaidObligations != 170_000 {
		t.Fatalf("bill change not reflected: %+v, %v", changed, err)
	}
	if _, err := bills.update(ctx, owner, today, internet.Obligation.ID, obligationPatch{Frequency: optionalString{Set: true, Value: &monthly}}); err != nil {
		t.Fatal(err)
	}
	afterIncome := "2026-12-10"
	if _, err := bills.update(ctx, owner, today, listrik.ID, obligationPatch{DueDate: &afterIncome}); !errors.As(err, &invalid) {
		t.Errorf("a setup obligation must stay due by the next income: %v", err)
	}

	// Two taps on "Tandai Lunas" at once must record one payment.
	var wait sync.WaitGroup
	results := make([]obligationPayment, 2)
	failures := make([]error, 2)
	for i := range 2 {
		wait.Go(func() { results[i], failures[i] = bills.pay(ctx, owner, today, internet.Obligation.ID) })
	}
	wait.Wait()
	paid := results[0]
	if failures[0] != nil {
		paid = results[1]
	}
	if (failures[0] == nil) == (failures[1] == nil) || !(errors.Is(failures[0], errObligationPaid) || errors.Is(failures[1], errObligationPaid)) {
		t.Fatalf("exactly one payment must succeed: %v, %v", failures[0], failures[1])
	}
	if paid.Obligation.Status != "PAID" || paid.Obligation.PaidDate == nil || *paid.Obligation.PaidDate != today ||
		paid.Transaction.Amount != 120_000 || paid.Transaction.Title != "Internet" || paid.Transaction.Category.Name != "Tagihan" ||
		!paid.Transaction.ObligationPayment {
		t.Fatalf("payment not recorded: %+v", paid)
	}
	if paid.Summary.AvailableFunds != 1_980_000 || paid.Summary.UnpaidObligations != 50_000 || paid.Summary.SpentToday != 0 {
		t.Fatalf("paying a counted bill must not change available funds or today's spending: %+v", paid.Summary)
	}
	if paid.Next == nil || paid.Next.DueDate != "2026-12-20" || paid.Next.Status != "PENDING" || paid.Next.Amount != 120_000 ||
		paid.Next.Frequency == nil || *paid.Next.Frequency != "MONTHLY" || paid.Next.Note == nil || paid.Next.FromSetup {
		t.Fatalf("next monthly bill not scheduled: %+v", paid.Next)
	}

	if _, err := bills.update(ctx, owner, today, internet.Obligation.ID, obligationPatch{Amount: &amount}); !errors.Is(err, errObligationPaid) {
		t.Errorf("a paid bill must not change: %v", err)
	}
	if _, err := transactions.remove(ctx, owner, today, paid.Transaction.ID); !errors.Is(err, errObligationPayment) {
		t.Errorf("the payment transaction must stay: %v", err)
	}

	paidPage, err := bills.list(ctx, owner, today, "PAID")
	if err != nil || len(paidPage.Items) != 1 || paidPage.Items[0].ID != internet.Obligation.ID {
		t.Fatalf("paid filter: %+v, %v", paidPage, err)
	}
	pending, err := bills.list(ctx, owner, today, "PENDING")
	if err != nil || len(pending.Items) != 3 || pending.Items[0].Name != "Listrik" || pending.Items[2].ID != paid.Next.ID ||
		pending.TotalPending != 670_000 {
		t.Fatalf("pending filter must sort by due date: %+v, %v", pending, err)
	}

	if _, err := bills.pay(ctx, other, today, paid.Next.ID); !errors.Is(err, errObligationNotFound) {
		t.Errorf("another user paid the bill: %v", err)
	}
	if _, err := bills.remove(ctx, other, today, paid.Next.ID); !errors.Is(err, errObligationNotFound) {
		t.Errorf("another user deleted the bill: %v", err)
	}
	if page, err := bills.list(ctx, other, today, ""); err != nil || len(page.Items) != 0 {
		t.Errorf("another user sees foreign bills: %+v, %v", page, err)
	}
	foreign, err := bills.create(ctx, other, today, obligationInput{Name: "Pulsa", Amount: 20_000, DueDate: today})
	if err != nil || foreign.Summary != nil {
		t.Fatalf("a bill without a period: %+v, %v", foreign, err)
	}
	if _, err := bills.pay(ctx, other, today, foreign.Obligation.ID); !errors.Is(err, errSetupRequired) {
		t.Errorf("paying without a period must need setup: %v", err)
	}

	// Migration 000006 guards the new columns in the database as well.
	for constraint, column := range map[string]string{
		"obligations_frequency_check": "frequency = 'DAILY'",
		"obligations_note_check":      "note = repeat('a', 201)",
	} {
		err := db.Exec("UPDATE obligations SET "+column+" WHERE id = ?::text::uuid", paid.Next.ID).Error
		if err == nil || !strings.Contains(err.Error(), constraint) {
			t.Errorf("%s not enforced: %v", constraint, err)
		}
	}

	// Deleting a paid bill keeps its expense in the history as a normal transaction.
	if _, err := bills.remove(ctx, owner, today, internet.Obligation.ID); err != nil {
		t.Fatal(err)
	}
	history, err := transactions.list(ctx, owner, today, transactionFilter{Page: 1})
	if err != nil || len(history.Items) != 1 || history.Items[0].ID != paid.Transaction.ID || history.Items[0].ObligationPayment {
		t.Fatalf("payment transaction after deleting the bill: %+v, %v", history.Items, err)
	}
}
