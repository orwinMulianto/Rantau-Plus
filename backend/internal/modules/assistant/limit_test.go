package assistant

import (
	"testing"
	"time"
)

func TestChatGuardAllowsOneRequestPerSession(t *testing.T) {
	var guard chatGuard
	release, ok := guard.enter("session-1")
	if !ok {
		t.Fatal("first request was rejected")
	}
	if _, ok := guard.enter("session-1"); ok {
		t.Fatal("second concurrent request in the same session was allowed")
	}
	other, ok := guard.enter("session-2")
	if !ok {
		t.Fatal("another session was blocked")
	}
	other()
	release()
	again, ok := guard.enter("session-1")
	if !ok {
		t.Fatal("session stayed busy after release")
	}
	again()
}

func TestChatLimitDefaults(t *testing.T) {
	if got := (ChatLimit{}).withDefaults(); got.Messages != 20 || got.Window != 5*time.Minute {
		t.Fatalf("unexpected defaults: %+v", got)
	}
	custom := ChatLimit{Messages: 50, Window: time.Hour}
	if got := custom.withDefaults(); got != custom {
		t.Fatalf("custom limit changed: %+v", got)
	}
}
