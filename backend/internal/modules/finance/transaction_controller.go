package finance

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"time"

	"github.com/gin-gonic/gin"

	"rantauplus/backend/internal/modules/auth"
)

func (s *TransactionService) getCategories(c *gin.Context) {
	identity, _ := auth.SessionIdentity(c)
	result, err := s.categories(c.Request.Context(), identity.Account.ID)
	transactionResponse(c, http.StatusOK, result, err)
}

func (s *TransactionService) listTransactions(c *gin.Context) {
	filter, err := parseTransactionFilter(c.Query("type"), c.Query("category_id"), c.Query("q"), c.Query("page"))
	if err != nil {
		transactionResponse(c, http.StatusOK, nil, err)
		return
	}
	identity, _ := auth.SessionIdentity(c)
	result, err := s.list(c.Request.Context(), identity.Account.ID, userToday(time.Now(), identity.Account.Timezone), filter)
	transactionResponse(c, http.StatusOK, result, err)
}

func (s *TransactionService) createTransaction(c *gin.Context) {
	var input transactionInput
	if !bindTransaction(c, &input) {
		return
	}
	identity, _ := auth.SessionIdentity(c)
	result, err := s.record(c.Request.Context(), identity.Account.ID, userToday(time.Now(), identity.Account.Timezone), input)
	transactionResponse(c, http.StatusCreated, result, err)
}

func (s *TransactionService) updateTransaction(c *gin.Context) {
	var patch transactionPatch
	if !bindTransaction(c, &patch) {
		return
	}
	identity, _ := auth.SessionIdentity(c)
	result, err := s.update(c.Request.Context(), identity.Account.ID, userToday(time.Now(), identity.Account.Timezone), c.Param("id"), patch)
	transactionResponse(c, http.StatusOK, result, err)
}

func (s *TransactionService) deleteTransaction(c *gin.Context) {
	identity, _ := auth.SessionIdentity(c)
	summary, err := s.remove(c.Request.Context(), identity.Account.ID, userToday(time.Now(), identity.Account.Timezone), c.Param("id"))
	transactionResponse(c, http.StatusOK, gin.H{"summary": summary}, err)
}

// bindTransaction reads one JSON object without unknown fields into target.
func bindTransaction[T any](c *gin.Context, target *T) bool {
	body := http.MaxBytesReader(c.Writer, c.Request.Body, 4096)
	defer body.Close()
	decoder := json.NewDecoder(body)
	decoder.DisallowUnknownFields()
	var input *T
	if err := decoder.Decode(&input); err != nil || input == nil || decoder.Decode(new(any)) != io.EOF {
		transactionResponse(c, http.StatusOK, nil, transactionValidation("Format transaksi tidak valid."))
		return false
	}
	*target = *input
	return true
}

func transactionResponse(c *gin.Context, status int, result any, err error) {
	if err == nil {
		c.JSON(status, gin.H{"data": result})
		return
	}
	status, code, message := http.StatusInternalServerError, "TRANSACTION_ERROR", "Transaksi gagal diproses."
	var invalid transactionValidation
	var outOfRange setupValidation
	switch {
	case errors.As(err, &invalid):
		status, code, message = http.StatusBadRequest, "INVALID_TRANSACTION", invalid.Error()
	case errors.As(err, &outOfRange):
		status, code, message = http.StatusBadRequest, "INVALID_TRANSACTION", outOfRange.Error()
	case errors.Is(err, errSetupRequired):
		status, code, message = http.StatusConflict, "SETUP_REQUIRED", "Atur keuangan periode ini terlebih dahulu sebelum mencatat transaksi."
	case errors.Is(err, errTransactionNotFound):
		status, code, message = http.StatusNotFound, "TRANSACTION_NOT_FOUND", "Transaksi tidak ditemukan."
	case errors.Is(err, errPeriodClosed):
		status, code, message = http.StatusConflict, "PERIOD_CLOSED", "Transaksi periode sebelumnya tidak dapat diubah atau dihapus."
	case errors.Is(err, errObligationPayment):
		status, code, message = http.StatusConflict, "OBLIGATION_PAYMENT", "Transaksi pelunasan tagihan tidak dapat dihapus, dan hanya catatannya yang dapat diubah."
	}
	c.JSON(status, gin.H{"error": gin.H{"code": code, "message": message}})
}
