# Naskah Presentasi Video (sekitar 5 menit)

## Siapkan sebelum merekam
- Reset ujian (lihat CARA_JALANKAN.md).
- Tab 1: aplikasi, sudah di halaman login.
- Tab 2: phpMyAdmin, database `ci_online_test`, tab SQL.
- Editor kode: buka `Ujian.php`, `Ujian_model.php`, `sheet.js`.
- Simpan query ini untuk dipakai berulang:

```sql
SELECT nomor_urut, id_soal, jawaban, ragu, updated_at
FROM h_ujian_detail ORDER BY nomor_urut;
```

## 1. Pembukaan (20 detik)
**Tampilkan:** halaman login.
**Ucapkan:** "Perkenalkan, saya [nama]. Saya akan mendemokan perubahan sistem ujian CBT berbasis CodeIgniter 3, khususnya cara penyimpanan jawaban."

## 2. Masalah sistem lama (40 detik)
**Tampilkan:** struktur tabel `h_ujian`, kolom `list_jawaban`.
**Ucapkan:** "Sebelumnya semua jawaban disimpan dalam satu kolom teks, contohnya 1:B:N,2:A:N. Setiap menyimpan, seluruh teks disusun ulang dan ditimpa. Jadi saat menjawab nomor 2, jawaban nomor 1 ikut ter-update."

## 3. Solusi (40 detik)
**Tampilkan:** struktur tabel `h_ujian_detail`.
**Ucapkan:** "Saya menambahkan tabel h_ujian_detail. Satu baris mewakili satu nomor soal. Baris dibuat saat ujian dimulai, dan saat menjawab hanya baris nomor tersebut yang di-update."

## 4. Demo mulai ujian (45 detik)
**Lakukan:** login mahasiswa, pilih First Test, isi token `DPEHL`, klik Mulai. Pindah ke phpMyAdmin, jalankan query.
**Ucapkan:** "Begitu ujian dimulai, otomatis terbentuk baris nomor 1 sampai 3. Kolom jawaban masih NULL."

## 5. Demo menjawab, bagian terpenting (90 detik)
**Lakukan:** jawab nomor 1, jalankan query. Tunggu 5 detik. Klik Next, jawab nomor 2, jalankan query lagi.
**Ucapkan:** "Setelah nomor 1 dijawab, hanya baris 1 yang terisi. Sekarang saya jawab nomor 2. Baris 2 terisi, sedangkan updated_at baris 1 tidak berubah. Artinya nomor 1 tidak ikut di-update."
**Lakukan:** tekan F12, tab Network, ubah jawaban nomor 2, klik `simpan_satu`, buka Payload.
**Ucapkan:** "Data yang dikirim hanya satu nomor beserta jawabannya, bukan seluruh jawaban."
**Lakukan:** klik Ragu, jalankan query.
**Ucapkan:** "Tombol Ragu juga hanya mengubah baris soal yang sedang dibuka."

## 6. Muat ulang dan selesai (40 detik)
**Lakukan:** refresh halaman ujian, tunjukkan jawaban masih ada. Jawab nomor 3, klik Selesai. Tunjukkan nilai di tabel `h_ujian`.
**Ucapkan:** "Jawaban tetap ada setelah halaman dimuat ulang. Nilai dihitung dari tabel detail."

## 7. Penjelasan kode (60 detik)
| Tampilkan | Ucapkan |
|---|---|
| `index()` di Ujian.php | "Saat mulai, header dan baris detail disimpan dalam satu transaksi." |
| `buatDetail()` di model | "Baris untuk semua nomor dimasukkan sekaligus dengan insert_batch." |
| `simpanJawaban()` di model | "Ini intinya: update dengan where h_ujian_id dan nomor_urut." |
| `simpan_satu()` | "Server memeriksa sesi milik mahasiswa yang login, waktu ujian, dan isi jawaban." |
| `simpan()` di sheet.js | "Penyimpanan hanya dipicu saat jawaban atau status ragu berubah, dan dikirim berurutan." |

## 8. Penutup (15 detik)
**Ucapkan:** "Kesimpulannya, setiap jawaban sekarang hanya meng-update satu baris soal terkait. Terima kasih."

## Kemungkinan pertanyaan penguji
- **Kenapa tabel baru, bukan tetap satu kolom?** Agar satu jawaban bisa di-update sendiri tanpa menulis ulang jawaban lain, dan datanya mudah di-query.
- **Kenapa baris dibuat di awal?** Saat menjawab cukup UPDATE, tidak perlu cek dulu apakah harus INSERT. Ini juga sesuai kisi-kisi soal.
- **Bagaimana jika koneksi putus saat menjawab?** Nomor yang gagal dicatat dan dikirim ulang saat klik Selesai.
- **Bagaimana jika halaman di-refresh?** Baris tidak dibuat ulang karena sistem memeriksa apakah sesi ujian sudah ada.
