#!/usr/bin/env bash
set -e

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

RED='\033[1;31m'
CYAN='\033[1;36m'
RESET='\033[0m'

info() { echo -e "${CYAN}[+] $1${RESET}"; }
fail() { echo -e "${RED}[!] $1${RESET}"; exit 1; }

IS_TERMUX=false
[[ "$PREFIX" == *com.termux* ]] && IS_TERMUX=true

if ! command -v python3 >/dev/null 2>&1; then
  info "Installing Python..."
  if $IS_TERMUX; then
    pkg update -y && pkg install python -y
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update && sudo apt-get install -y python3
  fi
  command -v python3 >/dev/null 2>&1 || fail "Python install failed."
fi

[[ -f main.py ]] || fail "main.py not found."

info "Starting N-TRACE..."
exec python3 main.py "$@"
