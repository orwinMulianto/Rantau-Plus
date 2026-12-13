package reminder

import (
	"context"
	"database/sql"
	"errors"
	"time"

	"gorm.io/gorm"
)

var (
	errNotFound    = errors.New("reminder not found")
	errConflict    = errors.New("idempotency conflict")
	errUnavailable = errors.New("reminder storage unavailable")
)

type Service struct {
	db  *gorm.DB
	now func() time.Time
}

func NewService(db *gorm.DB) *Service { return &Service{db: db, now: time.Now} }

type Item struct {
	ID          string     `json:"id"`
	Title       string     `json:"title"`
	Category    string     `json:"category"`
	DueAt       time.Time  `json:"due_at"`
	LeadMinutes int        `json:"lead_minutes"`
	Status      string     `json:"status"`
	CompletedAt *time.Time `json:"completed_at"`
	CreatedAt   time.Time  `json:"created_at"`
	UpdatedAt   time.Time  `json:"updated_at"`
}

type storedReminder struct {
	Item
	DeletedAt *time.Time
}

type Page struct {
	Items      []Item  `json:"items"`
	NextCursor *string `json:"next_cursor"`
}

type listInput struct {
	Status string
	Limit  int
	After  *cursorPosition
}

const returningColumns = `id::text AS id,title,category,due_at,lead_minutes,status,completed_at,created_at,updated_at,deleted_at`

func (s *Service) clock() time.Time {
	if s.now != nil {
		return s.now().UTC().Truncate(time.Microsecond)
	}
	return time.Now().UTC().Truncate(time.Microsecond)
}

func (s *Service) create(ctx context.Context, user, zone, key string, input createInput) (Item, bool, error) {
	input, err := normalizeCreate(input)
	if err != nil || !validUUID(user) || !validUUID(key) {
		return Item{}, false, errInvalid
	}
	if s == nil || s.db == nil {
		return Item{}, false, errUnavailable
	}
	now := s.clock()
	var result Item
	created := false
	err = s.db.WithContext(ctx).Transaction(func(tx *gorm.DB) error {
		var existing storedReminder
		found := tx.Raw(`SELECT `+returningColumns+` FROM reminders WHERE user_id=?::uuid AND request_key=?::uuid FOR UPDATE`, user, key).Scan(&existing)
		if found.Error != nil {
			return found.Error
		}
		if found.RowsAffected == 1 {
			return replay(existing, input, &result)
		}
		if err := validateNewTime(input, now, zone); err != nil {
			return err
		}
		insert := tx.Raw(`INSERT INTO reminders(user_id,title,category,due_at,lead_minutes,status,request_key)
			VALUES (?::uuid,?,?,?,?,'PENDING',?::uuid) ON CONFLICT (user_id,request_key) DO NOTHING
			RETURNING `+returningColumns, user, input.Title, input.Category, input.DueAt, input.LeadMinutes, key).Scan(&existing)
		if insert.Error != nil {
			return insert.Error
		}
		if insert.RowsAffected == 1 {
			created = true
			result = existing.Item
			return nil
		}
		// READ COMMITTED starts a new snapshot after a competing insert commits.
		found = tx.Raw(`SELECT `+returningColumns+` FROM reminders WHERE user_id=?::uuid AND request_key=?::uuid FOR UPDATE`, user, key).Scan(&existing)
		if found.Error != nil {
			return found.Error
		}
		if found.RowsAffected != 1 {
			return errUnavailable
		}
		return replay(existing, input, &result)
	})
	return utcItem(result), created, err
}

func replay(existing storedReminder, input createInput, result *Item) error {
	if existing.DeletedAt != nil || existing.Title != input.Title || existing.Category != input.Category || !existing.DueAt.Equal(input.DueAt) || existing.LeadMinutes != input.LeadMinutes {
		return errConflict
	}
	*result = existing.Item
	return nil
}

