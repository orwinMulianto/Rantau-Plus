package auth

import (
	"bytes"
	"context"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

// Opt-in cross-language check; ordinary Go tests never launch Flutter.
func TestProfileFlutterAdapterPostgres(t *testing.T) {
	if os.Getenv("PROFILE_FLUTTER_ACCEPTANCE") != "true" {
		t.Skip("opt in with PROFILE_FLUTTER_ACCEPTANCE=true and PROFILE_TEST_DATABASE_URL")
	}
	dsn := os.Getenv("PROFILE_TEST_DATABASE_URL")
	if dsn == "" {
		t.Fatal("disposable PROFILE_TEST_DATABASE_URL required")
	}
	bin := os.Getenv("FLUTTER_PROFILE_TEST_BIN")
	if !filepath.IsAbs(bin) {
		t.Fatal("absolute installed FLUTTER_PROFILE_TEST_BIN required")
	}
	if _, err := os.Stat(bin); err != nil {
		t.Fatal(err)
	}
	db := testPool(t, dsn)
	svc, err := NewService(NewRepository(db), bytes.Repeat([]byte{1}, 32), "")
	if err != nil {
		t.Fatal(err)
	}
	password := "Kertas profil lokal aman"
	hash, err := svc.password.hash(t.Context(), password)
	if err != nil {
		t.Fatal(err)
	}
	if err := db.Exec(`INSERT INTO users(name,email,password_hash,email_verified_at,timezone)
		VALUES ('Before Flutter','flutter-profile@example.test',?,now(),'Asia/Jakarta')`, hash).Error; err != nil {
		t.Fatal(err)
	}
	router := gin.New()
	RegisterRoutes(router.Group("/api/v1"), svc)
	server := httptest.NewServer(router)
	t.Cleanup(server.Close)
	ctx, cancel := context.WithTimeout(t.Context(), 120*time.Second)
	defer cancel()
	args := []string{"test", "--no-pub", "test/profile_live_backend_test.dart", "--reporter", "expanded"}
	if runtime.GOOS == "windows" {
		args = append([]string{"/c", bin}, args...)
		bin = "cmd.exe"
	}
	command := exec.CommandContext(ctx, bin, args...)
	_, source, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("cannot resolve checked-out mobile directory")
	}
	command.Dir = filepath.Clean(filepath.Join(filepath.Dir(source), "../../../../mobile"))
	command.Env = append(os.Environ(), "PROFILE_FLUTTER_API_URL="+server.URL, "PROFILE_FLUTTER_EMAIL=flutter-profile@example.test", "PROFILE_FLUTTER_PASSWORD="+password)
	output, err := command.CombinedOutput()
	clean := strings.ReplaceAll(string(output), password, "[REDACTED]")
	if err != nil {
		t.Fatalf("actual Flutter adapter acceptance failed: %v\n%s", err, clean)
	}
	var name, city, zone string
	if err := db.Raw(`SELECT name,city,timezone FROM users WHERE email='flutter-profile@example.test'`).Row().Scan(&name, &city, &zone); err != nil {
		t.Fatal(err)
	}
	if name != "Flutter actual" || city != "Malang" || zone != "Asia/Makassar" {
		t.Fatalf("actual adapter did not persist expected profile: %q %q %q", name, city, zone)
	}
	t.Log(clean)
	t.Log("actual installed Flutter repository -> loopback Go auth/login/profile -> disposable PostgreSQL readback PASS; not physical-device/UI visual acceptance")
}
