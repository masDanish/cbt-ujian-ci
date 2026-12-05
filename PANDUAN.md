# Panduan Tugas CodeIgniter: Simpan Jawaban per Soal

## 0. Konsep (pahami dulu, kemungkinan ditanya penguji)

**Sistem lama:** semua jawaban disimpan sebagai satu teks di `h_ujian.list_jawaban`, contoh `1:B:N,2:A:N,3:D:N`. Setiap simpan, seluruh teks disusun ulang dan ditimpa, jadi jawaban soal lain ikut di-update.

**Sistem baru:** tabel `h_ujian_detail`, satu baris untuk satu nomor soal.

| id | h_ujian_id | nomor_urut | id_soal | jawaban | ragu |
|----|-----------|-----------|---------|---------|------|
| 1 | 10 | 1 | 5 | B | N |
| 2 | 10 | 2 | 8 | NULL | N |

Alur:
1. Klik **Mulai** → dibuat baris nomor 1 s/d jumlah soal, `jawaban` masih NULL.
2. Pilih jawaban atau klik Ragu → browser mengirim **nomor itu saja**.
3. Server menjalankan `UPDATE ... WHERE h_ujian_id = ? AND nomor_urut = ?`.
4. Selesai → nilai dihitung dari `h_ujian_detail`.

## 1. Struktur folder dan file

```
folder-aplikasi/
├── application/
│   ├── config/
│   │   ├── config.php            <- cek timezone, base_url
│   │   └── database.php          <- koneksi database
│   ├── controllers/
│   │   ├── Ujian.php             <- DIUBAH (mulai, simpan, nilai)
│   │   └── Settings.php          <- DIUBAH (1 baris)
│   ├── models/
│   │   └── Ujian_model.php       <- DIUBAH (query tabel detail)
│   └── views/ujian/
│       ├── token.php             (tombol Mulai, tidak diubah)
│       └── sheet.php             (lembar ujian, tidak diubah)
├── assets/dist/js/app/ujian/
│   └── sheet.js                  <- DIUBAH (kirim 1 nomor)
├── sql/
│   ├── ci_online_test.sql        (database asli)
│   └── update_jawaban_per_soal.sql   <- BARU
├── system/  vendor/  uploads/    (jangan diubah)
├── .htaccess
└── index.php
```

## 2. Menyiapkan aplikasi di komputer

1. Pasang XAMPP dengan **PHP 7.4**. Aplikasi ini tidak berjalan normal di PHP 8.
2. Unduh aplikasi dari link di soal, atau dari repo pembuatnya: https://github.com/arfandotid/ujian-online-ci
3. Ekstrak ke `C:\xampp\htdocs\ujian`.
4. Jalankan Apache dan MySQL, buka `http://localhost/phpmyadmin`.
5. Buat database lalu import file SQL bawaan. Versi GitHub: `ci_online_test`. Versi blog: `cbt`.
6. Samakan nama database di `application/config/database.php`.
7. Buka `http://localhost/ujian`.

Akun:
- Versi GitHub, admin: `admin@admin.com` / `password`. Akun baru dosen/mahasiswa memakai NIP/NIM sebagai password.
- Versi blog (menurut salinan postingannya): admin `admin@admin.com` / `password`, dosen `obet@obet.com` / `90698721`, mahasiswa `sule@sule.com` / `1630511000`.

**Backup folder dan database sebelum mengubah apa pun.** Sebaiknya rekam juga perilaku lama untuk perbandingan di video.

## 3. Tambah tabel baru

Di phpMyAdmin, pilih database, tab **SQL**, jalankan:

```sql
-- Jalankan SEKALI di database aplikasi, setelah import database asli.
CREATE TABLE `h_ujian_detail` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `h_ujian_id` int(11) NOT NULL,
  `nomor_urut` int(11) NOT NULL,
  `id_soal` int(11) NOT NULL,
  `jawaban` char(1) DEFAULT NULL,
  `ragu` enum('Y','N') NOT NULL DEFAULT 'N',
  `updated_at` datetime DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ujian_nomor` (`h_ujian_id`,`nomor_urut`),
  CONSTRAINT `fk_detail_h_ujian` FOREIGN KEY (`h_ujian_id`)
    REFERENCES `h_ujian` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
```

Lalu hapus riwayat ujian lama (format lama tidak terbaca oleh kode baru) dan buka kembali jadwal ujian contoh. **Ini menghapus semua nilai lama, jalankan hanya di database latihan.**

```sql
DELETE FROM h_ujian;
UPDATE m_ujian SET tgl_mulai = NOW() - INTERVAL 1 HOUR,
       terlambat = NOW() + INTERVAL 7 DAY, waktu = 20;
