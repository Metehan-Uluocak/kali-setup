# kali-setup
# kali-setup

A **one-shot** environment setup for pentest / recon work on Kali Linux.
Instead of installing tools one by one every time, just run `setup.sh` and let it handle the rest.

> Targets a normal user (`kali`); privileged steps use `sudo`.

## Install

```sh
git clone https://github.com/<username>/kali-setup.git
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
| **Web & recon** | apt: nmap, masscan, ffuf, feroxbuster, gobuster, sqlmap, nikto, whatweb, wfuzz, amass, dnsrecon, dnsenum, SecLists · go: nuclei, httpx, subfinder, dnsx, naabu, katana, gau, waybackurls |
| **TR keyboard** | `setxkbmap tr` + persistent X11/console config + XFCE autostart |
| **omp** | [oh-my-pi (omp)](https://omp.sh) — a terminal AI coding agent with the IDE wired in (official installer) |

## Toggle sections on/off

Skip any section with an env var:

```sh
INSTALL_RECON=false ./setup.sh      # skip recon tools
INSTALL_OMP=false ./setup.sh        # skip omp
```

Available toggles: `INSTALL_DEV`, `INSTALL_RECON`, `INSTALL_TMUX`, `INSTALL_OMP`, `SET_TR_KEYBOARD` (all default to `true`).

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

## License

MIT
