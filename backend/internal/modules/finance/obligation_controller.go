package finance

import (
	"errors"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"

	"rantauplus/backend/internal/modules/auth"
)

func accountToday(c *gin.Context) (string, string) {
	identity, _ := auth.SessionIdentity(c)
	return identity.Account.ID, userToday(time.Now(), identity.Account.Timezone)
}

func (s *ObligationService) listObligations(c *gin.Context) {
	userID, today := accountToday(c)
	result, err := s.list(c.Request.Context(), userID, today, c.Query("status"))
	obligationResponse(c, http.StatusOK, result, err)
}

func (s *ObligationService) createObligation(c *gin.Context) {
	var input obligationInput
	if !bindTransaction(c, &input) {
		return
	}
	userID, today := accountToday(c)
	result, err := s.create(c.Request.Context(), userID, today, input)
	obligationResponse(c, http.StatusCreated, result, err)
}

func (s *ObligationService) updateObligation(c *gin.Context) {
	var patch obligationPatch
	if !bindTransaction(c, &patch) {
		return
	}
	userID, today := accountToday(c)
	result, err := s.update(c.Request.Context(), userID, today, c.Param("id"), patch)
	obligationResponse(c, http.StatusOK, result, err)
}

func (s *ObligationService) deleteObligation(c *gin.Context) {
	userID, today := accountToday(c)
	summary, err := s.remove(c.Request.Context(), userID, today, c.Param("id"))
	obligationResponse(c, http.StatusOK, gin.H{"summary": summary}, err)
}

func (s *ObligationService) payObligation(c *gin.Context) {
	userID, today := accountToday(c)
	result, err := s.pay(c.Request.Context(), userID, today, c.Param("id"))
	obligationResponse(c, http.StatusOK, result, err)
}

func obligationResponse(c *gin.Context, status int, result any, err error) {
	var invalid obligationValidation
	switch {
	case errors.As(err, &invalid):
		c.JSON(http.StatusBadRequest, gin.H{"error": gin.H{"code": "INVALID_OBLIGATION", "message": invalid.Error()}})
	case errors.Is(err, errObligationNotFound):
		c.JSON(http.StatusNotFound, gin.H{"error": gin.H{"code": "OBLIGATION_NOT_FOUND", "message": "Tagihan tidak ditemukan."}})
	case errors.Is(err, errObligationPaid):
		c.JSON(http.StatusConflict, gin.H{"error": gin.H{"code": "OBLIGATION_PAID", "message": "Tagihan sudah lunas."}})
	default:
		transactionResponse(c, status, result, err)
	}
}
