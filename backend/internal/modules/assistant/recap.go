package assistant

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"regexp"
	"strconv"
	"strings"
	"time"

	"rantauplus/backend/internal/domain/finance"
)

// RecapReader reads the spending recap of the user's active period.
type RecapReader interface {
	SpendingRecapForAccount(ctx context.Context, accountID, timezone, category string) (*finance.Recap, error)
}

const savingSuggestion = "Aku ingin lebih hemat"

var (
	recapIntent  = regexp.MustCompile(`\b(?:rekap|ringkasan|ringkas)\b.*\b(?:pengeluaran\w*|belanja\w*|transaksi|hari|minggu|seminggu)\b|\bpengeluaran(?:ku| saya| aku)? (?:minggu ini|seminggu|7 hari)\b`)
	savingIntent = regexp.MustCompile(`\b(?:ingin|mau|pengen|pingin) (?:lebih )?hemat\b`)
	recapTopic   = regexp.MustCompile(`\brekap (.+?) (?:7 hari|seminggu|minggu ini)\b`)
	monthNames   = [...]string{"Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"}
)

// wantsRecap reports whether a lowercase message asks for the spending recap.
func wantsRecap(message string) bool {
	return recapIntent.MatchString(message) || savingIntent.MatchString(message)
}

// recapCategory reads the category of a lowercase "rekap <kategori> 7 hari" message.
func recapCategory(message string) string {
	match := recapTopic.FindStringSubmatch(message)
	if match == nil {
		return ""
	}
	category := strings.TrimSpace(strings.TrimPrefix(match[1], "pengeluaran "))
	switch category {
	case "pengeluaran", "pengeluaranku", "belanja", "belanjaku", "transaksi", "keuangan", "keuanganku":
		return ""
	}
	return category
}

func recapPlan(category string) Plan {
	args, _ := json.Marshal(map[string]string{"category": category})
	return Plan{Tool: "spending_recap", Arguments: args}
}

// spendingRecap answers from the finance engine's recap. saving asks which
// category to cut instead of showing the totals.
func spendingRecap(ctx context.Context, reader FinanceReader, account, timezone, category string, saving bool) (Answer, error) {
	recaps, ok := reader.(RecapReader)
	if !ok {
		return companionAnswer("recap_unavailable", "Rekap pengeluaran belum tersedia saat ini."), nil
	}
	recap, err := recaps.SpendingRecapForAccount(ctx, account, timezone, category)
	note := ""
	if errors.Is(err, finance.ErrUnknownCategory) {
		note = "Kategori itu belum ada, jadi ini rekap semua pengeluaran. "
		recap, err = recaps.SpendingRecapForAccount(ctx, account, timezone, "")
	}
	if err != nil {
		return Answer{}, err
	}
	if recap == nil {
		return companionAnswer("setup_required", "Isi Financial Setup untuk periode ini supaya aku bisa merekap pengeluaranmu."), nil
	}
	if saving && recap.Category == nil {
		return savingAnswer(*recap, note), nil
	}
	return recapAnswer(*recap, note), nil
}

func recapAnswer(recap finance.Recap, note string) Answer {
	answer := companionAnswer("recap", "")
	answer.Recap, answer.Transactions = &recap, recap.Recent
	span := dateSpan(recap.From, recap.To)
	var text strings.Builder
	text.WriteString(note)
	if recap.Category == nil {
		answer.Title = fmt.Sprintf("Ringkasan %d hari", recap.Days)
		if recap.TotalExpense == 0 {
			fmt.Fprintf(&text, "Belum ada pengeluaran tercatat pada %s.", span)
		} else {
			top := recap.Categories[0]
			fmt.Fprintf(&text, "Pengeluaranmu %s %s dari %d transaksi, rata-rata %s/hari. Terbesar di %s (%s).",
				span, rupiah(recap.TotalExpense), recap.TransactionCount, rupiah(recap.DailyAverage), top.Name, rupiah(top.Amount))
			answer.Suggestions = []string{savingSuggestion}
		}
	} else {
		name := recap.Category.Name
		answer.Title = fmt.Sprintf("Rekap %s %d hari", name, recap.Days)
		if recap.TotalExpense == 0 {
			fmt.Fprintf(&text, "Belum ada pengeluaran %s tercatat pada %s.", name, span)
		} else {
			fmt.Fprintf(&text, "Pengeluaran %s pada %s %s dari %d transaksi, rata-rata %s/hari. Untuk lebih hemat, coba jaga di bawah %s/hari.",
				name, span, rupiah(recap.TotalExpense), recap.TransactionCount, rupiah(recap.DailyAverage), rupiah(recap.DailyAverage))
		}
		answer.Suggestions = []string{fmt.Sprintf("Ringkasan %d hari", finance.RecapDays)}
	}
	if recap.ObligationTotal > 0 {
		fmt.Fprintf(&text, " Pelunasan tagihan %s dihitung terpisah.", rupiah(recap.ObligationTotal))
	}
	if recap.Days < finance.RecapDays {
		fmt.Fprintf(&text, " Periode ini baru berjalan %d hari, jadi rekap dimulai dari awal periode.", recap.Days)
	}
	answer.Answer = text.String()
	return answer
}

func savingAnswer(recap finance.Recap, note string) Answer {
	answer := companionAnswer("recap", "")
	answer.Title, answer.Recap = "Mau hemat di mana?", &recap
	span := dateSpan(recap.From, recap.To)
	if len(recap.Categories) == 0 {
		answer.Answer = note + fmt.Sprintf("Belum ada pengeluaran tercatat pada %s, jadi belum ada kategori untuk dihemat. Catat pengeluaranmu dulu, ya.", span)
		return answer
	}
	top := recap.Categories[0]
	answer.Answer = note + fmt.Sprintf("Pilih kategori yang mau kamu hemat. Pengeluaran terbesarmu pada %s ada di %s (%s).", span, top.Name, rupiah(top.Amount))
	for _, category := range recap.Categories[:min(3, len(recap.Categories))] {
		answer.Suggestions = append(answer.Suggestions, fmt.Sprintf("Rekap %s %d hari", category.Name, finance.RecapDays))
	}
	return answer
}

// dateSpan writes a date range the way the app does, such as "1–7 Des".
func dateSpan(from, to string) string {
	start, startErr := time.Parse("2006-01-02", from)
	end, endErr := time.Parse("2006-01-02", to)
	if startErr != nil || endErr != nil {
		return from + "–" + to
	}
	month := func(t time.Time) string { return monthNames[t.Month()-1] }
	switch {
	case from == to:
		return fmt.Sprintf("%d %s", end.Day(), month(end))
	case start.Year() != end.Year():
		return fmt.Sprintf("%d %s %d–%d %s %d", start.Day(), month(start), start.Year(), end.Day(), month(end), end.Year())
	case start.Month() != end.Month():
		return fmt.Sprintf("%d %s–%d %s", start.Day(), month(start), end.Day(), month(end))
	default:
		return fmt.Sprintf("%d–%d %s", start.Day(), end.Day(), month(end))
	}
}

// rupiah formats an amount like the app, such as Rp1.300.000.
func rupiah(amount int64) string {
	sign := ""
	digits := strconv.FormatInt(amount, 10)
	if amount < 0 {
		sign, digits = "-", digits[1:]
	}
	var grouped strings.Builder
	for i, digit := range digits {
		if i > 0 && (len(digits)-i)%3 == 0 {
			grouped.WriteByte('.')
		}
		grouped.WriteRune(digit)
	}
	return sign + "Rp" + grouped.String()
}
