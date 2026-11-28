package assistant

import (
	"sync"
	"time"
)

const (
	defaultChatMessages = 20
	defaultChatWindow   = 5 * time.Minute
)

// ChatLimit caps personal chat messages per account. A zero field uses its default.
type ChatLimit struct {
	Messages int
	Window   time.Duration
}

func (l ChatLimit) withDefaults() ChatLimit {
	if l.Messages <= 0 {
		l.Messages = defaultChatMessages
	}
	if l.Window < time.Second {
		l.Window = defaultChatWindow
	}
	return l
}

// chatGuard lets each session run one chat request at a time, so a client
// cannot queue many slow model calls in parallel.
type chatGuard struct {
	active sync.Map
}

func (g *chatGuard) enter(session string) (release func(), ok bool) {
	if _, busy := g.active.LoadOrStore(session, struct{}{}); busy {
		return nil, false
	}
	return func() { g.active.Delete(session) }, true
}
