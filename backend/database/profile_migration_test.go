package database

import (
	"bytes"
	"log"
	"strings"
	"testing"

	"gorm.io/driver/postgres"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

func TestProfileMigrationDDL(t *testing.T) {
	var statements bytes.Buffer
	db, err := gorm.Open(postgres.Open("host=127.0.0.1 dbname=unused sslmode=disable"), &gorm.Config{
		DryRun: true, DisableAutomaticPing: true,
		Logger: logger.New(log.New(&statements, "", 0), logger.Config{LogLevel: logger.Info}),
	})
	if err != nil {
		t.Fatal(err)
	}
	if err := migrateAccountProfile(db); err != nil {
		t.Fatal(err)
	}
	ddl := statements.String()
	if !strings.Contains(ddl, "ADD COLUMN IF NOT EXISTS city TEXT NOT NULL DEFAULT ''") || !strings.Contains(ddl, "char_length(city) <= 100") {
		t.Fatalf("missing compatible city migration: %s", ddl)
	}
	if strings.Contains(ddl, "DROP ") || strings.Contains(ddl, "UPDATE users") {
		t.Fatal("migration must preserve legacy account fields")
	}
}
