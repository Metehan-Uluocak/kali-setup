# kali-setup

A **one-shot** environment setup for pentest / recon work on Kali Linux.
Instead of installing tools one by one every time, just run `setup.sh` and let it handle the rest.

> Targets a normal user (`kali`); privileged steps use `sudo`.

## Install

```sh
git clone https://github.com/Metehan-Uluocak/kali-setup.git
cd kali-setup
chmod +x setup.sh
./setup.sh
```

When it finishes, re-login (or run `source ~/.zshrc`) so PATH and keyboard changes fully apply.

## What it installs

| Section | Contents |
|---------|----------|
| **Base & dev** | git, curl, wget, build-essential, python3 / pip / venv / pipx, golang-go, neovim/vim, jq, ripgrep, fd-find, bat, fzf, network tools (net-tools, dnsutils, traceroute), archive tools, htop, tree, libpcap-dev |
| **tmux** | tmux + ready-made `~/.tmux.conf` (mouse, 50k history, vi-mode, easy splits) |
| **Web & recon** | apt (fast, default): nmap, masscan, ffuf, feroxbuster, gobuster, sqlmap, nikto, whatweb, wfuzz, amass, dnsrecon, dnsenum, nuclei, subfinder, SecLists · `go install` (opt-in, slow): latest nuclei, httpx, subfinder, dnsx, naabu, katana, gau, waybackurls |
| **TR keyboard** | `setxkbmap tr` + persistent X11/console config + XFCE autostart |
| **omp** | [oh-my-pi (omp)](https://omp.sh) — a terminal AI coding agent with the IDE wired in (official installer) |
| **Chrome** | Google Chrome stable (official `.deb`, amd64 only) |
| **VirtualBox** | If run inside a VirtualBox VM: guest additions for host↔VM clipboard (copy-paste) |

## Toggle sections on/off

Skip any section with an env var:

```sh
INSTALL_RECON=false ./setup.sh      # skip recon tools
INSTALL_RECON_GO=true ./setup.sh    # ALSO build the latest recon tools via go (slow)
INSTALL_OMP=false ./setup.sh        # skip omp
```

Toggles defaulting to `true`: `INSTALL_DEV`, `INSTALL_RECON`, `INSTALL_TMUX`, `INSTALL_OMP`, `SET_TR_KEYBOARD`, `INSTALL_CHROME`, `VBOX_GUEST_ADDITIONS`.

Defaulting to `false`: `INSTALL_RECON_GO` — the `go install` recon tools compile from source and take a long time, so they're opt-in. The fast apt versions (incl. nuclei & subfinder) are installed either way.

## tmux quick reference

| Key | Action |
|-----|--------|
| `prefix` + `\|` | split vertically |
| `prefix` + `-` | split horizontally |
| `Alt` + arrow | move between panes (no prefix) |
| `prefix` + `r` | reload config |

`prefix` defaults to `Ctrl-b`.

## Notes

- The script is re-runnable (idempotent): apt packages are skipped if present, `go install` tools get updated, and any existing `.tmux.conf` is backed up.
- `go install` tools land in `~/go/bin`; the script adds this to PATH in `~/.zshrc`.
- `omp` is installed via its official `curl … | sh` installer. If you prefer, review the install script first: <https://omp.sh/install>.
- For Kali/Debian compatibility, packages missing from the repo are skipped rather than erroring out.
- **Google Chrome** won't run as the `root` user (by design); run it as the normal `kali` user. Only the amd64 Linux build exists — on ARM the script falls back to suggesting Chromium.
- **VirtualBox clipboard:** the script handles the *guest* side only. You must also set **Shared Clipboard → Bidirectional** on the *host* (VM → Settings → General → Advanced) and **reboot the VM** before copy-paste works. Guest additions are only installed when the script detects it's running inside a VirtualBox VM.

## License

MIT
