# Blood Desk 0.3.4 (pratinjau)

Versi 0.3.2 menyimpan izin berbagi layar sehingga Ubuntu cukup ditanya sekali, dan menyalin teks dua arah antara Windows dan Ubuntu. Perbarui host dan klien. Versi 0.3.3 hanya mengubah klien Windows: IP dan akun terakhir yang berhasil terhubung terisi otomatis. Versi 0.3.4 menampilkan ping di judul penampil. Host 0.3.2 tetap dipakai.

Untuk memperbarui, tutup penampil lama dan pasang `sudo apt install ./blood-desk-host_0.3.2_amd64.deb` dari folder paket di Ubuntu. Jalankan `sudo systemctl daemon-reload`, lalu buka klien 0.3.4 di Windows. Pertahankan konfigurasi lokal dan kunci yang sudah dipasangkan. Klien 0.3.4 memerlukan host 0.3.2 atau lebih baru untuk membuka layar. Host baru masih menerima klien 0.2.1 dan 0.3.0, tanpa salin teks.

Klien Windows x64 dan host Ubuntu Desktop 26.04 x64. Semua kode aplikasi ditulis dengan Blood 0.0.26. Windows menggunakan Win32 dan GDI+. Di Ubuntu, portal desktop GNOME meminta izin berbagi satu monitor, mouse, keyboard, dan papan klip. Input dikirim lewat libei. PipeWire, GStreamer dan TurboJPEG mengirim gambar JPEG 4:4:4 kualitas 93 pada resolusi sumber. OpenSSH sistem melindungi lalu lintas.

**Batas utama:** koneksi desktop memerlukan pemilik sesi GNOME Wayland yang sudah login dan membuka kunci. Permintaan pertama harus disetujui di Ubuntu. GDM, layar terkunci, BIOS, dan pembuka enkripsi disk belum bisa dikendalikan. Layanan yang aktif sejak boot menyediakan pemeriksaan status, akses folder transfer dan permintaan daya sesuai izin. Jangan andalkan versi ini sebagai satu-satunya akses ke mesin tanpa operator.

## 1. Siapkan Windows

Pastikan OpenSSH Client Windows tersedia. Buat kunci khusus di PowerShell. Simpan dengan passphrase, jangan menimpa kunci yang ada.

```powershell
New-Item -ItemType Directory -Force "$HOME\.ssh"
ssh-keygen -t ed25519 -f "$HOME\.ssh\blood_desk"
```

Untuk kunci dengan passphrase, aktifkan layanan `ssh-agent` dari PowerShell Administrator jika belum aktif:

```powershell
Set-Service ssh-agent -StartupType Manual
Start-Service ssh-agent
```

Dari akun Windows biasa yang menjalankan aplikasi:

```powershell
ssh-add "$HOME\.ssh\blood_desk"
ssh-keygen -lf "$HOME\.ssh\blood_desk.pub"
```

Salin **hanya `blood_desk.pub`** ke folder home Ubuntu lewat media tepercaya. Catat IPv4 **Windows** dari `ipconfig` untuk LAN dan `tailscale ip -4` untuk Tailscale. Gunakan reservasi DHCP bila IP LAN bisa berubah.

## 2. Pasang di Ubuntu

Letakkan paket `.deb` di folder aktif terminal. Ketergantungan `openssh-server` dapat mengaktifkan SSH umum di port 22 pada instalasi baru. Periksa kebijakan firewall sebelum memasang. Blood Desk hanya memerlukan port TCP 48222. Bila SSH umum belum terpasang dan tidak diperlukan, cegah aktivasi otomatis dengan `sudo systemctl mask ssh.socket ssh.service` sebelum memasang. Jangan lakukan ini bila layanan tersebut sedang digunakan.

```bash
sudo apt install ./blood-desk-host_0.3.2_amd64.deb
ssh-keygen -lf "$HOME/blood_desk.pub"
```

Cocokkan sidik jari dengan yang tampil di Windows. Pastikan berkas berisi tepat satu kunci publik Ed25519. Jalankan blok berikut di terminal lokal **sebagai pengguna desktop Ubuntu**, bukan dari shell root. Ganti dua alamat contoh dengan IP **Windows**. Untuk satu jalur saja, gunakan satu alamat. Alamat kedua opsional; batasi Tailscale ke satu perangkat di kebijakan tailnet juga.

