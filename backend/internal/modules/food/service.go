package food

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"math"
	"strconv"
	"time"

	"rantauplus/backend/internal/integration/places"
	"rantauplus/backend/internal/modules/assistant"
)

var (
	ErrInvalidQuery  = errors.New("invalid food query")
	ErrNotConfigured = places.ErrNotConfigured

	ErrInvalidResponse = places.ErrInvalidResponse
)

const (
	limiterScope = "food-recommendations:user"
	limitWindow  = time.Minute
	limitCount   = 10
)

type Query struct {
	Latitude     float64
	Longitude    float64
	RadiusMeters int
	Budget       *int64
}

type Finder interface {
	FindFoodWithOptions(context.Context, string, *assistant.Location, places.SearchOptions) ([]assistant.Place, error)
}
type Limiter interface {
	Allow(context.Context, string, string, time.Duration, int) error
}

type Service struct {
	finder  Finder
	limiter Limiter
}

func NewService(finder Finder, limiter Limiter) *Service {
	return &Service{finder: finder, limiter: limiter}
}

type Item struct {
	Name         string  `json:"name"`
	Address      *string `json:"address"`
	MapsURL      string  `json:"maps_url"`
	OpenNow      *bool   `json:"open_now"`
	PriceLevel   *string `json:"price_level"`
	PriceRange   any     `json:"price_range"`
	Attributions []any   `json:"attributions"`
	BudgetStatus string  `json:"budget_status"`
}
type Result struct {
	Items  []Item      `json:"items"`
	Query  QueryResult `json:"query"`
	Source Source      `json:"source"`
	Notice string      `json:"notice"`
}
type QueryResult struct {
	Latitude     float64 `json:"latitude"`
	Longitude    float64 `json:"longitude"`
	RadiusMeters int     `json:"radius_m"`
	Budget       *int64  `json:"budget"`
}
type Source struct {
	ID    string `json:"id"`
	Title string `json:"title"`
}

func (s *Service) Search(ctx context.Context, accountID string, q Query) (Result, error) {
	if ctx == nil || accountID == "" || !validQuery(q) {
		return Result{}, ErrInvalidQuery
	}
	if err := ctx.Err(); err != nil {
		return Result{}, err
	}
	if s == nil || s.limiter == nil {
		return Result{}, errors.New("limiter unavailable")
	}
	if err := s.limiter.Allow(ctx, limiterScope, accountID, limitWindow, limitCount); err != nil {
		return Result{}, err
	}
	if ctx.Err() != nil {
		return Result{}, ctx.Err()
	}
	if s.finder == nil {
		return Result{}, ErrNotConfigured
	}
	lat, lng := q.Latitude, q.Longitude
	placesFound, err := s.finder.FindFoodWithOptions(ctx, "", &assistant.Location{Latitude: &lat, Longitude: &lng}, places.SearchOptions{RadiusMeters: q.RadiusMeters, MaxResults: 5})
	if err != nil {
		return Result{}, err
	}
	result := Result{Items: []Item{}, Query: QueryResult{q.Latitude, q.Longitude, q.RadiusMeters, q.Budget}, Source: Source{"google_maps", "Google Maps"}, Notice: "Kisaran harga tempat, bukan harga menu. Cek menu untuk memastikan."}
	var matches, unknown []Item
	for _, p := range placesFound {
		item, status, include, err := toItem(p, q.Budget)
		if err != nil {
			return Result{}, err
		}
		if !include {
			continue
		}
		item.BudgetStatus = status
		if status == "unknown" {
			unknown = append(unknown, item)
		} else {
			matches = append(matches, item)
		}
	}
	result.Items = append(result.Items, matches...)
	result.Items = append(result.Items, unknown...)
	return result, nil
}

func validQuery(q Query) bool {
	return !math.IsNaN(q.Latitude) && !math.IsInf(q.Latitude, 0) && q.Latitude >= -90 && q.Latitude <= 90 && !math.IsNaN(q.Longitude) && !math.IsInf(q.Longitude, 0) && q.Longitude >= -180 && q.Longitude <= 180 && q.RadiusMeters >= 500 && q.RadiusMeters <= 5000 && (q.Budget == nil || *q.Budget > 0)
}
func toItem(p assistant.Place, budget *int64) (Item, string, bool, error) {
	item := Item{Name: p.Name, MapsURL: p.MapsURL, OpenNow: p.OpenNow, PriceRange: p.PriceRange, Attributions: []any{}}
	if p.Address != "" {
		item.Address = &p.Address
	}
	if p.PriceLevel != "" {
		item.PriceLevel = &p.PriceLevel
	}
	attrsJSON := bytes.TrimSpace(p.Attributions)
	if len(attrsJSON) > 0 && !bytes.Equal(attrsJSON, []byte("null")) {
		var attrs []any
		if err := json.Unmarshal(p.Attributions, &attrs); err != nil || attrs == nil {
			return item, "", false, ErrInvalidResponse
		}
		item.Attributions = attrs
	}
	if budget == nil {
		return item, "not_filtered", true, nil
	}
	pr := p.PriceRange
	if pr == nil {
		return item, "unknown", true, nil
	}
	start := pr.Start
	if start == nil || start.Currency != "IDR" || start.Units < 0 || start.Nanos < 0 || start.Nanos >= 1_000_000_000 {
		return item, "unknown", true, nil
	}
	if pr.End != nil && (pr.End.Currency != "IDR" || pr.End.Units < 0 || pr.End.Nanos < 0 || pr.End.Nanos >= 1_000_000_000 || lessMoney(pr.End, start)) {
		return item, "unknown", true, nil
	}
	if start.Units > *budget || (start.Units == *budget && start.Nanos > 0) {
		return item, "", false, nil
	}
	return item, "potential_match", true, nil
}
func lessMoney(a, b *assistant.Money) bool {
	return a.Units < b.Units || (a.Units == b.Units && a.Nanos < b.Nanos)
}
func parseBudget(s string) (int64, error) {
	if s == "" {
		return 0, ErrInvalidQuery
	}
	for _, r := range s {
		if r < '0' || r > '9' {
			return 0, ErrInvalidQuery
		}
	}
	n, e := strconv.ParseInt(s, 10, 64)
	if e != nil || n <= 0 {
		return 0, ErrInvalidQuery
	}
	return n, nil
}
