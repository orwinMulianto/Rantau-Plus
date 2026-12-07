package auth

import (
	"context"
	"database/sql"
	"errors"
)

func (r *Repository) updateProfile(ctx context.Context, userID string, patch map[string]string) (Account, error) {
	var name, city, zone any
	for key, value := range patch {
		switch key {
		case "name":
			name = value
		case "city":
			city = value
		case "timezone":
			zone = value
		default:
			return Account{}, errInput
		}
	}
	if len(patch) == 0 {
		return Account{}, errInput
	}
	var result Account
	// Only supplied fields are replaced, so concurrent disjoint patches do not
	// overwrite each other with an older full-form snapshot.
	err := r.db.WithContext(ctx).Raw(`UPDATE users SET
		name=COALESCE(?::text,name), city=COALESCE(?::text,city),
		timezone=COALESCE(?::text,timezone), updated_at=now()
		WHERE id=?::uuid AND email_verified_at IS NOT NULL
		RETURNING id::text,name,email,timezone,currency,email_verified_at,city`, name, city, zone, userID).
		Row().Scan(&result.ID, &result.Name, &result.Email, &result.Timezone, &result.Currency, &result.VerifiedAt, &result.City)
	if errors.Is(err, sql.ErrNoRows) {
		return Account{}, errSession
	}
	return result, err
}
