package database

import "gorm.io/gorm"

// Keep additions out of the legacy Reminder entity used by the initial migration.
// Existing completion times are unknown, so completed_at is deliberately left null.
func migrateRemindersAPI(tx *gorm.DB) error {
	if err := executeDDL(tx, []string{
		`ALTER TABLE reminders ADD COLUMN IF NOT EXISTS category TEXT NOT NULL DEFAULT 'OTHER'`,
		`ALTER TABLE reminders ADD COLUMN IF NOT EXISTS lead_minutes INTEGER NOT NULL DEFAULT 0`,
		`ALTER TABLE reminders ADD COLUMN IF NOT EXISTS completed_at TIMESTAMPTZ`,
		`ALTER TABLE reminders ADD COLUMN IF NOT EXISTS request_key UUID NOT NULL DEFAULT gen_random_uuid()`,
		`ALTER TABLE reminders ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ`,
		`CREATE INDEX IF NOT EXISTS reminders_active_page_idx ON reminders (user_id,due_at,id) WHERE deleted_at IS NULL`,
	}); err != nil {
		return err
	}
	return addConstraints(tx, []constraint{
		{"reminders", "reminders_category_check", "CHECK (category IN ('FINANCE','STUDY','HEALTH','DAILY','OTHER'))"},
		{"reminders", "reminders_lead_minutes_check", "CHECK (lead_minutes IN (0,15,60,1440))"},
		{"reminders", "reminders_title_check", "CHECK (char_length(title) BETWEEN 1 AND 100)"},
		{"reminders", "reminders_completion_check", "CHECK (status = 'COMPLETED' OR completed_at IS NULL)"},
		{"reminders", "reminders_user_request_key", "UNIQUE (user_id,request_key)"},
	})
}
