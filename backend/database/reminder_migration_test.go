package database

import (
	"context"
	"crypto/rand"
	"net/url"
	"os"
	"reflect"
	"strings"
	"testing"
	"time"

	"gorm.io/gorm"
	"rantauplus/backend/database/postgres"
)

func TestReminderMigrationRegistered(t *testing.T) {
	if len(migrations) < 7 || migrations[6].version != "000007_reminders_api" || migrations[6].apply == nil {
		t.Fatal("reserved reminder migration must follow the unchanged six existing steps")
	}
}

func TestReminderMigrationPostgres(t *testing.T) {
	dsn := os.Getenv("REMINDER_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set REMINDER_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := reminderMigrationDB(t, dsn)
	ctx := t.Context()
	// Build the genuine old six-step schema, not a new-model approximation.
	if err := db.WithContext(ctx).AutoMigrate(&schemaMigration{}); err != nil {
		t.Fatal(err)
	}
	for _, step := range migrations {
		if step.version == "000007_reminders_api" {
			break
		}
		if err := db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
			if err := step.apply(tx); err != nil {
				return err
			}
			return tx.Create(&schemaMigration{Version: step.version}).Error
		}); err != nil {
			t.Fatal(err)
		}
	}
	var user string
	if err := db.Raw(`INSERT INTO users (name,email,password_hash) VALUES ('Migration fixture','migration@example.test','unused') RETURNING id::text`).Row().Scan(&user); err != nil {
		t.Fatal(err)
	}
	for _, status := range []string{"PENDING", "COMPLETED"} {
		if err := db.Exec(`INSERT INTO reminders(user_id,title,due_at,status) VALUES (?::uuid,?,now()+interval '2 days',?)`, user, "Legacy "+status, status).Error; err != nil {
			t.Fatal(err)
		}
	}
	versions, err := Apply(ctx, db, false)
	if err != nil || !reflect.DeepEqual(versions, []string{remindersAPI, accountProfile}) {
		t.Fatalf("migration versions=%v err=%v", versions, err)
	}
	var count int64
	if err := db.Raw(`SELECT count(*) FROM reminders WHERE category='OTHER' AND lead_minutes=0 AND completed_at IS NULL AND deleted_at IS NULL AND request_key IS NOT NULL`).Scan(&count).Error; err != nil || count != 2 {
		t.Fatalf("legacy backfill damaged data: rows=%d err=%v", count, err)
	}
	var keys int64
	if err := db.Raw(`SELECT count(DISTINCT request_key) FROM reminders`).Scan(&keys).Error; err != nil || keys != 2 {
		t.Fatal("legacy request keys must be unique")
	}
	if err := CheckReady(ctx, db); err != nil {
		t.Fatal(err)
	}
	again, err := Apply(ctx, db, false)
	if err != nil || len(again) != 0 {
		t.Fatalf("repeat migration not no-op: %v %v", again, err)
	}
	// Every invalid write uses its own transaction so a check violation cannot poison later cases.
	for _, fields := range []string{
		`category='INVALID'`, `lead_minutes=1`, `title=''`, `title=repeat('x',101)`, `completed_at=now()`,
	} {
		err := db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
			return tx.Exec(`UPDATE reminders SET ` + fields + ` WHERE status='PENDING'`).Error
		})
		if err == nil {
			t.Fatalf("database accepted invalid reminder: %s", fields)
		}
	}
	if err := db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		return tx.Exec(`UPDATE reminders SET request_key=(SELECT request_key FROM reminders ORDER BY id LIMIT 1)`).Error
	}); err == nil {
		t.Fatal("duplicate account request key accepted")
	}
	if err := db.Exec(`DELETE FROM users WHERE id=?::uuid`, user).Error; err != nil {
		t.Fatal(err)
	}
	if err := db.Raw(`SELECT count(*) FROM reminders`).Scan(&count).Error; err != nil || count != 0 {
		t.Fatal("existing user cascade lost")
	}
	t.Log("legacy six-step schema upgraded; defaults/unknown completed time preserved; duplicate keys/checks rejected; repeat Apply no-op; user cascade intact")
}

func reminderMigrationDB(t *testing.T, dsn string) *gorm.DB {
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
	schema := "rantau_reminder_migration_" + strings.ToLower(rand.Text()[:16])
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
	dbPool, err := db.DB()
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = dbPool.Close() })
	return db
}
