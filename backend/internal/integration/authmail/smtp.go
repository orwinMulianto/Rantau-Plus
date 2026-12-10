package authmail

import (
	"context"
	"crypto/rand"
	"crypto/tls"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net"
	"net/mail"
	"net/smtp"
	"strings"
	"time"
)

type Sender struct {
	address   string
	host      string
	from      string
	username  string
	password  string
	plaintext bool
}

func NewSender(address, from, username, password string, localPlaintext bool) (*Sender, error) {
	host, port, err := net.SplitHostPort(address)
	if err != nil || host == "" || port == "" {
		return nil, errors.New("AUTH_SMTP_ADDR harus berformat host:port")
	}
	fromAddress, err := mail.ParseAddress(from)
	if err != nil || fromAddress.Address != from || strings.ContainsAny(from, "\r\n") {
		return nil, errors.New("AUTH_SMTP_FROM harus berupa alamat email")
	}
	if (username == "") != (password == "") {
		return nil, errors.New("AUTH_SMTP_USERNAME dan AUTH_SMTP_PASSWORD harus diisi bersama")
	}
	if localPlaintext && (!net.ParseIP(host).IsLoopback() || username != "") {
		return nil, errors.New("SMTP plaintext hanya tersedia untuk IP loopback tanpa kredensial SMTP")
	}
	return &Sender{address: address, host: host, from: from, username: username, password: password, plaintext: localPlaintext}, nil
}

func (s *Sender) Send(ctx context.Context, recipient, subject, body string) error {
	if strings.ContainsAny(recipient+subject, "\r\n") {
		return errors.New("invalid SMTP message headers")
	}
	messageID, err := newMessageID(s.from)
	if err != nil {
		return err
	}
	message := buildMessage(s.from, recipient, subject, body, time.Now(), messageID)
	dialer := net.Dialer{Timeout: 6 * time.Second}
	conn, err := dialer.DialContext(ctx, "tcp", s.address)
	if err != nil {
		return err
	}
	defer conn.Close()
	deadline := time.Now().Add(6 * time.Second)
	if limit, ok := ctx.Deadline(); ok && limit.Before(deadline) {
		deadline = limit
	}
	if err := conn.SetDeadline(deadline); err != nil {
		return err
	}

	client, err := smtp.NewClient(conn, s.host)
	if err != nil {
		return err
	}
	defer client.Close()
	if !s.plaintext {
		if err := client.StartTLS(&tls.Config{ServerName: s.host, MinVersion: tls.VersionTLS12}); err != nil {
			return err
		}
		if s.username != "" {
			if err := client.Auth(smtp.PlainAuth("", s.username, s.password, s.host)); err != nil {
				return err
			}
		}
	}
	if err := client.Mail(s.from); err != nil {
		return err
	}
	if err := client.Rcpt(recipient); err != nil {
		return err
	}
	data, err := client.Data()
	if err != nil {
		return err
	}
	if _, err := io.WriteString(data, message); err != nil {
		return err
	}
	return data.Close()
}

// buildMessage formats an RFC 5322 message. Date and Message-ID are set here so
// receiving servers do not have to add them, which spam filters treat as a signal.
func buildMessage(from, recipient, subject, body string, now time.Time, messageID string) string {
	return fmt.Sprintf("Date: %s\r\nMessage-ID: %s\r\nFrom: %s\r\nTo: %s\r\nSubject: %s\r\nMIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\n\r\n%s",
		now.Format(time.RFC1123Z), messageID, from, recipient, subject, strings.ReplaceAll(body, "\n", "\r\n"))
}

// newMessageID returns a unique Message-ID in the sender's domain.
func newMessageID(from string) (string, error) {
	_, domain, found := strings.Cut(from, "@")
	if !found || domain == "" {
		return "", errors.New("AUTH_SMTP_FROM harus berupa alamat email")
	}
	random := make([]byte, 16)
	if _, err := rand.Read(random); err != nil {
		return "", err
	}
	return "<" + hex.EncodeToString(random) + "@" + domain + ">", nil
}
