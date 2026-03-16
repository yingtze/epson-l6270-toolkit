# Changelog

Semua perubahan penting pada **epson-l6270-toolkit** didokumentasikan di sini.

Mengikuti konvensi [Keep a Changelog](https://keepachangelog.com/en/1.0.0/)
dan [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [Unreleased]

### Direncanakan
- Deteksi level tinta via SNMP (`snmpget`)
- Notifikasi email saat print job selesai
- Support printer lain selain L6270
- Mode interaktif (TUI) untuk `print_queue_manager.sh`
- Flag `--json` untuk output machine-readable di semua script

---

## [1.0.0] — 2026-03-16

Rilis pertama toolkit lengkap untuk Epson L6270 via CUPS di macOS.

### Ditambahkan — `print.sh`
- Print file ke printer via CUPS dengan satu perintah
- Opsi copies (`-c`), halaman (`-p`), duplex (`-d`), landscape (`-o`)
- Pilihan ukuran kertas: A4, Letter, Legal (`-m`)
- Pilihan kualitas cetak: draft, normal, high (`-q`)
- Custom job title di print queue (`-t`)
- Override printer target (`-x`)
- Daftar semua printer tersedia (`-l`)
- Validasi file dan status printer sebelum mengirim job

### Ditambahkan — `printer_status.sh`
- Tampilkan status printer: idle, mencetak, stopped/offline
- Tampilkan default printer aktif
- Tampilkan print queue dan active jobs
- Info detail printer dari CUPS (`lpstat -l`)
- Mode `--watch` untuk live monitoring tiap 5 detik

### Ditambahkan — `batch_print.sh`
- Print banyak file sekaligus dengan satu perintah
- Load daftar file dari `.txt` via `--from-list`
- Opsi global: copies, paper, duplex, quality
- Jeda antar job yang bisa dikonfigurasi (`--delay`)
- Mode `--dry-run` untuk simulasi tanpa benar-benar print
- Laporan akhir: berhasil / gagal / dilewati
- Skip otomatis file yang tidak ditemukan tanpa menghentikan batch

### Ditambahkan — `print_scheduler.sh`
- Jadwalkan print pada jam tertentu (`--at HH:MM`)
- Jadwalkan print setelah X menit (`--in <menit>`)
- Mode background (`--bg`) agar terminal tidak terblokir
- Notifikasi macOS saat job berhasil atau gagal
- Daftar semua scheduled jobs beserta PID (`--list`)
- Cancel job yang terjadwal via PID (`--cancel <pid>`)
- Otomatis hitung delay ke hari berikutnya jika waktu sudah lewat

### Ditambahkan — `print_log.sh`
- Baca riwayat print dari CUPS page log (`/var/log/cups/page_log`)
- Tampilkan N job terakhir (`-n`)
- Filter by tanggal (`--date`) dan username (`--user`)
- Export riwayat ke file CSV (`--export`)
- Tampilkan statistik: total job, total halaman, top files (`--stats`)
- Hapus log CUPS (`--clear`, butuh sudo)

### Ditambahkan — `print_queue_manager.sh`
- Tampilkan semua job di queue beserta status printer
- Cancel job tertentu atau semua job sekaligus
- Pause dan resume printer (`cupsdisable` / `cupsenable`)
- Hold job agar tidak langsung dicetak, release saat siap
- Set prioritas job (1–100)
- Pindah job ke printer lain (`lpmove`)
- Mode `watch` untuk monitor queue secara real-time tiap 3 detik

---

[Unreleased]: https://github.com/yingtze/epson-l6270-toolkit/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/yingtze/epson-l6270-toolkit/releases/tag/v1.0.0
