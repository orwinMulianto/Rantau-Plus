package database

import (
	"context"
	"crypto/rand"
	"net/url"
	"os"
	"strings"
	"testing"
	"time"

	"gorm.io/gorm"
	"rantauplus/backend/database/postgres"
)

func TestProfileMigrationPostgres(t *testing.T) {
	dsn := os.Getenv("PROFILE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Skip("set PROFILE_TEST_DATABASE_URL to a disposable PostgreSQL database")
	}
	db := profileMigrationDB(t, dsn)
	if err := db.AutoMigrate(&schemaMigration{}); err != nil {
		t.Fatal(err)
	}
	for _, step := range migrations {
		if step.version == accountProfile {
			break
		}
		if err := db.Transaction(func(tx *gorm.DB) error {
			if err := step.apply(tx); err != nil {
				return err
			}
			return tx.Create(&schemaMigration{Version: step.version}).Error
		}); err != nil {
			t.Fatal(err)
		}
	}
	if db.Migrator().HasColumn("users", "city") {
		t.Fatal("legacy migration acquired profile city column")
	}
	if err := db.Exec(`INSERT INTO users(name,email,password_hash,email_verified_at,timezone)
		VALUES ('Legacy','legacy-profile@example.test','unused',now(),'Asia/Jayapura')`).Error; err != nil {
		t.Fatal(err)
	}
	var before, after string
	query := `SELECT (to_jsonb(u)-'city')::text FROM users u WHERE email='legacy-profile@example.test'`
	if err := db.Raw(query).Row().Scan(&before); err != nil {
		t.Fatal(err)
	}
	versions, err := Apply(t.Context(), db, false)
	if err != nil || len(versions) != 1 || versions[0] != accountProfile {
		t.Fatalf("upgrade versions=%v err=%v", versions, err)
	}
	if err := db.Raw(query).Row().Scan(&after); err != nil || after != before {
		t.Fatal("migration changed legacy account fields")
	}
	var city string
	if err := db.Raw(`SELECT city FROM users WHERE email='legacy-profile@example.test'`).Row().Scan(&city); err != nil || city != "" {
		t.Fatal("legacy city backfill failed")
	}
	if err := db.Exec(`UPDATE users SET city=?`, strings.Repeat("界", 100)).Error; err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`UPDATE users SET city=?`, strings.Repeat("界", 101)).Error; err == nil {
		t.Fatal("city length constraint missing")
	}
	if err := db.Exec(`UPDATE users SET city=NULL`).Error; err == nil {
		t.Fatal("city null constraint missing")
	}
	again, err := Apply(t.Context(), db, false)
	if err != nil || len(again) != 0 {
		t.Fatalf("repeat Apply=%v err=%v", again, err)
	}
	if err := CheckReady(t.Context(), db); err != nil {
		t.Fatal(err)
	}
	t.Log("seven-step schema including reminder7 upgraded to profile8; legacy fields unchanged, empty city backfill, Unicode100/101/null constraints, repeat Apply no-op")
}

func profileMigrationDB(t *testing.T, dsn string) *gorm.DB {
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
	schema := "rantau_profile_migration_" + strings.ToLower(rand.Text()[:16])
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
	return db
}
