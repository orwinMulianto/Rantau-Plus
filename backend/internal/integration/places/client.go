package places

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"io"
	"math"
	"net"
	"net/http"
	"time"

	"rantauplus/backend/internal/modules/assistant"
)

var (
	ErrInvalidRequest  = errors.New("permintaan Places tidak valid")
	ErrNotConfigured   = errors.New("Google Places belum dikonfigurasi")
	ErrTimeout         = errors.New("Google Places timeout")
	ErrProviderFailure = errors.New("Google Places gagal merespons")
	ErrInvalidResponse = errors.New("respons Google Places tidak valid")
)

type SearchOptions struct {
	// RadiusMeters applies only to Nearby Search; zero defaults to 2000.
	RadiusMeters int
	// MaxResults applies to Nearby maxResultCount and Text Search pageSize; zero defaults to 5.
	MaxResults int
}

type Client struct {
	key  string
	http *http.Client
}

func New(key string) *Client {
	return &Client{key: key, http: &http.Client{Timeout: 6 * time.Second, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}}
}

func (c *Client) FindFood(ctx context.Context, area string, location *assistant.Location) ([]assistant.Place, error) {
	return c.FindFoodWithOptions(ctx, area, location, SearchOptions{})
}

func (c *Client) FindFoodWithOptions(ctx context.Context, area string, location *assistant.Location, options SearchOptions) ([]assistant.Place, error) {
	if c == nil || c.key == "" {
		return nil, ErrNotConfigured
	}
	if ctx == nil {
		return nil, ErrInvalidRequest
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}
	if options.RadiusMeters == 0 {
		options.RadiusMeters = 2000
	}
	if options.MaxResults == 0 {
		options.MaxResults = 5
	}
	if options.RadiusMeters < 1 || options.RadiusMeters > 50000 || options.MaxResults < 1 || options.MaxResults > 20 {
		return nil, ErrInvalidRequest
	}
	if location != nil {
		if location.Latitude == nil || location.Longitude == nil || !finite(*location.Latitude) || !finite(*location.Longitude) || *location.Latitude < -90 || *location.Latitude > 90 || *location.Longitude < -180 || *location.Longitude > 180 {
			return nil, ErrInvalidRequest
		}
	}
	method := "searchText"
	body := map[string]any{"languageCode": "id", "regionCode": "ID", "textQuery": "tempat makan di " + area, "pageSize": options.MaxResults}
	if area == "" {
		if location == nil {
			return nil, ErrInvalidRequest
		}
		method = "searchNearby"
		body = map[string]any{"languageCode": "id", "regionCode": "ID", "maxResultCount": options.MaxResults, "includedTypes": []string{"restaurant"}, "rankPreference": "DISTANCE", "locationRestriction": map[string]any{"circle": map[string]any{"center": location, "radius": options.RadiusMeters}}}
	}
	payload, err := json.Marshal(body)
	if err != nil {
		return nil, ErrInvalidRequest
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, "https://places.googleapis.com/v1/places:"+method, bytes.NewReader(payload))
	if err != nil {
		return nil, ErrInvalidRequest
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-Goog-Api-Key", c.key)
	req.Header.Set("X-Goog-FieldMask", "places.displayName,places.formattedAddress,places.googleMapsUri,places.currentOpeningHours.openNow,places.priceLevel,places.priceRange,places.attributions")
	response, err := c.http.Do(req)
	if err != nil {
		return nil, classifyProviderError(err)
	}
	defer response.Body.Close()
	if response.StatusCode != http.StatusOK {
		return nil, ErrProviderFailure
	}
	data, err := io.ReadAll(io.LimitReader(response.Body, (1<<20)+1))
	if err != nil {
		return nil, classifyProviderError(err)
	}
	if len(data) > 1<<20 {
		return nil, ErrInvalidResponse
	}
	var top json.RawMessage
	if err := json.Unmarshal(data, &top); err != nil || len(top) == 0 || top[0] != '{' {
		return nil, ErrInvalidResponse
	}
	var result struct {
		Places []struct {
			DisplayName         struct{ Text string }
			FormattedAddress    string
			GoogleMapsURI       string
			CurrentOpeningHours struct{ OpenNow *bool }
			PriceLevel          string
			PriceRange          *assistant.PriceRange
			Attributions        json.RawMessage
		}
	}
	if err := json.Unmarshal(data, &result); err != nil {
		return nil, ErrInvalidResponse
	}
	cards := make([]assistant.Place, 0, len(result.Places))
	for _, p := range result.Places {
		if p.DisplayName.Text == "" {
			continue
		}
		cards = append(cards, assistant.Place{Name: p.DisplayName.Text, Address: p.FormattedAddress, MapsURL: p.GoogleMapsURI, OpenNow: p.CurrentOpeningHours.OpenNow, PriceLevel: p.PriceLevel, PriceRange: p.PriceRange, Attributions: p.Attributions})
	}
	return cards, nil
}

func classifyProviderError(err error) error {
	if errors.Is(err, context.Canceled) {
		return context.Canceled
	}
	if errors.Is(err, context.DeadlineExceeded) {
		return errors.Join(ErrTimeout, context.DeadlineExceeded)
	}
	var timeout net.Error
	if errors.As(err, &timeout) && timeout.Timeout() {
		return ErrTimeout
	}
	return ErrProviderFailure
}

func finite(v float64) bool { return !math.IsNaN(v) && !math.IsInf(v, 0) }