```bash
PEERS='192.168.1.25 100.100.1.25'
ACCOUNT=$(id -un)
if [ "$(id -u)" = 0 ]; then
    echo 'Keluar dari shell root lalu jalankan ulang dari terminal akun desktop.'
else
ALLOW=''
NETWORKS=''
for IP in $PEERS; do
    ALLOW="$ALLOW $ACCOUNT@$IP"
    NETWORKS="$NETWORKS $IP/32"
done
sudo install -m 0644 -o root -g root "$HOME/blood_desk.pub" /etc/blood-desk/authorized_keys
sudo sed -i "s/^AllowUsers .*/AllowUsers$ALLOW/" /etc/blood-desk/sshd_config
sudo install -d /etc/systemd/system/blood-desk.service.d
printf '[Service]\nIPAddressAllow=%s\n' "$NETWORKS" | sudo tee /etc/systemd/system/blood-desk.service.d/peers.conf
sudo ssh-keygen -A
sudo install -d -m 0755 /run/sshd
sudo /usr/sbin/sshd -t -f /etc/blood-desk/sshd_config
fi
```

Jika validasi `sshd -t` berhasil tanpa pesan kesalahan, lanjutkan:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now blood-desk.service
systemctl status blood-desk.service
hostname -I
awk '{print "blood-desk",$1,$2}' /etc/ssh/ssh_host_ed25519_key.pub
```

Jika UFW aktif, izinkan port **hanya** dari IP Windows pada antarmuka yang sesuai. Contoh untuk LAN `enp3s0` dan VPN `tailscale0` (sesuaikan dan jalankan hanya yang diperlukan):

```bash
sudo ufw allow in on enp3s0 from 192.168.1.25 to any port 48222 proto tcp
sudo ufw allow in on tailscale0 from 100.100.1.25 to any port 48222 proto tcp
```

Jangan teruskan port dari router. Jika alamat berubah, perbarui daftar di `sshd_config`, `peers.conf`, dan firewall, lalu jalankan `sudo systemctl daemon-reload` dan `sudo systemctl restart blood-desk`.

## 3. Pasangkan host dan buka desktop

Salin satu baris hasil `awk` dari konsol Ubuntu lewat jalur tepercaya. Di Windows simpan baris lengkap, dimulai `blood-desk ssh-ed25519 `, sebagai teks ASCII di `%USERPROFILE%\.ssh\blood_desk_hosts` tanpa ekstensi `.txt`. Satu identitas host berlaku untuk kedua IP Ubuntu. Jika kunci berubah, periksa langsung di Ubuntu sebelum mengganti berkas.

1. Buka `BloodDesk.exe`. Isi **IP Ubuntu** (LAN privat atau Tailscale `100.64.0.0/10`) dan nama akun Ubuntu. Tekan **Periksa**. Koneksi terakhir yang berhasil disimpan di `%USERPROFILE%\AppData\Local\BloodDesk\connection.txt` dan terisi otomatis berikutnya. LAN dapat digunakan saat Tailscale mati.
2. Tekan **Buka desktop**. Pertama kali, di Ubuntu pilih monitor fisik, nyalakan **Izinkan Interaksi Jarak Jauh**, biarkan **Ingat pilihan ini** dan akses papan klip aktif, lalu tekan **Bagikan** dalam 90 detik. Koneksi berikutnya langsung terbuka. Ubuntu bertanya lagi bila monitor yang diingat tidak ada. Ukuran gambar mengikuti jendela dengan rasio asli. `Alt+F4` menutup penampil. Pintasan yang diambil Windows tidak diteruskan.
3. Di tab **Berkas**, jatuhkan berkas Explorer ke jendela utama untuk mengirim. Untuk mengunduh, letakkan berkas di `~/BloodDesk` di Ubuntu, tekan **Muat ulang**, lalu tarik item ke area **Simpan di Windows** atau tekan **Unduh pilihan**. Tujuannya `%USERPROFILE%\BloodDesk`. Berkas biasa hingga 64 MiB; nama yang sudah ada ditolak. Selama transfer, kontrol untuk permintaan lain dinonaktifkan. Penampil berjalan terpisah. Tidak ada drop langsung ke aplikasi Wayland.
4. **Mulai ulang** dan **Matikan** meminta konfirmasi, lalu memanggil `systemctl` dengan izin akun tersebut. Kebijakan Ubuntu dapat menolak permintaan dari SSH. Dalam sesi aktif, gunakan menu daya GNOME atau konfirmasi admin Ubuntu sesuai kebutuhan. Blood Desk tidak memberikan hak root otomatis.

Teks yang disalin di Windows bisa ditempel di Ubuntu, begitu juga sebaliknya, memakai `Ctrl+C` dan `Ctrl+V` biasa (di Terminal Ubuntu `Ctrl+Shift+C` dan `Ctrl+Shift+V`). Teks Windows dikirim hanya saat penampil berada di depan, termasuk teks yang disalin sebelum penampil dibuka. Batasnya 1 MiB. Gambar dan berkas tidak ikut disalin, gunakan tab **Berkas**.

Tab **Aktivitas** menyimpan lima hasil operasi terbaru selama jendela terbuka. Gunakan Tab untuk berpindah kontrol dan Enter di kolom koneksi untuk membuka desktop. Animasi tombol, penanda tab, dan status mengikuti pengaturan efek animasi Windows.

Penampil memakai kursor Windows. Ubuntu diminta menyembunyikan kursor dari video sehingga bentuk kursor dan gerakan mouse lokal di laptop tidak tercermin pada penampil. Setelah gambar pertama, host hanya mengirim persegi panjang yang mencakup piksel yang berubah. Host menunggu konfirmasi penerimaan setelah dua pembaruan dan tetap melayani input. Saat isi layar diam tidak ada gambar baru. Judul diperbarui tiap detik: FPS menghitung gambar baru dan berubah menjadi `layar diam` bila tidak ada. `ping` adalah waktu pulang pergi jaringan (ICMP) dari Windows ke Ubuntu, belum termasuk pengambilan, kompresi dan penggambaran layar. `ping -` berarti tidak ada balasan, misalnya karena firewall memblokir ICMP. Gerakan seluruh layar seperti scroll cepat tetap dapat memerlukan gambar penuh.

## Diagnostik dan pencabutan

`blood-desk-host` di terminal Ubuntu menampilkan `READY`, `GDM`, `LOCKED`, `DENIED`, atau `NO_SEAT`. `READY` menunjukkan sesi lokal sesuai, bukan jaminan portal memberi izin. Periksa `journalctl -u blood-desk.service -b` untuk autentikasi. Dari Windows, uji kanal secara terpisah dengan mengganti `akun` dan `IP`:

```powershell
ssh -4 -T -F none -p 48222 -i "$HOME\.ssh\blood_desk" -oBatchMode=yes -oIdentitiesOnly=yes -oStrictHostKeyChecking=yes -oHostKeyAlias=blood-desk '-oUserKnownHostsFile=~/.ssh/blood_desk_hosts' akun@IP status
```

Izin yang tersimpan memungkinkan siapa pun yang memegang kunci SSH dari IP yang diizinkan membuka layar tanpa persetujuan baru. Indikator GNOME tetap tampil dan bisa menghentikan sesi. Untuk mencabut izin atau memilih ulang monitor dan papan klip, jalankan di Ubuntu:

```bash
rm ~/.config/blood-desk/restore-token
```

Untuk menghentikan layanan dan mencabut akses berikutnya:

```bash
sudo systemctl disable --now blood-desk.service
sudo rm -f /etc/blood-desk/authorized_keys
```

Hapus juga aturan firewall khusus yang Anda buat. Folder transfer tetap ada. Gunakan `sudo apt remove blood-desk-host` untuk menghapus aplikasi host.

## Build dari sumber

Gunakan [Blood 0.0.26](https://github.com/anomalyco/blood/releases/tag/v0.0.26). Compiler dan pustaka Windows masih eksperimental. Klien memerlukan LLVM, Build Tools C++ dan Windows SDK. Dari Developer PowerShell x64 di root repositori:

```powershell
New-Item -ItemType Directory -Force dist
Set-Location client
blood check
blood test
blood lint
blood build -o ../dist/BloodDesk.exe
Set-Location ..
mt.exe -nologo -manifest deploy\controls.manifest '-inputresource:dist\BloodDesk.exe;#1' '-outputresource:dist\BloodDesk.exe;#1'
```

Ubuntu 26.04 x64, dari root repositori:

```bash
sudo apt install clang lld make libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good gstreamer1.0-pipewire libturbojpeg0-dev libei-dev libeis-dev
make deb
./dist/blood-desk-host --test-frame > sample.bin
./dist/blood-desk-host --test-delta > delta.bin
```

Salin kedua berkas ke Windows. `BloodDesk.exe --test-frame sample.bin` membuka bingkai penuh. `BloodDesk.exe --test-delta delta.bin` menyusun lima pembaruan. Kode keluar 0 berarti penggambaran berhasil. Uji sintetik ini tidak mengukur latensi. Uji langsung pada dua komputer masih diperlukan untuk portal, input, performa jaringan, daya dan siklus boot. Versi ini belum memakai encoder GPU atau bitrate adaptif.
