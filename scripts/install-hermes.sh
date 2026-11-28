#!/usr/bin/env bash
#
# install-hermes.sh — One-shot installer for Hermes Agent (Nous Research)
# on multiple Ubuntu versions (20.04 / 22.04 / 24.04 / 24.10+ and Debian).
#
# What it does:
#   1. Detects the distro / version.
#   2. Installs prerequisites (curl, git, ca-certificates, build tools).
#   3. Runs the official Hermes installer (bootstrap: uv/Python, deps, launcher).
#   4. Prints next steps.
#
# Usage:
#   curl -fsSL <raw-url>/scripts/install-hermes.sh | bash
#   # or, after cloning this repo:
#   ./scripts/install-hermes.sh
#
# Optional env vars (passed through to the official installer):
#   HERMES_INSTALL_CHANNEL=stable|main   # default: stable
#   HERMES_HOME=/path/to/.hermes         # default: ~/.hermes
#   HERMES_INSTALL_DIR=/path/to/checkout # default: $HERMES_HOME/hermes-agent
#   HERMES_INSTALL_VERBOSE=1             # stream full output
#   SKIP_PREREQS=1                       # skip apt prerequisite install
#
set -euo pipefail

log()  { printf '\033[0;36m→\033[0m %s\n' "$*"; }
ok()   { printf '\033[0;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m⚠\033[0m %s\n' "$*"; }
die()  { printf '\033[0;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

# --- 1. Detect distro / version ---------------------------------------------
detect_os() {
  local id="" ver=""
  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    id="${ID:-unknown}"
    ver="${VERSION_ID:-unknown}"
  elif command -v lsb_release >/dev/null 2>&1; then
    id="$(lsb_release -si | tr '[:upper:]' '[:lower:]')"
    ver="$(lsb_release -sr)"
  else
    id="unknown"; ver="unknown"
  fi
  printf '%s %s\n' "$id" "$ver"
}

read -r OS_ID OS_VER <<<"$(detect_os)"
log "Detected OS: ${OS_ID} ${OS_VER}"

case "$OS_ID" in
  ubuntu|debian|linuxmint|pop)
    PKG="apt-get" ;;
  *)
    warn "Unlisted distro '${OS_ID}'. The official installer may still work;"
    warn "prerequisites via apt will be skipped. Set SKIP_PREREQS=1 to silence."
    PKG="" ;;
esac

# --- 2. Prerequisites --------------------------------------------------------
install_prereqs() {
  [ "${SKIP_PREREQS:-0}" = "1" ] && { warn "SKIP_PREREQS=1 — skipping apt step"; return 0; }
  [ -z "$PKG" ] && { warn "No apt-based package manager detected — skipping prereqs"; return 0; }
  [ "$(id -u)" -eq 0 ] || SUDO="sudo"
  log "Installing prerequisites (curl, git, ca-certificates, build-essential)…"
  $SUDO "$PKG" update -y
  $SUDO "$PKG" install -y \
    curl git ca-certificates build-essential pkg-config
  ok "Prerequisites installed"
}

# --- 3. Official Hermes installer -------------------------------------------
run_official_installer() {
  log "Running the official Hermes installer…"
  # The official bootstrap clones the repo, fetches uv + a managed Python,
  # installs dependencies and publishes the `hermes` launcher. Heavy tool
  # binaries (browser, node, …) are a later `hermes pm install` step.
  curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
}

# --- 4. Setup PATH -----------------------------------------------------------
setup_path() {
  if ! grep -q '\.local/bin' "$HOME/.bashrc" 2>/dev/null; then
    printf '\n# Activation path for Hermes\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$HOME/.bashrc"
    ok "PATH added to ~/.bashrc"
  else
    log "PATH already configured in ~/.bashrc"
  fi
}

# --- main --------------------------------------------------------------------
main() {
  install_prereqs
  run_official_installer
  echo
  ok "Hermes Agent installed."
  cat <<'EOF'

Next steps:
  hermes            # start interactive chat (first run opens setup)
  hermes setup      # choose model + provider
  hermes doctor     # health check
  hermes chat -q "hello"

Docs: https://hermes-agent.nousresearch.com/docs/
EOF
}

main "$@"

# aktivation path for hermes
export PATH="$HOME/.local/bin:$PATH"
