package database

import "testing"

func TestProfileMigrationRegistered(t *testing.T) {
	if migrations[len(migrations)-1].version != "000008_account_profile" || migrations[len(migrations)-1].apply == nil {
		t.Fatal("reserved profile migration8 must follow baseline without reusing reminder7")
	}
}
