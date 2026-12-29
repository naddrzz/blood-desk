# Working on Blood Desk

Blood Desk is a remote desktop from Windows (`client/`) to an Ubuntu GNOME session (`host/`), written in Blood 0.0.26. Setup and measurements are in `README.md`.

## Rules

- Write application code in Blood. Call system APIs through `extern service`. Scripts in `deploy/` and the `Makefile` are for packaging only.
- Add nothing the task doesn't need. Check the standard library and the libraries already linked before adding a dependency.
- Keep interface text in Indonesian. Keep code, comments, commits and docs in English.
- Don't commit `dist/`, `tutor/`, keys, real IP addresses or account names. The GitHub repository is public.
- Never open the desktop, move the pointer or send power commands on someone's real laptop without asking first.

## Commands

Blood runs per package, so change into `client/` or `host/` first.

| Task | Command |
| --- | --- |
| Type check | `blood check` |
| All tests | `blood test` |
| One test | `blood test -k "part of its name"` |
| Lint | `blood lint` |
| Build the client | `blood build -o ../dist/unpackaged.exe`, then `deploy\package.ps1` |
| Build the host package | `make deb` in the repository root, on Ubuntu 26.04 |

Finish with check, test and lint in every package you touched. Lint must report `0 lint findings`. The client builds only on Windows, from an x64 Developer PowerShell, and the host builds only on Linux. From Windows, an `ubuntu:26.04` container with the packages listed in `README.md` is enough for the host.

If every name in `std` is reported as `unbound_name`, the compiler can't find its `std-store` folder. Reinstall Blood from the full archive. The code isn't the problem.

## Where things are

Client:

| File | Holds |
| --- | --- |
| `main.blood` | Main window, actions, arguments |
| `viewer.blood` | Viewer loop, input packets, title bar |
| `surface.blood` | Applying patches to the back buffer |
| `clipboard.blood`, `ping.blood` | Windows clipboard, ICMP ping |
| `transport.blood` | SSH command, file transfer, remembered connection |
| `policy.blood` | Pure validation: addresses, names, record sizes |
| `theme.blood`, `win.blood` | Drawing and motion, Win32 bindings |

Host:

| File | Holds |
| --- | --- |
| `main.blood` | Command dispatch and session status |
| `portal.blood` | D-Bus calls to the desktop portal, screen permission |
| `media.blood` | Capture pipeline and the main loop |
| `delta.blood` | Finding and compressing the changed rectangle |
| `remote.blood` | Pointer and keyboard through libei |
| `clip.blood`, `files.blood` | Clipboard, file transfer, stored token |
| `policy.blood` | Pure validation of sessions and events |

## Wire protocol

The host accepts `status`, `list`, `get NAME`, `put SIZE NAME`, `reboot`, `poweroff`, `desktop`, `desktop-v2` and `desktop-v3`. All integers are little-endian `u32`.

Client to host packets are 12 bytes, `kind, a, b`:

| Kind | Meaning |
| --- | --- |
| 1 | Pointer position, each axis from 0 to 65535 |
| 2 | Button `a` (272 to 274), `b` is 1 when pressed |
| 3 | evdev key `a`, `b` is 1 when pressed |
| 4 | Scroll, `a` is 0 or 1 |
| 5 | Acknowledge `a` updates (v2 and later) |
| 6 | Clipboard text, `a` bytes of UTF-8 follow (v3) |

Host to client records in v2 and v3 have a 28-byte header, `length, width, height, x, y, patch width, patch height`, followed by one JPEG. In v3, a header whose last six fields are zero carries clipboard text instead. It isn't acknowledged. Version 1 sends whole frames with a 12-byte header, `length, width, height`.

Installed clients and hosts are updated separately. To change the format, add a new `desktop-vN` and keep the old ones working. Both sides must check every length before using it.

## Blood traps in this repository

Run `blood guide traps`, `blood guide ffi` and `blood guide style` for the full lists. These have already cost us time:

- `let` is mutable. Parameters borrow unless marked `mut` or `move`, and the call site repeats the word.
- `region` and `test` are keywords.
- A `for` element is a borrow, so return `item.clone()`.
- Number literals need a type when nothing else fixes it, such as `let n: u32 = if a { 1 } else { 2 }` or `[0.0f64, 1.0]`.
- Integer conversions wrap silently. Check the range before `.to_u32()` or `.to_i32()`.
- Every C symbol must match `ffi.symbols` in `package.blood`, and its library must be listed under `libs`.
- Windows `ld_flags` reject resource files. `deploy/package.ps1` adds the icon and the manifest after the build.
- For C varargs, write `...` before the first variadic parameter. See `bind` in `remote.blood`.
- Keep memory that C writes to later, after the call returns, outside Blood buffers. `ping.blood` uses `GlobalAlloc` for this.
- Handle a `try` result. Lint rejects `let _ = try ...`.
- Edit files as UTF-8 without a BOM.

## Things that look wrong but are deliberate

- **No libportal.** It sends `persist_mode` to `SelectSources`, and the portal rejects that for remote desktop sessions. Without `persist_mode`, Ubuntu asks for permission every time.
- **Pointer input uses libei, not the portal's `NotifyPointerMotionAbsolute`.** With that call, the click position is divided by the monitor scale twice.
- **A restored session can succeed with no stream.** GNOME does this when the remembered monitor is gone. The host then drops the token and asks once more.
- **The first clipboard signal is ignored.** It describes what was copied before the session began.
- **Frames go out in 4096-byte writes.** Larger writes can block, and input would stall behind them.
- **The host pauses after two unacknowledged updates.** More would only queue old frames.

## Tests

Test names state the behaviour, such as "a click on a 125 percent monitor lands on the pixel the viewer pointed at". Put parsing and validation in `policy.blood` so they can be tested without a window or a network. Use `std.sys.MemFs` for file tests.

When you fix a bug, write the failing test first. Then put the bug back and confirm that the test catches it.

The portal conversation and the Windows clipboard have no automated test here. After changing either one, try it between two real machines, or run the host against a real `xdg-desktop-portal` with a stand-in backend. In your summary, say which of these you did.

## Releases

Client and host versions move separately. For the host, change `Version` and `Depends` in `deploy/control`. Update the versions in `README.md`, and update its performance table only with numbers you measured. Installing the host needs `sudo` on the laptop, so give the user the exact command.
