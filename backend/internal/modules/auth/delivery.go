package auth

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"log"
	"time"
)

type EmailSender interface {
	Send(context.Context, string, string, string) error
}

func (s *Service) RunEmailDelivery(ctx context.Context, sender EmailSender) {
	deliveryTicker := time.NewTicker(2 * time.Second)
	defer deliveryTicker.Stop()
	cleanupTicker := time.NewTicker(time.Hour)
	defer cleanupTicker.Stop()

	for {
		select {
		case <-ctx.Done():
			return
		case <-deliveryTicker.C:
			if err := s.deliverEmail(ctx, sender); err != nil && ctx.Err() == nil {
				log.Printf("Rantau+ auth: email delivery failed (%T)", err)
			}
		case <-cleanupTicker.C:
			cleanupCtx, cancel := context.WithTimeout(ctx, 10*time.Second)
			err := s.repo.cleanExpired(cleanupCtx)
			cancel()
			if err != nil && ctx.Err() == nil {
				log.Printf("Rantau+ auth: cleanup failed (%T)", err)
			}
		}
	}
}

func (s *Service) deliverEmail(ctx context.Context, sender EmailSender) error {
	itemCtx, cancel := context.WithTimeout(ctx, 9*time.Second)
	defer cancel()
	item, err := s.repo.claimDelivery(itemCtx)
	if errors.Is(err, sql.ErrNoRows) {
		return nil
	}
	if err != nil {
		return err
	}

	subject := "Password Rantau+ berubah"
	message := "Password akun Rantau+ kamu baru saja diubah. Semua sesi lama telah dicabut. Jika perubahan ini tidak kamu lakukan, segera gunakan fitur Lupa password.\n"
	if item.purpose != passwordChanged {
		code := emailCode(s.emailKey, item.nonce)
		if emailCodeHash(s.emailKey, item.purpose, item.email, code) != item.hash {
			return errors.New("email token key mismatch")
		}
		minutes := int(emailCodeLifetime / time.Minute)
		subject = "Kode verifikasi Rantau+"
		action := "memverifikasi email dan menyelesaikan pendaftaran"
		if item.purpose == resetPassword {
			subject = "Kode reset password Rantau+"
			action = "mengganti password"
		}
		message = fmt.Sprintf("Kode Rantau+ kamu:\n\n%s\n\nMasukkan kode ini di aplikasi untuk %s. Kode berlaku %d menit. Jangan bagikan kode ini kepada siapa pun.\n\nAbaikan email ini jika kamu tidak memintanya.\n",
			code, action, minutes)
	}
	if err := sender.Send(itemCtx, item.email, subject, message); err != nil {
		return err
	}
	return s.repo.markDelivered(itemCtx, item.hash)
}
