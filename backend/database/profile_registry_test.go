package database

import "testing"

func TestProfileMigrationRegistered(t *testing.T) {
	if len(migrations) != 8 || migrations[6].version != "000007_reminders_api" || migrations[7].version != "000008_account_profile" || migrations[7].apply == nil {
		t.Fatal("reserved profile migration8 must follow baseline without reusing reminder7")
	}
}
