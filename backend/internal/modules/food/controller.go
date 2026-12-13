package food

import (
	"context"
	"errors"
	"net/http"
	"net/url"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"
	"rantauplus/backend/internal/integration/places"
	"rantauplus/backend/internal/modules/auth"
)

func searchHandler(c *gin.Context, service *Service) {
	identity, ok := auth.SessionIdentity(c)
	if !ok {
		writeError(c, http.StatusUnauthorized, "INVALID_SESSION", "Sesi tidak valid atau sudah berakhir.")
		return
	}
	q, err := parseQuery(c.Request.URL.RawQuery)
	if err != nil {
		writeError(c, 400, "INVALID_FOOD_QUERY", "Periksa koordinat, radius, dan anggaran pencarian.")
		return
	}
	result, err := service.Search(c.Request.Context(), identity.Account.ID, q)
	switch {
	case errors.Is(err, ErrInvalidQuery):
		writeError(c, 400, "INVALID_FOOD_QUERY", "Periksa koordinat, radius, dan anggaran pencarian.")
	case errors.Is(err, auth.ErrRateLimited):
		c.Header("Retry-After", "60")
		writeError(c, 429, "RATE_LIMITED", "Terlalu banyak pencarian. Coba lagi nanti.")
	case errors.Is(err, ErrNotConfigured):
		writeError(c, 503, "FOOD_UNAVAILABLE", "Pencarian tempat makan sedang tidak tersedia.")
	case errors.Is(err, context.Canceled):
		writeError(c, 408, "FOOD_CANCELLED", "Pencarian dibatalkan.")
	case errors.Is(err, context.DeadlineExceeded):
		writeError(c, 504, "FOOD_TIMEOUT", "Pencarian tempat makan melewati batas waktu.")
	case errors.Is(err, places.ErrProviderFailure):
		writeError(c, 502, "FOOD_PROVIDER_ERROR", "Penyedia pencarian sedang tidak tersedia.")
	case errors.Is(err, places.ErrTimeout):
		writeError(c, 504, "FOOD_TIMEOUT", "Pencarian tempat makan melewati batas waktu.")
	case errors.Is(err, places.ErrInvalidResponse):
		writeError(c, 502, "FOOD_PROVIDER_ERROR", "Respons penyedia pencarian tidak valid.")
	case err != nil:
		writeError(c, 500, "FOOD_ERROR", "Pencarian tempat makan gagal diproses.")
	default:
		c.JSON(200, gin.H{"data": result})
	}
}

func parseQuery(raw string) (Query, error) {
	if len(raw) > 4096 {
		return Query{}, ErrInvalidQuery
	}
	values, err := url.ParseQuery(raw)
	if err != nil {
		return Query{}, ErrInvalidQuery
	}
	allowed := map[string]bool{"lat": true, "lng": true, "radius": true, "budget": true}
	for key, vs := range values {
		if !allowed[key] || len(vs) != 1 || vs[0] == "" {
			return Query{}, ErrInvalidQuery
		}
	}
	lat, ok := values["lat"]
	if !ok {
		return Query{}, ErrInvalidQuery
	}
	lng, ok := values["lng"]
	if !ok {
		return Query{}, ErrInvalidQuery
	}
	latitude, e := strconv.ParseFloat(lat[0], 64)
	if e != nil {
		return Query{}, ErrInvalidQuery
	}
	longitude, e := strconv.ParseFloat(lng[0], 64)
	if e != nil {
		return Query{}, ErrInvalidQuery
	}
	q := Query{Latitude: latitude, Longitude: longitude, RadiusMeters: 2000}
	if radius, exists := values["radius"]; exists {
		n, e := parseDigitsInt(radius[0])
		if e != nil || n < 500 || n > 5000 {
			return Query{}, ErrInvalidQuery
		}
		q.RadiusMeters = n
	}
	if budget, exists := values["budget"]; exists {
		n, e := parseBudget(budget[0])
		if e != nil {
			return Query{}, ErrInvalidQuery
		}
		q.Budget = &n
	}
	if !validQuery(q) {
		return Query{}, ErrInvalidQuery
	}
	return q, nil
}
func parseDigitsInt(s string) (int, error) {
	if s == "" || strings.TrimSpace(s) != s {
		return 0, ErrInvalidQuery
	}
	for _, r := range s {
		if r < '0' || r > '9' {
			return 0, ErrInvalidQuery
		}
	}
	n, e := strconv.Atoi(s)
	return n, e
}
func writeError(c *gin.Context, status int, code, message string) {
	c.JSON(status, gin.H{"error": gin.H{"code": code, "message": message}})
}
