package httpserver

import (
	"rantauplus/backend/internal/modules/assistant"
	"rantauplus/backend/internal/modules/finance"
)

// The router hands the setup service to the assistant as its FinanceReader.
// The assistant finds the spending recap through a type assertion, so this
// check keeps a renamed method from silently turning the recap off.
var _ assistant.RecapReader = (*finance.SetupService)(nil)
