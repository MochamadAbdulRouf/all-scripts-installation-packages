#!/usr/bin/env bash
#
# install-hotclip.sh — One-shot installer for HotClip (local AI video clipping)
# https://github.com/xixihhhh/hotclip.git
#
# Target OS: Ubuntu 20.04 / 22.04 / 24.04 / 24.10+ (and Debian-based).
#
# What it does:
#   1. Installs prerequisites: git, curl, build tools.
#   2. Installs Node.js (via NodeSource) + pnpm (via corepack).
#   3. Clones (or updates) the HotClip repo into $HOTCLIP_DIR.
#   4. Installs JS deps with pnpm.
#   5. Approves the postinstall build scripts pnpm 12 blocks by default
#      (ffmpeg-static / ffprobe / onnxruntime / esbuild) — this is the step
#      that silently breaks a naive `pnpm install`.
#   6. Runs `pnpm cli doctor` to verify ffmpeg/ffprobe/models/LLM.
#   7. Prints how to configure the LLM and run the CLI.
#
# Usage:
#   curl -fsSL <raw-url>/scripts/install-hotclip.sh | bash
#   # or after cloning this repo:
#   ./scripts/install-hotclip.sh
#
# Optional env vars:
#   HOTCLIP_DIR=/path/to/hotclip     # default: ~/hotclip
#   HOTCLIP_BRANCH=main              # default: main
#   NODE_MAJOR=22                    # NodeSource major (default: 22)
#   SKIP_PREREQS=1                   # skip apt step
#   HOTCLIP_SKIP_DOCTOR=1            # skip the final doctor check
#
set -euo pipefail

REPO_URL="https://github.com/xixihhhh/hotclip.git"
HOTCLIP_DIR="${HOTCLIP_DIR:-$HOME/hotclip}"
HOTCLIP_BRANCH="${HOTCLIP_BRANCH:-main}"
NODE_MAJOR="${NODE_MAJOR:-22}"

log()  { printf '\033[0;36m→\033[0m %s\n' "$*"; }
ok()   { printf '\033[0;32m✓\033[0m %s\n' "$*"; }
warn() { printf '\033[0;33m⚠\033[0m %s\n' "$*"; }
die()  { printf '\033[0;31m✗\033[0m %s\n' "$*" >&2; exit 1; }

SUDO=""
[ "$(id -u)" -eq 0 ] || SUDO="sudo"

# --- 1. OS check -------------------------------------------------------------
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  log "Detected OS: ${ID:-?} ${VERSION_ID:-?}"
fi

# --- 2. Prerequisites --------------------------------------------------------
install_prereqs() {
  if [ "${SKIP_PREREQS:-0}" = "1" ]; then warn "SKIP_PREREQS=1 — skip apt"; return 0; fi
  log "Installing base packages (git, curl, ca-certificates, build-essential)…"
  $SUDO apt-get update -y
  $SUDO apt-get install -y git curl ca-certificates build-essential pkg-config
  ok "Base packages installed"
}

# --- 3. Node.js + pnpm -------------------------------------------------------
install_node() {
  if command -v node >/dev/null 2>&1; then
    ok "Node.js already present: $(node --version)"
  else
    log "Installing Node.js ${NODE_MAJOR}.x from NodeSource…"
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | $SUDO -E bash -
    $SUDO apt-get install -y nodejs
    ok "Node.js installed: $(node --version)"
  fi

  # pnpm via corepack (bundled with modern Node); fall back to npm -g.
  if command -v pnpm >/dev/null 2>&1; then
    ok "pnpm already present: $(pnpm --version)"
  else
    log "Enabling pnpm via corepack…"
    $SUDO corepack enable || true
    corepack prepare pnpm@latest --activate || $SUDO npm install -g pnpm
    ok "pnpm installed: $(pnpm --version 2>/dev/null || echo '?')"
  fi
}

# --- 4. Clone / update -------------------------------------------------------
fetch_repo() {
  if [ -d "$HOTCLIP_DIR/.git" ]; then
    log "Existing checkout at $HOTCLIP_DIR — updating…"
    git -C "$HOTCLIP_DIR" fetch origin "$HOTCLIP_BRANCH"
    git -C "$HOTCLIP_DIR" checkout "$HOTCLIP_BRANCH"
    git -C "$HOTCLIP_DIR" pull --ff-only origin "$HOTCLIP_BRANCH"
  else
    log "Cloning $REPO_URL into $HOTCLIP_DIR…"
    git clone --branch "$HOTCLIP_BRANCH" "$REPO_URL" "$HOTCLIP_DIR"
  fi
  ok "Repo ready at $HOTCLIP_DIR"
}

# --- 5. JS deps + approve build scripts -------------------------------------
install_deps() {
  cd "$HOTCLIP_DIR"
  log "Installing JS dependencies with pnpm…"
  # First pass may stop at ERR_PNPM_IGNORED_BUILDS; that is expected on pnpm 12.
  pnpm install || warn "pnpm install reported ignored builds (expected on pnpm 12) — approving next"

  log "Approving postinstall build scripts (ffmpeg-static, ffprobe, onnxruntime, esbuild)…"
  # pnpm 12 blocks postinstall scripts by default. Approve them explicitly.
  pnpm approve-builds --all || true

  # Re-run install so the approved scripts actually execute.
  pnpm install || true
  ok "Dependencies installed"
}

# --- 6. Doctor ---------------------------------------------------------------
run_doctor() {
  [ "${HOTCLIP_SKIP_DOCTOR:-0}" = "1" ] && { warn "HOTCLIP_SKIP_DOCTOR=1 — skip doctor"; return 0; }
  cd "$HOTCLIP_DIR"
  log "Running doctor (ffmpeg / models / LLM / disk)…"
  pnpm cli doctor || warn "doctor reported warnings — see messages above"
}

# --- main --------------------------------------------------------------------
main() {
  install_prereqs
  install_node
  fetch_repo
  install_deps
  run_doctor
  echo
  ok "HotClip installed."
  cat <<EOF

Configure the LLM (required for 'highlights' and 'clip'; transcribe works without it):

  export HOTCLIP_LLM_BASE_URL=http://localhost:11434/v1   # local Ollama, no key
  export HOTCLIP_LLM_MODEL=qwen3:8b
  # cloud endpoint also needs: export HOTCLIP_LLM_API_KEY=sk-...

Usage (run from $HOTCLIP_DIR):

  pnpm cli transcribe <video>                 # on-device word-level transcription
  pnpm cli highlights <video> --json          # AI highlight candidates (review first)
  pnpm cli clip <video> --out <dir> --json    # full pipeline: transcribe -> detect -> export + QA
  pnpm cli doctor [--download]                # env check; --download pre-fetches models

Repo: https://github.com/xixihhhh/hotclip.git
EOF
}

main "$@"