#!/usr/bin/env bash
#
# kali-setup — one-shot Kali Linux provisioning for pentest/recon work
#
# Usage:
#   chmod +x setup.sh
#   ./setup.sh
#
# Disable any section via env vars, e.g.:
#   INSTALL_RECON=false ./setup.sh
#
# Run as a normal user (kali); privileged steps use sudo.

set -euo pipefail

# ------------------------------------------------------------------
# Toggles — set any section to false to skip it
# ------------------------------------------------------------------
INSTALL_DEV="${INSTALL_DEV:-true}"           # base & development packages
INSTALL_RECON="${INSTALL_RECON:-true}"       # web & recon tools (apt — fast)
INSTALL_RECON_GO="${INSTALL_RECON_GO:-false}" # extra recon tools via 'go install' (slow compile; off by default)
INSTALL_TMUX="${INSTALL_TMUX:-true}"         # tmux + config
INSTALL_OMP="${INSTALL_OMP:-true}"           # omp (oh-my-pi) AI coding agent
SET_TR_KEYBOARD="${SET_TR_KEYBOARD:-true}"   # Turkish keyboard layout
INSTALL_CHROME="${INSTALL_CHROME:-true}"     # Google Chrome
VBOX_GUEST_ADDITIONS="${VBOX_GUEST_ADDITIONS:-true}"  # VirtualBox guest additions (host<->VM clipboard) if in a VBox VM

# ------------------------------------------------------------------
# Logging helpers
# ------------------------------------------------------------------
c_blue=$'\e[1;34m'; c_green=$'\e[1;32m'; c_yellow=$'\e[1;33m'; c_red=$'\e[1;31m'; c_reset=$'\e[0m'
log()  { printf '%s[*]%s %s\n' "$c_blue"   "$c_reset" "$*"; }
ok()   { printf '%s[+]%s %s\n' "$c_green"  "$c_reset" "$*"; }
warn() { printf '%s[!]%s %s\n' "$c_yellow" "$c_reset" "$*"; }
err()  { printf '%s[x]%s %s\n' "$c_red"    "$c_reset" "$*" >&2; }
have() { command -v "$1" >/dev/null 2>&1; }

# ------------------------------------------------------------------
# Progress tracking — count enabled phases, print % at each step
# ------------------------------------------------------------------
TOTAL_STEPS=0
for v in "$INSTALL_DEV" "$INSTALL_TMUX" "$INSTALL_RECON" "$SET_TR_KEYBOARD" \
         "$INSTALL_OMP" "$INSTALL_CHROME" "$VBOX_GUEST_ADDITIONS"; do
  if [ "$v" = true ]; then TOTAL_STEPS=$((TOTAL_STEPS + 1)); fi
done
[ "$TOTAL_STEPS" -gt 0 ] || TOTAL_STEPS=1
CUR_STEP=0

# step "Phase label"  -> prints a header like:  ===== [ 42%] Web & recon  (3/7) =====
step() {
  CUR_STEP=$((CUR_STEP + 1))
  local pct=$(( CUR_STEP * 100 / TOTAL_STEPS ))
  printf '\n%s===== [%3d%%] %s  (%d/%d) =====%s\n' \
    "$c_blue" "$pct" "$1" "$CUR_STEP" "$TOTAL_STEPS" "$c_reset"
}

# ------------------------------------------------------------------
# Pre-flight checks
# ------------------------------------------------------------------
if [ "$(id -u)" -eq 0 ]; then
  warn "Running as root. This script targets a normal user (kali);"
  warn "configs will land under /root. Continuing in 5s... (Ctrl-C to abort)"
  sleep 5
fi

if ! have sudo; then
  err "sudo not found. Install it first ('apt install sudo') or run as root."
  exit 1
fi

log "Acquiring sudo (you may be prompted for your password)..."
sudo -v

# Keep the sudo session alive for the duration of the script
( while true; do sudo -n true; sleep 50; kill -0 "$$" 2>/dev/null || exit; done ) 2>/dev/null &
SUDO_KEEPALIVE_PID=$!
trap 'kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true' EXIT

USER_HOME="$HOME"
ZSHRC="$USER_HOME/.zshrc"
[ -f "$ZSHRC" ] || ZSHRC="$USER_HOME/.bashrc"

# ------------------------------------------------------------------
# apt helpers
# ------------------------------------------------------------------
apt_update_done=false
apt_update() {
  $apt_update_done && return 0
  log "Updating apt..."
  sudo apt-get update -y
  apt_update_done=true
}

# Install only packages that EXIST in the repo, skip the rest (Kali/Debian compat)
apt_install() {
  apt_update                 # refresh the package index FIRST, so availability checks are accurate
  local pkgs=("$@") avail=() p
  for p in "${pkgs[@]}"; do
    if apt-cache show "$p" >/dev/null 2>&1; then
      avail+=("$p")
    else
      warn "not in repo, skipping: $p"
    fi
  done
  if [ "${#avail[@]}" -gt 0 ]; then
    sudo apt-get install -y "${avail[@]}"
  fi
}