```
Token ujian bisa dilihat di menu Ujian milik dosen, atau di tabel `m_ujian`.

## 4. Ubah model: `application/models/Ujian_model.php`

Hapus fungsi `ambilSoal` dan `getJawaban` yang lama, ganti dengan:

```php
    // Saat mulai ujian: satu baris untuk setiap nomor soal
    public function buatDetail($h_ujian_id, $soal)
    {
        $rows = [];
        foreach (array_values($soal) as $i => $s) {
            $rows[] = [
                'h_ujian_id' => $h_ujian_id,
                'nomor_urut' => $i + 1,
                'id_soal'    => $s->id_soal,
                'jawaban'    => null,
                'ragu'       => 'N'
            ];
        }
        if ($rows) {
            $this->db->insert_batch('h_ujian_detail', $rows);
        }
    }

    // Soal + jawaban tersimpan, urut sesuai nomor
    public function getLembarSoal($h_ujian_id)
    {
        $this->db->select('s.*, d.nomor_urut, d.jawaban AS jawaban_mhs, d.ragu');
        $this->db->from('h_ujian_detail d');
        $this->db->join('tb_soal s', 's.id_soal = d.id_soal');
        $this->db->where('d.h_ujian_id', $h_ujian_id);
        $this->db->order_by('d.nomor_urut', 'ASC');
        return $this->db->get()->result();
    }

    public function getSesi($id, $mahasiswa_id)
    {
        return $this->db->get_where('h_ujian', ['id' => $id, 'mahasiswa_id' => $mahasiswa_id])->row();
    }

    // Inti tugas: update hanya satu nomor
    public function simpanJawaban($h_ujian_id, $nomor, $jawaban, $ragu)
    {
        $this->db->where('h_ujian_id', $h_ujian_id);
        $this->db->where('nomor_urut', $nomor);
        return $this->db->update('h_ujian_detail', [
            'jawaban'    => $jawaban,
            'ragu'       => $ragu,
            'updated_at' => date('Y-m-d H:i:s')
        ]);
    }

    public function getJawaban($h_ujian_id)
    {
        $this->db->select('d.jawaban, s.jawaban AS kunci, s.bobot');
        $this->db->from('h_ujian_detail d');
        $this->db->join('tb_soal s', 's.id_soal = d.id_soal');
        $this->db->where('d.h_ujian_id', $h_ujian_id);
        return $this->db->get()->result();
    }
