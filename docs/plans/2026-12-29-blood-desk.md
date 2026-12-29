# Blood Desk Implementation Plan

**Goal:** Kendalikan konsol fisik Ubuntu dari Windows dengan akses terbatas dan terverifikasi.

**Architecture:** Klien Blood Win32 berkomunikasi dengan worker Blood milik pengguna Ubuntu lewat kanal OpenSSH. Pisahkan izin desktop dari autentikasi jaringan. Layanan systemd khusus membatasi akun, sumber, kunci, dan perintah.

**Tech Stack:** Blood 0.0.26, Win32, OpenSSH, GNOME Wayland, PipeWire, GStreamer.

---

1. `host/`: uji respons sesi greeter, terkunci, serta aktif dengan `blood test`. Periksa seat lokal melalui logind. Verifikasi manual pada GDM asli sebelum menyatakan dukungan login.
2. `client/`: uji penolakan IP publik, nama host dan argumen tak sah. Buat jendela Windows dengan pilihan koneksi LAN atau Tailscale. Jalankan `blood build` dan uji jendela tanpa jaringan.
3. `deploy/`: batasi kanal SSH khusus dengan kunci, alamat, dan perintah tetap. Periksa konfigurasi di Ubuntu 26.04. Pastikan tidak ada perubahan pada SSH utama.
4. `host/`, `client/`: uji format bingkai dan input yang rusak. Pasang pengambilan gambar dan input berizin, tampilkan gambar dalam jendela Windows. Uji putus sambung dan penolakan izin.
5. Tambah transfer berkas dua arah dan tindakan daya terkonfirmasi. Uji konflik nama, jalur berbahaya, izin admin, kegagalan transfer dan reboot di mesin uji.
6. `README.md`: catat prosedur build, pemasangan, pencabutan akses, hasil terukur serta batasan. Jalankan `blood check`, `blood lint`, `blood test`, dan `blood build` per platform.