# Append a line to an rc file only once
ensure_line() {
  local line="$1" file="$2"
  grep -qsF "$line" "$file" 2>/dev/null || printf '\n%s\n' "$line" >> "$file"
}

# ------------------------------------------------------------------
# 1) Base & development packages
# ------------------------------------------------------------------
if [ "$INSTALL_DEV" = true ]; then
  step "Base & dev packages"
  log "Installing base & dev packages..."
  apt_install \
    git curl wget ca-certificates gnupg \
    build-essential python3 python3-pip python3-venv pipx \
    golang-go \
    neovim vim tmux \
    jq ripgrep fd-find bat fzf \
    net-tools dnsutils iputils-ping traceroute \
    unzip zip p7zip-full tar \
    htop tree less openssh-client \
    libpcap-dev
  pipx ensurepath >/dev/null 2>&1 || true
  ok "Base & dev packages done."
fi

# PATH for go / pipx / local bins (zsh or bash)
ensure_line 'export PATH="$HOME/.local/bin:$HOME/go/bin:$PATH"' "$ZSHRC"
export PATH="$HOME/.local/bin:$HOME/go/bin:$PATH"

# ------------------------------------------------------------------
# 2) tmux + config
# ------------------------------------------------------------------
if [ "$INSTALL_TMUX" = true ]; then
  step "tmux + config"
  have tmux || apt_install tmux
  tmux_conf="$USER_HOME/.tmux.conf"
  if [ -f "$tmux_conf" ]; then
    cp "$tmux_conf" "${tmux_conf}.bak.$(date +%s)"
    warn "Existing .tmux.conf backed up."
  fi
  cat > "$tmux_conf" <<'TMUX'
# ~/.tmux.conf — kali-setup
set -g mouse on
set -g history-limit 50000
setw -g mode-keys vi
set -g base-index 1
setw -g pane-base-index 1
set -g renumber-windows on
set -g default-terminal "tmux-256color"
set -ga terminal-overrides ",*256col*:Tc"

# Split with | and - (opens in current pane's directory)
bind | split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
unbind '"'
unbind %

# Switch panes with Alt + arrow keys (no prefix)
bind -n M-Left  select-pane -L
bind -n M-Right select-pane -R
bind -n M-Up    select-pane -U
bind -n M-Down  select-pane -D

# prefix + r reloads the config
bind r source-file ~/.tmux.conf \; display "tmux.conf reloaded"

# Status bar
set -g status-interval 5
set -g status-style "bg=colour236,fg=colour250"
set -g status-left "#[bold] #S "
set -g status-right "%H:%M %d-%b"
TMUX
  ok "tmux config written (~/.tmux.conf)."
fi

# ------------------------------------------------------------------
# 3) Web & recon tools
# ------------------------------------------------------------------
if [ "$INSTALL_RECON" = true ]; then
  step "Web & recon tools"
  log "Installing web & recon tools (apt)..."
  apt_install \
    nmap masscan \
    ffuf feroxbuster gobuster \
    sqlmap nikto whatweb wfuzz \
    amass dnsrecon dnsenum \
    nuclei subfinder \
    seclists wordlists

  # Extra / latest ProjectDiscovery + tomnomnom tools via 'go install'.
  # Off by default: compiling these is slow. Enable with INSTALL_RECON_GO=true.
  if [ "$INSTALL_RECON_GO" = true ]; then
    if have go; then
      log "Installing extra recon tools (go install) — may take a while..."
      go_tools=(
        "github.com/projectdiscovery/nuclei/v3/cmd/nuclei@latest"
        "github.com/projectdiscovery/httpx/cmd/httpx@latest"
        "github.com/projectdiscovery/subfinder/v2/cmd/subfinder@latest"
        "github.com/projectdiscovery/dnsx/cmd/dnsx@latest"
        "github.com/projectdiscovery/naabu/v2/cmd/naabu@latest"
        "github.com/projectdiscovery/katana/cmd/katana@latest"
        "github.com/lc/gau/v2/cmd/gau@latest"
        "github.com/tomnomnom/waybackurls@latest"
      )
      for t in "${go_tools[@]}"; do
        name="${t##*/}"; name="${name%@latest}"
        log "go install: $name"
        if GOFLAGS="-buildvcs=false" go install "$t" 2>/dev/null; then
          ok "$name installed"
        else
          warn "$name failed (skipped)"
        fi
      done
    else
      warn "go not found; go-based recon tools skipped (INSTALL_DEV=true brings go)."
    fi
  else
    log "Skipping go-based recon tools (slow compile). Enable with: INSTALL_RECON_GO=true"
  fi

  # Update nuclei templates whether nuclei came from apt or go
  if have nuclei; then
    log "Updating nuclei templates..."
    nuclei -update-templates >/dev/null 2>&1 || warn "nuclei template update skipped"
  fi
  ok "Web & recon tools done."