func validateNewTime(input createInput, now time.Time, zone string) error {
	if zone == "" {
		zone = "Asia/Jakarta"
	}
	location, err := time.LoadLocation(zone)
	if err != nil {
		return errInvalid
	}
	horizon := now.In(location).AddDate(0, 0, 366)
	if !input.DueAt.After(now) || !input.DueAt.Add(-time.Duration(input.LeadMinutes)*time.Minute).After(now) || input.DueAt.After(horizon) {
		return errInvalid
	}
	return nil
}

func (s *Service) list(ctx context.Context, user string, input listInput) (Page, error) {
	page := Page{Items: []Item{}}
	if !validUUID(user) || input.Limit < 1 || input.Limit > 100 || input.Status != "" && input.Status != "PENDING" && input.Status != "COMPLETED" {
		return page, errInvalid
	}
	if s == nil || s.db == nil {
		return page, errUnavailable
	}
	query := `SELECT ` + returningColumns + ` FROM reminders WHERE user_id=?::uuid AND deleted_at IS NULL`
	args := []any{user}
	if input.Status != "" {
		query += ` AND status=?`
		args = append(args, input.Status)
	}
	if input.After != nil {
		p := input.After
		if p.UserID != user || p.Status != input.Status || !validUUID(p.ID) || p.DueAt.IsZero() {
			return page, errInvalid
		}
		query += ` AND (due_at,id)>(?,?::uuid)`
		args = append(args, p.DueAt, p.ID)
	}
	query += ` ORDER BY due_at,id LIMIT ?`
	args = append(args, input.Limit+1)
	var found []storedReminder
	if err := s.db.WithContext(ctx).Raw(query, args...).Scan(&found).Error; err != nil {
		return page, err
	}
	if len(found) > input.Limit {
		last := found[input.Limit-1]
		token, err := encodeCursor(cursorPosition{UserID: user, Status: input.Status, DueAt: last.DueAt.UTC(), ID: last.ID})
		if err != nil {
			return page, err
		}
		page.NextCursor = &token
		found = found[:input.Limit]
	}
	for _, r := range found {
		page.Items = append(page.Items, utcItem(r.Item))
	}
	return page, nil
}

func (s *Service) complete(ctx context.Context, user, id string) (Item, error) {
	if !validUUID(user) || !validUUID(id) {
		return Item{}, errInvalid
	}
	if s == nil || s.db == nil {
		return Item{}, errUnavailable
	}
	var result storedReminder
	now := s.clock()
	update := s.db.WithContext(ctx).Raw(`UPDATE reminders SET
		completed_at=CASE WHEN status='PENDING' THEN ? ELSE completed_at END,
		updated_at=CASE WHEN status='PENDING' THEN ? ELSE updated_at END,status='COMPLETED'
		WHERE user_id=?::uuid AND id=?::uuid AND deleted_at IS NULL RETURNING `+returningColumns, now, now, user, id).Scan(&result)
	if update.Error != nil {
		return Item{}, update.Error
	}
	if update.RowsAffected != 1 {
		return Item{}, errNotFound
	}
	return utcItem(result.Item), nil
}

func (s *Service) remove(ctx context.Context, user, id string) error {
	if !validUUID(user) || !validUUID(id) {
		return errInvalid
	}
	if s == nil || s.db == nil {
		return errUnavailable
	}
	now := s.clock()
	var returned string
	err := s.db.WithContext(ctx).Raw(`UPDATE reminders SET
		updated_at=CASE WHEN deleted_at IS NULL THEN ? ELSE updated_at END,
		deleted_at=COALESCE(deleted_at,?) WHERE user_id=?::uuid AND id=?::uuid RETURNING id::text`, now, now, user, id).Row().Scan(&returned)
	if errors.Is(err, sql.ErrNoRows) {
		return errNotFound
	}
	return err
}

func utcItem(item Item) Item {
	item.DueAt = item.DueAt.UTC()
	item.CreatedAt = item.CreatedAt.UTC()
	item.UpdatedAt = item.UpdatedAt.UTC()
	if item.CompletedAt != nil {
		v := item.CompletedAt.UTC()
		item.CompletedAt = &v
	}
	return item
}
