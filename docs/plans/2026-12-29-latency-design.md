# Blood Desk 0.2 — dua panel gelap dan latensi

Acuan utama: [Microsoft Teams Files](https://mobbin.com/screens/baf96676-0919-4724-b8e6-15fc66814cde). Gunakan panel kiri yang lebih sempit, judul dan aksi dalam satu baris, ikon garis dan pemisah tipis. Tampilkan hanya tujuan yang berfungsi.

| Elemen | Peran | Mulai | Durasi | Gerak | Hubungan |
| --- | --- | --- | --- | --- | --- |
| Tombol | Utama | Pointer masuk | 150 ms | Perubahan warna | Mengikuti pointer |
| Ikon tombol | Pendukung | Bersamaan | 150 ms | Bergeser 2 px | Satu unit dengan tombol |
| Tombol ditekan | Utama | Tekan | Langsung | Masuk 1 px | Aksi saat dilepas |
| Status | Utama | Hasil operasi | 180 ms | Teks menjadi terang | Tanpa menahan input |
| Penanda tab | Pendukung | Klik tab | 180 ms | Geser horizontal | Isi berubah langsung, keyboard tanpa animasi |

Panel, baris berkas, video, pintasan dan fokus keyboard tetap diam. Lewati transisi jika animasi sistem dimatikan. Periksa pembalikan hover saat pointer cepat berpindah.

Untuk memperjelas pemisahan tugas seperti pada Teams, tampilkan Berkas dan Aktivitas sebagai tab. Simpan lima hasil terakhir hanya selama aplikasi berjalan, tanpa merekam input, nama berkas, alamat atau akun.

Panel kiri menampilkan IP, akun, jalur LAN atau Tailscale, aksi utama dan status. Pisahkan daya di bagian bawah. Panel kanan menyatukan daftar dari Ubuntu, kontrol transfer dan area drop dua arah. Pertahankan kontrol Win32 untuk navigasi keyboard dan dialog konfirmasi. Warna grafit, teks terang dan aksen merah untuk membuka desktop.

Saat penerima lambat, host tetap memproses izin dan input di antara penulisan potongan bingkai. Klien memilih bingkai lengkap terbaru sebelum decoding, mempertahankan sisa parsial serta urutan klik dan tombol. Pertahankan resolusi, JPEG 4:4:4 kualitas 93, format data dan verifikasi SSH. Ukur dengan beban sintetis; pengukuran input sampai layar pada LAN/Tailscale membutuhkan dua mesin.