```

## 5. Ubah controller: `application/controllers/Ujian.php`

### 5a. Fungsi `index()`: generate saat Mulai

Ganti bagian dari `if ($cek_sudah_ikut < 1) {` sampai sebelum `$arr_opsi = ...` dengan:

```php
		if ($cek_sudah_ikut < 1) {
			$waktu_selesai 	= date('Y-m-d H:i:s', strtotime("+{$ujian->waktu} minute"));

			$input = [
				'ujian_id' 		=> $id,
				'mahasiswa_id'	=> $mhs->id_mahasiswa,
				'list_soal'		=> implode(',', array_column($soal, 'id_soal')),
				'list_jawaban' 	=> '', // tidak dipakai lagi
				'jml_benar'		=> 0,
				'nilai'			=> 0,
				'nilai_bobot'	=> 0,
				'tgl_mulai'		=> date('Y-m-d H:i:s'),
				'tgl_selesai'	=> $waktu_selesai,
				'status'		=> 'Y'
			];

			// Header dan detail harus tersimpan dua-duanya, atau batal semua
			$this->db->trans_start();
			$this->master->create('h_ujian', $input);
			$this->ujian->buatDetail($this->db->insert_id(), $soal);
			$this->db->trans_complete();

			if ($this->db->trans_status() === FALSE) {
				show_error('Gagal menyiapkan lembar jawaban. Silakan ulangi.');
			}

			// Setelah insert wajib refresh dulu
			redirect('ujian/?key='.urlencode($key));
		}

		$detail_tes 	= $h_ujian->row();
		$soal_urut_ok	= $this->ujian->getLembarSoal($detail_tes->id);
```

### 5b. Masih di `index()`, di dalam perulangan pembuat HTML

| Cari | Ganti menjadi |
|---|---|
| `$vrg = $arr_jawab[$s->id_soal]["r"] == "" ? ... ;` | `$vrg = $s->ragu;` |
| `$arr_jawab[$s->id_soal]["j"] == strtoupper($arr_opsi[$j])` | `$s->jawaban_mhs === strtoupper($arr_opsi[$j])` |
| `<div class="funkyradio-success" onclick="return simpan_sementara();">` | `<div class="funkyradio-success">` |

### 5c. Ganti `simpan_satu()` dan `simpan_akhir()` (sampai akhir file)

```php
	/** Ambil sesi ujian, pastikan milik mahasiswa yang sedang login */
	private function sesi_milik_saya()
	{
		$this->akses_mahasiswa();
		$id_tes = $this->encryption->decrypt($this->input->post('id', true));
		return $id_tes ? $this->ujian->getSesi($id_tes, $this->mhs->id_mahasiswa) : null;
	}

	public function simpan_satu()
	{
		$sesi = $this->sesi_milik_saya();

		// Toleransi 10 detik untuk request yang terkirim saat waktu habis
		if (!$sesi || $sesi->status !== 'Y' || time() > strtotime($sesi->tgl_selesai) + 10) {
			return $this->output_json(['status'=>false, 'pesan'=>'Sesi ujian tidak berlaku']);
		}

		$nomor 		= (int) $this->input->post('nomor', true);
		$jawaban 	= (string) $this->input->post('jawaban', true);
		$ragu 		= $this->input->post('ragu', true) === 'Y' ? 'Y' : 'N';

		if ($nomor < 1 || !in_array($jawaban, ['', 'A', 'B', 'C', 'D', 'E'], true)) {
			return $this->output_json(['status'=>false, 'pesan'=>'Data tidak valid']);
		}

		// Hanya SATU baris yang di-update
		$ok = $this->ujian->simpanJawaban($sesi->id, $nomor, $jawaban === '' ? null : $jawaban, $ragu);
		$this->output_json(['status'=>$ok]);
	}

	public function simpan_akhir()
	{
		$sesi = $this->sesi_milik_saya();
		if (!$sesi || $sesi->status !== 'Y') {
			return $this->output_json(['status'=>false, 'pesan'=>'Sesi ujian tidak berlaku']);
		}

		$jawaban_mhs 	= $this->ujian->getJawaban($sesi->id);
		$jumlah_soal 	= count($jawaban_mhs);
		$jumlah_benar 	= 0;
		$total_bobot 	= 0;

		foreach ($jawaban_mhs as $j) {
			$total_bobot += $j->bobot;
			if ($j->jawaban !== null && $j->jawaban === $j->kunci) {
				$jumlah_benar++;
			}
		}

		$pembagi = max($jumlah_soal, 1);
		$d_update = [
			'jml_benar'		=> $jumlah_benar,
			'nilai'			=> number_format(floor($jumlah_benar / $pembagi * 100), 0),
			'nilai_bobot'	=> number_format(floor($total_bobot / $pembagi * 100), 0), // rumus asli aplikasi
			'status'		=> 'N'
		];

		$this->master->update('h_ujian', $d_update, 'id', $sesi->id);
		$this->output_json(['status'=>TRUE, 'data'=>$d_update]);
	}
}
```

## 6. Ubah `application/controllers/Settings.php`

Di fungsi `truncate()`, tambahkan tabel baru di awal daftar:

```php
$tables = ['h_ujian_detail', 'h_ujian', /* ...sisanya tetap... */];
```

## 7. Ubah `assets/dist/js/app/ujian/sheet.js`

**7a.** Di `$(document).ready`, di bawah `simpan_sementara();` tambahkan:

```js
    // Simpan HANYA saat pilihan jawaban berubah
    $("#ujian").on("change", "input[type=radio]", function () {
        var nomor = this.name.split("_")[1];
        simpan_sementara();
        simpan(nomor);
    });
```

**7b.** Hapus baris `simpan();` di dalam `buka()`, `next()`, dan `back()`. Pindah soal tidak perlu menyimpan.

**7c.** Di `tidak_jawab()`, ganti `simpan();` menjadi `simpan(id_step);`

**7d.** Ganti semua kode dari `function simpan()` sampai akhir file dengan:

```js
var antrian = Promise.resolve(); // request dikirim berurutan
var gagal = {};                  // nomor yang belum berhasil tersimpan

