# Blood Desk • Windows → Ubuntu 26.04.1 Desktop

Pengguna mengendalikan monitor fisik Ubuntu dari Windows. Pekerjaan di sesi lokal harus tetap terbuka. Sesi virtual, login otomatis, dan penggantian sesi lokal tidak memenuhi kebutuhan ini.

Semua kode aplikasi ditulis di Blood. Klien Windows dan host Ubuntu memakai antarmuka sistem serta pustaka native untuk media, input dan keamanan. Jangan gunakan TLS eksperimental Blood untuk akses komputer. Batasi akses ke LAN yang dikonfigurasi **atau** satu perangkat Tailscale terpasang. LAN harus tetap bekerja tanpa Tailscale. Verifikasi identitas kedua pihak pada kedua jalur.

Layanan systemd tersedia sejak boot setelah jaringan dan disk siap. Uji layar login fisik GDM terpisah dari sesi GNOME aktif dan layar terkunci. Tampilkan batas izin bila akses ditolak. Hindari pencatatan input dan isi layar. Operasi admin termasuk restart dan shutdown harus mengikuti otorisasi Ubuntu. Minta konfirmasi sebelum tindakan yang menghentikan sesi.

Utamakan resolusi asli, akselerasi perangkat keras bila tersedia, antrean pendek dan pengukuran latensi input ke layar. Transfer dua arah lewat panel drag-and-drop harus independen dari video. Cegah penimpaan diam-diam dan laporkan transfer yang terputus.

Uji di dua perangkat: mulai dingin, login, kunci, buka kunci, reboot, gagal autentikasi, LAN tanpa Tailscale, Tailscale tanpa LAN bersama, perangkat kedua ditolak, dan transfer sambil bergerak. Pengujian kontainer tidak membuktikan kompatibilitas layar fisik.
