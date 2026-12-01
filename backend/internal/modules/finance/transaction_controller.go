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
	body := http.MaxBytesReader(c.Writer, c.Request.Body, 4096)
	defer body.Close()
	decoder := json.NewDecoder(body)
	decoder.DisallowUnknownFields()
	var input *transactionInput
	if err := decoder.Decode(&input); err != nil || input == nil || decoder.Decode(new(any)) != io.EOF {
		transactionResponse(c, http.StatusCreated, nil, transactionValidation("Format transaksi tidak valid."))
		return
	}
	identity, _ := auth.SessionIdentity(c)
	result, err := s.record(c.Request.Context(), identity.Account.ID, userToday(time.Now(), identity.Account.Timezone), *input)
	transactionResponse(c, http.StatusCreated, result, err)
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
	}
	c.JSON(status, gin.H{"error": gin.H{"code": code, "message": message}})
}
