# Panduan keuangan AI Rantau+

Korpus `ai-service/knowledge/finance.json` berisi sembilan entri ber-ID. Empat entri lama dipertahankan, lalu lima topik ditambahkan: cakupan, dana cadangan, proyeksi saldo, kewajiban, dan anggaran/tabungan mahasiswa. Format tiap entri tetap `id`, `title`, `keywords`, `text`; hasil retrieval mengembalikan ID dokumen sebagai `sources[].id`, bukan URL.

## Dasar dan sumber

| ID | Dasar klaim | Sumber yang ditinjau |
| --- | --- | --- |
| S1 | Rumus dana tersedia, cakupan, proyeksi dan definisi kewajiban adalah perilaku aplikasi, bukan rekomendasi umum. | `backend/internal/domain/finance/summary.go` dan `backend/internal/modules/finance/service.go` pada baseline `b5e14e5176aae55ea62d3b2d910835d50f1ac604`; implementasi kewajiban pada `backend/internal/modules/finance/` di baseline yang sama. |
| S2 | Pelunasan mencatat pengeluaran dan mengubah status tagihan dalam transaksi; tanggal jatuh tempo menentukan dampak periode. | `backend/internal/modules/finance/obligation.go` (`pay`) dan `backend/internal/modules/finance/setup_repository.go` (`readTotals`, `due_date <= next`) pada baseline yang sama. |
| S3 | Anggaran mengikuti pemasukan, mendahulukan kebutuhan, membedakan kebutuhan/keinginan, dan mencatat pengeluaran. | Kemenkeu, [Tujuh Tips Cara Mengatur Keuangan Rumah Tangga di Awal Tahun](https://mediakeuangan.kemenkeu.go.id/article/show/tujuh-tips-cara-mengatur-keuangan-rumah-tangga-di-awal-tahun), 31 Januari 2023; bagian 3–5. |
| S4 | Dana darurat membantu menghadapi pengeluaran tak terduga; kebiasaan menyisihkan bertahap dan memisahkan dana harian dibahas sebagai panduan umum. | Kemenkeu, [4 Tips Menyiapkan Dana Darurat yang Ideal](https://mediakeuangan.kemenkeu.go.id/article/show/4-tips-menyiapkan-dana-darurat-yang-ideal), 1 Juni 2022; bagian 2–4. |

S3 dan S4 diringkas dengan kata-kata sendiri; korpus tidak menyalin paragraf sumber. Sumber eksternal diakses 6 Desember 2026. Rujukan S1/S2 mengikat deskripsi fitur ke kode pada baseline yang tercantum, bukan menyatakan bahwa ambang atau rumus aplikasi disahkan OJK.

## Batas penggunaan

Korpus memberi penjelasan konsep dan perilaku produk, bukan kalkulator akun. Untuk nominal atau metrik pengguna, AI tidak boleh menghitung sendiri dari pesan atau menebak data privat; gunakan hasil Financial Engine Go yang terikat pada sesi pengguna. Ambang coverage adalah aturan Rantau+, bukan standar universal. Proyeksi bukan jaminan hasil. Dana cadangan dalam rumus adalah pengurangan saldo tersedia, bukan transfer otomatis atau rekening tersendiri. Panduan menabung tidak menetapkan rasio wajib, produk investasi, maupun hasil yang dijamin.

Korpus AI Service tidak otomatis membuat topik tersedia lewat tool `lookup_guide` Go. Allowlist Go saat baseline hanya menerima `Safe-to-Spend`, `Dana tersedia`, `Financial Runway`, dan `Status risiko keuangan`; lima topik baru belum dapat dipanggil melalui jalur panduan tersebut sampai perubahan terpisah disetujui.

## Pemeriksaan

Tes `ai-service/test/finance.test.js` memeriksa skema dan ID, retrieval kueri topik, sumber yang dikembalikan, RAG, fallback saat model gagal, serta endpoint internal loopback. Itu membuktikan perilaku AI Service offline, bukan integrasi route Go, aplikasi Flutter, maupun model/provider nyata.
