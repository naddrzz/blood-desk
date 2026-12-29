<img src="assets/icon.png" width="96" alt="Blood Desk icon">

# Blood Desk

Blood Desk lets a Windows PC see and control the real screen of an Ubuntu laptop. Both programs are written in [Blood](https://github.com/anomalyco/blood). The Windows client is one 814 KiB exe, and everything travels over the system's own OpenSSH.

It works on a LAN, over Tailscale, or both. There is no account and no relay server.

![The viewer showing an Ubuntu desktop, with resolution, frame rate and ping in the title bar](assets/viewer.webp)

This is a preview. The client is 0.3.5 and the host package is 0.3.2. The app's interface is in Indonesian, so the steps below give each label with its English meaning.

## What it does

- Controls the mouse and keyboard of the physical GNOME session. Clicks land correctly on scaled monitors.
- Asks for screen permission on Ubuntu once, then remembers it.
- Copies text both ways with the usual shortcuts, up to 1 MiB. Images and files don't go through the clipboard.
- Sends files by drag and drop, up to 64 MiB each. An existing file is never overwritten.
- Restarts or shuts down Ubuntu, if that account is allowed to.
- Shows the frame rate and the network ping in the title bar.

![The main window with connection fields on the left and file transfer on the right](assets/panel.png)

## What it can't do yet

Someone has to log in and unlock the laptop in person. The login screen, the lock screen, the BIOS and the disk encryption prompt are all out of reach, so a reboot leaves you locked out until somebody is there. Don't make this your only way into a machine you can't walk to.

There is no sound, no GPU encoding, and only one monitor per session.

## Performance

I measured these on 29 December 2026 between a Windows PC (Core i5-12450HX) and an Ubuntu 26.04 laptop, both on the same Wi-Fi, with a 1920 x 1080 screen.

| Measurement | Result |
| --- | --- |
| Opening the desktop, until the first frame arrives | 485 ms median, 402 to 566 ms over 5 runs |
| Pointer move until the changed pixels arrive | 46 ms median, 50 ms at the 90th percentile, 40 moves |
| The same, with Wi-Fi power saving on the laptop | 123 ms median, 141 ms at the 90th percentile, 40 moves |
| First full frame | 762 KiB |
| Update for a small hover effect | 1.4 KiB median |
| Still screen | No updates sent during 8 seconds |
| Viewer on a still screen | 16 MiB of memory, 0.8% of one CPU core |
| Pointer accuracy at 125% scaling | Within 2 pixels at 7 test points |

The pointer test moves the mouse over the GNOME top bar and waits for its hover effect to come back. It includes the network, GNOME, capture and compression. It leaves out decoding and drawing on Windows.

I haven't benchmarked full-screen motion. Fast scrolling can still resend the whole picture, and I've seen 15 to 20 fps in ordinary use.

### If it feels slow, check the ping

Wi-Fi power saving was the biggest delay in my setup, larger than capture, compression and transfer put together. The laptop answered pings in about 2 ms while traffic was flowing and about 100 ms when it wasn't, and it dropped some of them. If your ping jumps around like that, turn power saving off on Ubuntu. Wi-Fi drops for a few seconds, and the battery drains a little faster afterwards.

```bash
printf '[connection]\nwifi.powersave = 2\n' | sudo tee /etc/NetworkManager/conf.d/wifi-powersave-off.conf
sudo systemctl restart NetworkManager
```

`ping -` in the title means no reply came back, either because a packet was lost or because a firewall blocks ICMP.

## Setup

You need Windows x64 with the OpenSSH client, and Ubuntu Desktop 26.04 x64 running GNOME on Wayland.

Download `BloodDesk.exe` for Windows and `blood-desk-host_0.3.2_amd64.deb` for Ubuntu from the [releases page](https://github.com/naddrzz/blood-desk/releases), or [build them yourself](#building). The exe isn't signed, so Windows may warn you the first time you open it. `SHA256SUMS.txt` on the same page lets you check both downloads.

### 1. Create a key on Windows

```powershell
New-Item -ItemType Directory -Force "$HOME\.ssh"
ssh-keygen -t ed25519 -f "$HOME\.ssh\blood_desk"
```

Give the key a passphrase. The app never prompts for it, so the key has to be loaded in `ssh-agent`. Start the agent once from an administrator PowerShell:

```powershell
Set-Service ssh-agent -StartupType Manual
Start-Service ssh-agent
```

Then load the key from your normal account and note its fingerprint:

```powershell
ssh-add "$HOME\.ssh\blood_desk"
ssh-keygen -lf "$HOME\.ssh\blood_desk.pub"
```

Copy `blood_desk.pub`, and only that file, to your home folder on Ubuntu. Write down the IPv4 address of the **Windows** PC, from `ipconfig` for LAN and `tailscale ip -4` for Tailscale.

### 2. Install on Ubuntu

Blood Desk needs only TCP port 48222. Its package depends on `openssh-server`, which can also start regular SSH on port 22. If you don't use that, run `sudo systemctl mask ssh.socket ssh.service` before you install.

```bash
sudo apt install ./blood-desk-host_0.3.2_amd64.deb
ssh-keygen -lf "$HOME/blood_desk.pub"
```

Check that the fingerprint matches the one Windows printed. Then run this as your desktop user, not as root. Replace the two addresses in `PEERS` with those of your Windows PC. One address is enough if you only use one network.

```bash
PEERS='192.168.1.20 100.100.1.20'
ACCOUNT=$(id -un)
if [ "$(id -u)" = 0 ]; then
    echo 'Leave the root shell and run this from your desktop account.'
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

If the last command prints nothing, the configuration is valid. Start the service:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now blood-desk.service
hostname -I
awk '{print "blood-desk",$1,$2}' /etc/ssh/ssh_host_ed25519_key.pub
```

If UFW is on, allow the port from your Windows PC only. Use your own interface name and address:

```bash
sudo ufw allow in on enp3s0 from 192.168.1.20 to any port 48222 proto tcp
```

Don't forward this port on your router.

### 3. Pair and connect

The `awk` command printed one line that starts with `blood-desk ssh-ed25519`. Save that whole line on Windows as `%USERPROFILE%\.ssh\blood_desk_hosts`, as plain ASCII with no `.txt` extension. This is how the client knows it reached your laptop and not another machine.

1. Open `BloodDesk.exe`. Enter the laptop's address in **Alamat IPv4 Ubuntu** (Ubuntu IPv4 address) and your user name in **Akun Ubuntu** (Ubuntu account).
2. Press **Periksa** (check). The client remembers the last connection that worked.
3. Press **Buka desktop** (open desktop). Ubuntu shows a dialog the first time. Pick the monitor, turn on **Allow Remote Interaction**, leave **Remember This Selection** and clipboard access on, then press **Share** within 90 seconds.

Later connections skip the dialog. Ubuntu asks again if the remembered monitor is gone.

## Everyday use

`Alt+F4` closes the viewer. Shortcuts that Windows keeps for itself, such as `Alt+Tab`, don't reach Ubuntu.

In Ubuntu's terminal, copy and paste are `Ctrl+Shift+C` and `Ctrl+Shift+V`. Your Windows clipboard text is sent to Ubuntu as soon as the viewer comes to the front. That includes a password you copied a minute ago.

To send files, drop them on **Kirim ke Ubuntu** (send to Ubuntu). They end up in `~/BloodDesk` on the laptop. To fetch files, put them in that folder, press **Muat ulang** (reload), and drag one onto **Simpan di Windows** (save on Windows). It lands in `%USERPROFILE%\BloodDesk`.

**Mulai ulang** restarts Ubuntu and **Matikan** shuts it down. Both ask first.

## Security

SSH encrypts the connection. The service accepts one key, from the addresses you listed, and runs one fixed program. It gives no shell, and password login is off.

Remembering the screen permission has a cost: anyone holding your SSH key at an allowed address can open the screen without approval on the laptop. GNOME still shows its sharing indicator, and pressing it ends the session. To make Ubuntu ask again:

```bash
rm ~/.config/blood-desk/restore-token
```

To cut off access completely:

```bash
sudo systemctl disable --now blood-desk.service
sudo rm -f /etc/blood-desk/authorized_keys
```

Remove any firewall rule you added too. `sudo apt remove blood-desk-host` uninstalls the host and leaves your transfer folder alone.

## Troubleshooting

Run `blood-desk-host` in a terminal on Ubuntu. It prints one word.

| Output | Meaning |
| --- | --- |
| `READY` | Your session can be shared |
| `GDM` | The laptop is at the login screen |
| `LOCKED` | The screen is locked |
| `DENIED` | The active session isn't yours, or isn't a local Wayland session |
| `NO_SEAT` | No session was found on the physical screen |

If that looks right but Windows can't connect, test the channel by itself:

```powershell
ssh -4 -T -F none -p 48222 -i "$HOME\.ssh\blood_desk" -oBatchMode=yes -oIdentitiesOnly=yes -oStrictHostKeyChecking=yes -oHostKeyAlias=blood-desk '-oUserKnownHostsFile=~/.ssh/blood_desk_hosts' ACCOUNT@ADDRESS status
```

`journalctl -u blood-desk.service -b` on Ubuntu shows failed logins. The usual cause is a changed IP address. If the Windows address changed, update it in `/etc/blood-desk/sshd_config`, in `peers.conf` and in the firewall, then run `sudo systemctl daemon-reload` and `sudo systemctl restart blood-desk`.

## How it works

The client starts `ssh.exe`, and the host's `sshd` runs `blood-desk-host` with one of a few fixed commands. For the desktop, the host asks GNOME's portal for a screen stream over D-Bus and receives it through PipeWire and GStreamer. It compares each frame with the previous one, compresses the rectangle that changed as a quality 93 JPEG with full colour resolution, and writes it to the SSH pipe. Mouse and keyboard events travel the other way and enter GNOME through libei.

Windows draws its own cursor, so the pointer moves without waiting for the network. The host stops after two unconfirmed updates. That keeps old frames from piling up on a slow link.

## Building

Use Blood 0.0.26. For the client you need LLVM, the Visual C++ build tools and the Windows SDK. From an x64 Developer PowerShell in the repository root:

```powershell
New-Item -ItemType Directory -Force dist
Set-Location client
blood check
blood test
blood lint
blood build -o ../dist/unpackaged.exe
Set-Location ..
powershell -ExecutionPolicy Bypass -File deploy\package.ps1 -Built dist\unpackaged.exe -Output dist\BloodDesk.exe
```

The last step adds the icon and the manifest.

For the host, on Ubuntu 26.04:

```bash
sudo apt install clang lld make libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev gstreamer1.0-plugins-good gstreamer1.0-pipewire libturbojpeg0-dev libei-dev libeis-dev
make deb
```

`make deb` runs the checks and tests, then writes the package to `dist/`.

Read [AGENTS.md](AGENTS.md) before changing the code. It covers the wire protocol and the Blood traps we ran into.