// Kirim satu nomor saja
function simpan(nomor) {
    antrian = antrian.then(function () {
        return new Promise(function (resolve) {
            var data = {
                id: id_tes,
                nomor: nomor,
                jawaban: $("input[name=opsi_" + nomor + "]:checked").val() || "",
                ragu: $("#rg_" + nomor).val()
            };
            var csrf = $("#ujian input[name=csrf_test_name]");
            data[csrf.attr("name")] = csrf.val();

            $.ajax({
                type: "POST",
                url: base_url + "ujian/simpan_satu",
                data: data,
                dataType: "json"
            }).done(function (r) {
                if (r.status) {
                    delete gagal[nomor];
                } else {
                    gagal[nomor] = true;
                }
            }).fail(function () {
                gagal[nomor] = true;
            }).always(resolve);
        });
    });
    return antrian;
}

function selesai(paksa) {
    // coba lagi yang gagal, lalu tunggu semua selesai
    Object.keys(gagal).forEach(function (nomor) { simpan(nomor); });

    antrian.then(function () {
        if (!paksa && Object.keys(gagal).length) {
            alert("Jawaban nomor " + Object.keys(gagal).join(", ") + " belum tersimpan. Cek koneksi lalu coba lagi.");
            return;
        }
        ajaxcsrf();
        $.ajax({
            type: "POST",
            url: base_url + "ujian/simpan_akhir",
            data: { id: id_tes },
            success: function (r) {
                if (r.status) {
                    window.location.href = base_url + "ujian/list";
                }
            }
        });
    });
}

function waktuHabis() {
    selesai(true);
    alert("Waktu ujian telah habis!");
}

function simpan_akhir() {
    if (confirm("Yakin ingin mengakhiri tes?")) {
        selesai(false);
    }
}
```

Setelah itu tekan **Ctrl+F5** di browser agar JavaScript lama tidak dipakai dari cache.

## 8. Pengujian

1. Login mahasiswa, pilih ujian, isi token, klik Mulai.
2. Di phpMyAdmin jalankan:
```sql
SELECT * FROM h_ujian_detail ORDER BY h_ujian_id, nomor_urut;
```
Harus muncul baris sejumlah soal, `jawaban` NULL.

3. Jawab nomor 1, refresh tabel: hanya baris 1 yang terisi.
4. Tunggu beberapa detik, jawab nomor 2: `updated_at` baris 1 **tidak berubah**. Ini bukti utama tugas.
5. Buka DevTools (F12) → Network → klik `simpan_satu`: data yang dikirim hanya satu `nomor`.
6. Refresh halaman ujian: jawaban tetap tercentang.
7. Klik Selesai, cek nilai di `h_ujian`.

## 9. Pengumpulan: video (disarankan) atau hosting

**Skenario video (3–5 menit):**
1. Jelaskan masalah lama (satu kolom ditimpa semua).
2. Tunjukkan tabel baru.
3. Klik Mulai, tunjukkan baris otomatis terbentuk.
4. Jawab soal 1 lalu soal 2, tunjukkan `updated_at`.
5. Tunjukkan tab Network.
6. Selesaikan ujian dan tunjukkan nilai.

**Jika memakai hosting gratis (contoh InfinityFree):**
1. Pastikan paketnya menyediakan PHP 7.4 sebelum mulai.
2. Buat akun dan database di panel hosting.
3. InfinityFree gratis **tidak mendukung trigger MySQL**: hapus blok `DELIMITER` / `CREATE TRIGGER` dari file SQL sebelum import. Akibatnya, ubah/hapus data dosen tidak otomatis mengubah akun loginnya.
4. Import SQL asli, lalu `update_jawaban_per_soal.sql`.
5. Upload isi folder ke `htdocs`, sesuaikan `database.php`.
6. Di `config.php`, isi `$config['base_url'] = 'https://domain-anda/';` dan hapus baris `base_url .=` di bawahnya.
7. **Ganti password bawaan** admin dan akun contoh.

## 10. Masalah umum

| Gejala | Solusi |
|---|---|
| Banyak pesan "Deprecated" / error | Gunakan PHP 7.4 |
| Soal tidak muncul setelah Mulai | Hapus baris lama di `h_ujian`, mulai ulang |
| `simpan_satu` error 403 | Muat ulang halaman (token CSRF kedaluwarsa) |
| Table `h_ujian_detail` doesn't exist | Langkah 3 belum dijalankan |
| Perubahan JS tidak terasa | Ctrl+F5 |
| Waktu ujian tidak sesuai | Cek `date_default_timezone_set` di `config.php` |

## Catatan tambahan
- `nilai_bobot` memakai rumus asli aplikasi: menjumlah bobot semua soal, benar maupun salah. Tidak diubah karena di luar tugas, tetapi boleh Anda sebutkan sebagai temuan.
- Kunci jawaban tetap dibaca dari `tb_soal` di server.
