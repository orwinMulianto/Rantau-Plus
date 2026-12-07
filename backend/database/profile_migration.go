package database

import "gorm.io/gorm"

// Version 000008 is reserved in issue #40; reminder step 000007 remains separate.
// Keep city out of the legacy User model, so earlier migration bytes stay intact.
func migrateAccountProfile(tx *gorm.DB) error {
	return tx.Exec(`ALTER TABLE users ADD COLUMN IF NOT EXISTS city TEXT NOT NULL DEFAULT ''
		CONSTRAINT users_city_length_check CHECK (char_length(city) <= 100)`).Error
}
