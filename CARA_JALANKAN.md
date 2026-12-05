# Cara Menjalankan (perubahan kode sudah terpasang)

1. Pasang XAMPP dengan **PHP 7.4**.
2. Ekstrak zip, salin folder `ujian` ke `C:\xampp\htdocs\`.
3. Start **Apache** dan **MySQL** di XAMPP Control Panel.
4. Buka `http://localhost/phpmyadmin`, buat database baru: `ci_online_test`.
5. Pilih database itu, tab **Import**, pilih `ujian/sql/database_lengkap.sql`.
   Cukup file ini saja, tidak perlu import SQL lainnya.
6. Buka `http://localhost/ujian`.

## Akun contoh
| Peran | Email | Password |
|---|---|---|
| Admin | admin@admin.com | password |
| Dosen (First Test) | korosensei@gmail.com | 12345678 |
| Mahasiswa | mghifariarfan@gmail.com | 12183018 |

Token ujian **First Test**: `DPEHL`

## Mengulang ujian (untuk latihan atau rekam ulang)
Jalankan di tab SQL phpMyAdmin:

```sql
DELETE FROM h_ujian;
UPDATE m_ujian SET tgl_mulai = NOW() - INTERVAL 1 HOUR,
       terlambat = NOW() + INTERVAL 7 DAY;
```
Baris di `h_ujian_detail` ikut terhapus otomatis.

Konfigurasi database ada di `application/config/database.php` (default: user `root`, tanpa password).

Sumber aplikasi asli: https://github.com/arfandotid/ujian-online-ci (lisensi MIT, lihat file LICENSE).