fi

# ------------------------------------------------------------------
# 4) Turkish keyboard layout
# ------------------------------------------------------------------
if [ "$SET_TR_KEYBOARD" = true ]; then
  step "Turkish keyboard"
  log "Setting Turkish keyboard layout..."
  # live (if an X session is active)
  setxkbmap tr 2>/dev/null || true
  # persistent X11
  sudo localectl set-x11-keymap tr 2>/dev/null || true
  # /etc/default/keyboard
  if [ -f /etc/default/keyboard ]; then
    if grep -q '^XKBLAYOUT=' /etc/default/keyboard; then
      sudo sed -i 's/^XKBLAYOUT=.*/XKBLAYOUT="tr"/' /etc/default/keyboard
    else
      echo 'XKBLAYOUT="tr"' | sudo tee -a /etc/default/keyboard >/dev/null
    fi
  fi
  # Also apply on XFCE session start (belt and suspenders)
  mkdir -p "$USER_HOME/.config/autostart"
  cat > "$USER_HOME/.config/autostart/setxkbmap-tr.desktop" <<'DESK'
[Desktop Entry]
Type=Application
Name=TR Keyboard
Exec=setxkbmap tr
X-GNOME-Autostart-enabled=true
NoDisplay=true
DESK
  ok "Turkish keyboard set (fully active after you re-login)."
fi

# ------------------------------------------------------------------
# 5) omp (oh-my-pi) — terminal AI coding agent
# ------------------------------------------------------------------
if [ "$INSTALL_OMP" = true ]; then
  step "omp (oh-my-pi)"
  if have omp; then
    ok "omp already installed: $(command -v omp)"
  else
    log "Installing omp (oh-my-pi) — official installer: https://omp.sh/install"
    curl -fsSL https://omp.sh/install | sh || warn "omp installation failed."
  fi
fi

# ------------------------------------------------------------------
# 6) Google Chrome
# ------------------------------------------------------------------
if [ "$INSTALL_CHROME" = true ]; then
  step "Google Chrome"
  if have google-chrome || have google-chrome-stable; then
    ok "Google Chrome already installed."
  elif [ "$(dpkg --print-architecture 2>/dev/null)" != "amd64" ]; then
    warn "Google Chrome for Linux ships amd64 only; this system is not amd64 — skipping."
    warn "On ARM, use Chromium instead:  sudo apt-get install -y chromium"
  else
    log "Installing Google Chrome..."
    chrome_tmp="$(mktemp -d)"
    chrome_deb="$chrome_tmp/google-chrome-stable_amd64.deb"
    if curl -fsSL -o "$chrome_deb" \
         "https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb"; then
      apt_update
      sudo apt-get install -y "$chrome_deb" || warn "Chrome install failed (dependency issue?)."
    else
      warn "Could not download the Chrome package (network?)."
    fi
    rm -rf "$chrome_tmp"
  fi
fi

# ------------------------------------------------------------------
# 7) VirtualBox guest additions (host <-> VM clipboard / copy-paste)
# ------------------------------------------------------------------
if [ "$VBOX_GUEST_ADDITIONS" = true ]; then
  step "VirtualBox guest additions"
  virt="$(systemd-detect-virt 2>/dev/null || true)"
  if { [ -z "$virt" ] || [ "$virt" = "none" ]; } \
     && grep -qi virtualbox /sys/class/dmi/id/product_name 2>/dev/null; then
    virt="oracle"
  fi
  if [ "$virt" = "oracle" ]; then
    log "VirtualBox detected — installing guest additions (clipboard sharing)..."
    apt_install virtualbox-guest-x11 virtualbox-guest-utils
    sudo usermod -aG vboxsf "$(id -un)" 2>/dev/null || true   # shared-folders access (bonus)
    warn "Guest side done. Now on the HOST side:"
    warn "  VM > Settings > General > Advanced > Shared Clipboard: Bidirectional"
    warn "  (and Drag'n'Drop if you want it), then REBOOT the VM."
  else
    log "Not a VirtualBox VM (detected: ${virt:-none}) — skipping guest additions."
  fi
fi

# ------------------------------------------------------------------
# Summary
# ------------------------------------------------------------------
echo
ok "Setup complete."
cat <<EOF

Next steps:
  • Re-login (or run: source "$ZSHRC") so PATH and keyboard changes fully apply
  • Start tmux:        tmux
  • Try recon:         nuclei -version ; httpx -version ; subfinder -version
  • Start omp:         omp
  • Launch Chrome:     google-chrome
  • VirtualBox: if guest additions were installed, set Shared Clipboard to
    Bidirectional on the host, then REBOOT the VM for copy-paste to work.

Skip a section, e.g.:  INSTALL_RECON=false ./setup.sh
EOF
