package authmail

import (
	"bufio"
	"context"
	"net"
	"net/mail"
	"net/textproto"
	"regexp"
	"strings"
	"testing"
	"time"
)

var messageIDPattern = regexp.MustCompile(`^<[0-9a-f]{32}@example\.test>$`)

func TestBuildMessageIncludesDateAndMessageID(t *testing.T) {
	now := time.Date(2026, 12, 10, 17, 55, 26, 0, time.FixedZone("WIB", 7*60*60))
	raw := buildMessage("rantau@example.test", "user@example.test", "Verifikasi email Rantau+", "baris 1\nbaris 2", now, "<abc@example.test>")

	msg, err := mail.ReadMessage(strings.NewReader(raw))
	if err != nil {
		t.Fatalf("message is not valid RFC 5322: %v", err)
	}
	if got := msg.Header.Get("Date"); got != "Thu, 10 Dec 2026 17:55:26 +0700" {
		t.Fatalf("Date = %q", got)
	}
	if date, err := msg.Header.Date(); err != nil || !date.Equal(now) {
		t.Fatalf("Date does not parse back to the send time: %v, %v", date, err)
	}
	if got := msg.Header.Get("Message-ID"); got != "<abc@example.test>" {
		t.Fatalf("Message-ID = %q", got)
	}
	if !strings.Contains(raw, "\r\n\r\nbaris 1\r\nbaris 2") {
		t.Fatalf("body must use CRLF line endings: %q", raw)
	}
}

func TestNewMessageIDUsesSenderDomainAndIsUnique(t *testing.T) {
	first, err := newMessageID("rantau@example.test")
	if err != nil {
		t.Fatal(err)
	}
	second, err := newMessageID("rantau@example.test")
	if err != nil {
		t.Fatal(err)
	}
	if !messageIDPattern.MatchString(first) || !messageIDPattern.MatchString(second) {
		t.Fatalf("unexpected Message-ID format: %q, %q", first, second)
	}
	if first == second {
		t.Fatal("Message-ID must be unique per message")
	}
	if _, err := newMessageID("no-at-sign"); err == nil {
		t.Fatal("expected an error for an address without a domain")
	}
}

func TestSendWritesDateAndMessageIDHeaders(t *testing.T) {
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer listener.Close()
	received := make(chan string, 1)
	go fakeSMTPServer(t, listener, received)

	sender, err := NewSender(listener.Addr().String(), "rantau@example.test", "", "", true)
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := sender.Send(ctx, "user@example.test", "Verifikasi email Rantau+", "token"); err != nil {
		t.Fatalf("Send: %v", err)
	}

	var raw string
	select {
	case raw = <-received:
	case <-ctx.Done():
		t.Fatal("fake SMTP server did not receive the message")
	}
	msg, err := mail.ReadMessage(strings.NewReader(raw))
	if err != nil {
		t.Fatalf("delivered message is not valid RFC 5322: %v", err)
	}
	if date, err := msg.Header.Date(); err != nil || time.Since(date) > time.Minute {
		t.Fatalf("Date header missing or wrong: %q (%v)", msg.Header.Get("Date"), err)
	}
	if id := msg.Header.Get("Message-ID"); !messageIDPattern.MatchString(id) {
		t.Fatalf("Message-ID header missing or wrong: %q", id)
	}
}

// fakeSMTPServer accepts one session and sends the DATA payload to received.
func fakeSMTPServer(t *testing.T, listener net.Listener, received chan<- string) {
	conn, err := listener.Accept()
	if err != nil {
		return
	}
	defer conn.Close()
	text := textproto.NewConn(conn)
	reply := func(line string) { _ = text.PrintfLine("%s", line) }
	reply("220 localhost ESMTP")
	for {
		line, err := text.ReadLine()
		if err != nil {
			return
		}
		switch command := strings.ToUpper(strings.Fields(line + " x")[0]); command {
		case "EHLO", "HELO":
			reply("250 localhost")
		case "MAIL", "RCPT":
			reply("250 OK")
		case "DATA":
			reply("354 End data with <CR><LF>.<CR><LF>")
			body, err := readDotLines(text.R)
			if err != nil {
				return
			}
			received <- body
			reply("250 OK")
		case "QUIT":
			reply("221 Bye")
			return
		default:
			reply("250 OK")
		}
	}
}

func readDotLines(r *bufio.Reader) (string, error) {
	lines, err := textproto.NewReader(r).ReadDotLines()
	if err != nil {
		return "", err
	}
	return strings.Join(lines, "\r\n") + "\r\n", nil
}
