package reminder

import (
	"context"
	"crypto/rand"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"

	"gorm.io/gorm"
	"rantauplus/backend/database"
	"rantauplus/backend/database/postgres"
)

func TestReminderReplayClockPostgres(t *testing.T) {
	dsn := os.Getenv("REMINDER_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set REMINDER_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := reminderClockDB(t, dsn)
	var user string
	if err := db.Raw(`INSERT INTO users(name,email,password_hash) VALUES ('Synthetic','clock@example.test','unused') RETURNING id::text`).Row().Scan(&user); err != nil {
		t.Fatal(err)
	}
	now := time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)
	svc := NewService(db)
	svc.now = func() time.Time { return now }
	input := createInput{Title: " Study ", Category: "STUDY", DueAt: now.Add(2*time.Hour + 123456789*time.Nanosecond), LeadMinutes: 15}
	key := "73c66ea8-b684-4fca-90df-10b5ae86926a"
	first, created, err := svc.create(t.Context(), user, "Asia/Makassar", key, input)
	if err != nil || !created || first.DueAt.Nanosecond() != 123456000 {
		t.Fatalf("create precision: %+v created=%t err=%v", first, created, err)
	}
	// Advance the injected clock, not wall-clock sleeps: valid replay must still work.
	now = now.Add(48 * time.Hour)
	again, created, err := svc.create(t.Context(), user, "Asia/Makassar", key, input)
	if err != nil || created || again.ID != first.ID {
		t.Fatalf("legit replay rejected after due: created=%t err=%v", created, err)
	}
	otherKey := "73c66ea8-b684-4fca-90df-10b5ae86926b"
	if _, _, err := svc.create(t.Context(), user, "Asia/Makassar", otherKey, input); err != errInvalid {
		t.Fatal("past new create must fail")
	}
	if err := db.Exec(`UPDATE reminders SET status='COMPLETED',completed_at=NULL WHERE id=?::uuid`, first.ID).Error; err != nil {
		t.Fatal(err)
	}
	legacy, err := svc.complete(t.Context(), user, first.ID)
	if err != nil || legacy.CompletedAt != nil {
		t.Fatal("legacy completion time was invented")
	}
	if err := svc.remove(t.Context(), user, first.ID); err != nil {
		t.Fatal(err)
	}
	if _, _, err := svc.create(t.Context(), user, "Asia/Makassar", key, input); err != errConflict {
		t.Fatal("deleted key resurrected")
	}
	t.Log("nanosecond request replay canonicalizes to PostgreSQL microseconds; past-due replay works via fixed clock; new past create rejected; legacy completion unknown preserved; deleted key blocked")
}

func reminderClockDB(t *testing.T, dsn string) *gorm.DB {
	t.Helper()
	ctx, cancel := context.WithTimeout(t.Context(), 20*time.Second)
	defer cancel()
	admin, err := postgres.Open(ctx, dsn)
	if err != nil {
		t.Fatal(err)
	}
	pool, err := admin.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = pool.Close() })
	schema := "rantau_reminder_clock_" + strings.ToLower(rand.Text()[:16])
	if err := admin.Exec(`CREATE SCHEMA "` + schema + `"`).Error; err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := admin.WithContext(ctx).Exec(`DROP SCHEMA "` + schema + `" CASCADE`).Error; err != nil {
			t.Error(err)
		}
	})
	settings, err := url.Parse(dsn)
	if err != nil {
		t.Fatal(err)
	}
	q := settings.Query()
	q.Set("search_path", schema)
	settings.RawQuery = q.Encode()
	db, err := postgres.Open(ctx, settings.String())
	if err != nil {
		t.Fatal(err)
	}
	p, err := db.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = p.Close() })
	if _, err := database.Apply(ctx, db, false); err != nil {
		t.Fatal(err)
	}
	return db
}
