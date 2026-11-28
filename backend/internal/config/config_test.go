package config

import (
	"testing"
	"time"
)

func TestChatRateLimitConfig(t *testing.T) {
	t.Setenv("AUTH_SMTP_ADDR", "")
	t.Setenv("CHAT_RATE_LIMIT", "")
	t.Setenv("CHAT_RATE_WINDOW_SECONDS", "")
	cfg, err := Load()
	if err != nil || cfg.ChatRateLimit != 0 || cfg.ChatRateWindow != 0 {
		t.Fatalf("unset limit should keep zero values: %+v, %v", cfg, err)
	}

	t.Setenv("CHAT_RATE_LIMIT", "50")
	t.Setenv("CHAT_RATE_WINDOW_SECONDS", "600")
	cfg, err = Load()
	if err != nil || cfg.ChatRateLimit != 50 || cfg.ChatRateWindow != 10*time.Minute {
		t.Fatalf("unexpected limit: %+v, %v", cfg, err)
	}

	for _, value := range []string{"0", "-1", "abc", "2000000"} {
		t.Setenv("CHAT_RATE_LIMIT", value)
		if _, err := Load(); err == nil {
			t.Errorf("CHAT_RATE_LIMIT=%q was accepted", value)
		}
	}
}
