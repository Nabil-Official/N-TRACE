#!/usr/bin/env bash
set -Eeuo pipefail

GREEN='\033[1;32m'
RED='\033[1;31m'
YELLOW='\033[1;33m'
RESET='\033[0m'

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PORT="${PORT:-8080}"
PHP_PID=""
NGROK_PID=""
IP_READER_PID=""
IP_FIFO=""
NGROK_LOG=""

cleanup() {
  if [[ -n "$NGROK_PID" ]]; then kill "$NGROK_PID" 2>/dev/null || true; fi
  if [[ -n "$PHP_PID" ]]; then kill "$PHP_PID" 2>/dev/null || true; fi
  if [[ -n "$IP_READER_PID" ]]; then kill "$IP_READER_PID" 2>/dev/null || true; fi
  if [[ -n "$IP_FIFO" ]]; then rm -f "$IP_FIFO"; fi
  if [[ -n "$NGROK_LOG" ]]; then rm -f "$NGROK_LOG"; fi
}
trap cleanup EXIT INT TERM

say() {
  printf '%b%s%b\n' "$1" "$2" "$RESET"
}

is_termux() {
  [[ -n "${TERMUX_VERSION:-}" ]] || [[ "${PREFIX:-}" == *"/com.termux"* ]]
}


install_deps() {
  if command -v pkg >/dev/null 2>&1; then

    if ! command -v curl >/dev/null 2>&1; then
      say "$GREEN" "[*] Installing curl..."
      pkg install -y curl >/dev/null 2>&1
    fi

    if ! command -v tar >/dev/null 2>&1; then
      say "$GREEN" "[*] Installing tar..."
      pkg install -y tar >/dev/null 2>&1
    fi

    if ! command -v php >/dev/null 2>&1; then
      say "$GREEN" "[*] Installing PHP..."
      pkg install -y php >/dev/null 2>&1
    fi

    if is_termux && ! command -v proot >/dev/null 2>&1; then
      say "$GREEN" "[*] Installing proot..."
      pkg install -y proot >/dev/null 2>&1
    fi

  elif command -v apt-get >/dev/null 2>&1; then

    if ! command -v curl >/dev/null 2>&1 ||
       ! command -v tar >/dev/null 2>&1 ||
       ! command -v php >/dev/null 2>&1; then

      say "$GREEN" "[*] Updating package lists..."
      sudo apt-get update -qq >/dev/null 2>&1

      say "$GREEN" "[*] Installing required packages..."
      sudo apt-get install -y -qq curl tar php-cli >/dev/null 2>&1
    fi

  else
    say "$RED" "[!] Install PHP, curl and tar using your package manager first."
    exit 1
  fi
}

install_ngrok() {
  export PATH="$HOME/.local/bin:$PATH"
  if command -v ngrok >/dev/null 2>&1; then
    return
  fi

  say "$YELLOW" "[*] Downloading the official ngrok Linux binary..."
  local arch url tmp
  arch="$(uname -m)"

  case "$arch" in
    aarch64|arm64) url="https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-arm64.tgz" ;;
    armv7l|armv6l) url="https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-arm.tgz" ;;
    x86_64|amd64) url="https://bin.equinox.io/c/bNyj1mQVY4c/ngrok-v3-stable-linux-amd64.tgz" ;;
    *) say "$RED" "[!] Unsupported CPU architecture: $arch"; exit 1 ;;
  esac

  tmp="$(mktemp -d)"
  if ! curl -fsSL "$url" -o "$tmp/ngrok.tgz"; then
    say "$RED" "[!] ngrok download failed. Check your internet connection."
    rm -rf "$tmp"
    exit 1
  fi

  if ! tar -xzf "$tmp/ngrok.tgz" -C "$tmp"; then
    say "$RED" "[!] Could not extract the ngrok archive."
    rm -rf "$tmp"
    exit 1
  fi

  mkdir -p "$HOME/.local/bin"
  install -m 755 "$tmp/ngrok" "$HOME/.local/bin/ngrok"
  rm -rf "$tmp"
  export PATH="$HOME/.local/bin:$PATH"

  if ! command -v ngrok >/dev/null 2>&1; then
    say "$YELLOW" "[i] Add this to your shell profile: export PATH=\"\$HOME/.local/bin:\$PATH\""
    say "$RED" "[!] ngrok is installed but is not on PATH in this session."
    exit 1
  fi
}

main() {
  #clear 2>/dev/null || true
  #printf '%b\n' "${GREEN}=============================="
  #printf '%b\n' "        N-TRACE + NGROK"
  #printf '%b\n' "==============================${RESET}"
  echo
  install_deps
  install_ngrok

  if ! ngrok config check >/dev/null 2>&1; then
    printf '\nGet your authtoken from: https://dashboard.ngrok.com/get-started/your-authtoken\n'
    read -r -s -p "Paste ngrok authtoken: " token
    printf '\n'
    [[ -n "$token" ]] || { say "$RED" "[!] Authtoken is required."; exit 1; }
    ngrok config add-authtoken "$token" >/dev/null
    unset token
  fi

  # Android shared storage (/sdcard) does not support FIFOs; use Termux private storage.
  if [[ ! -f "$SCRIPT_DIR/index.php" ]]; then
    say "$RED" "[!] index.php not found in the same directory as this script."
    exit 1
  fi

  IP_FIFO="${TMPDIR:-$HOME}/ntrace-visitor-ips-$$.fifo"
  rm -f "$IP_FIFO"
  mkfifo "$IP_FIFO"
  export NTRACE_IP_FIFO="$IP_FIFO"
  cat "$IP_FIFO" &
  IP_READER_PID=$!


  while true; do
    read -r -p "Local port [8080]: " entered
    PORT="${entered:-8080}"
    if [[ "$PORT" =~ ^[0-9]+$ ]] && (( PORT >= 1024 && PORT <= 65535 )); then
      break
    fi
    say "$RED" "[!] Enter a port from 1024 to 65535."
  done
  php -S "127.0.0.1:$PORT" -t "$SCRIPT_DIR" >/dev/null 2>&1 &
  PHP_PID=$!
  sleep 1
  if ! kill -0 "$PHP_PID" 2>/dev/null; then
    say "$RED" "[!] PHP server failed to start; check whether the port is in use."
    exit 1
  fi
  echo
  say "$GREEN" "[+] Localhost: http://127.0.0.1:$PORT"
  say "$YELLOW" "[*] Starting ngrok tunnel. The public URL will appear below."
  
  NGROK_LOG="${TMPDIR:-$HOME}/ntrace-ngrok-$$.log"
  : > "$NGROK_LOG"

  if is_termux && command -v proot >/dev/null 2>&1 && [[ -f "$PREFIX/etc/resolv.conf" ]]; then
    proot -b "$PREFIX/etc/resolv.conf:/etc/resolv.conf" ngrok http "$PORT" --log=stdout >"$NGROK_LOG" 2>&1 &
  else
    ngrok http "$PORT" --log=stdout >"$NGROK_LOG" 2>&1 &
  fi
  NGROK_PID=$!

  local public_url="" attempt
  for attempt in $(seq 1 60); do
    if ! kill -0 "$NGROK_PID" 2>/dev/null; then
      break
    fi

    # ngrok may move its local inspection API from 4040 to 4041/4044
    # when that port is already occupied. Read the actual tunnel URL
    # from ngrok's own startup log instead of assuming API port 4040.
    public_url="$(
  grep -Eo 'url=https://[^[:space:]]+' "$NGROK_LOG" 2>/dev/null | tail -n 1 | sed 's/^url=//' || true )"
    [[ -n "$public_url" ]] && break
    sleep 1
  done

if [[ -n "$public_url" ]]; then
    say "$GREEN" "[+] Public URL: $public_url"   
#printf '[+] Public URL: %s\n' "$public_url"
    echo  
 say "$GREEN" "[+] Tunnel is running. Press CTRL+C to stop."
  
say "$YELLOW" "[*] Waiting for visitor logs..."
echo
touch "$SCRIPT_DIR/ip.txt"

tail -n 0 -F "$SCRIPT_DIR/ip.txt" | while IFS= read -r line; do
    if [[ "$line" == *"IP:"* ]]; then
        ip="${line#*IP:}"
        printf '\033[1;32m[+]\033[0m \033[1;36mIP :\033[0m \033[1;37m%s\033[0m\n' "$ip"
    fi
done
else
    say "$RED" "[!] ngrok did not provide a public URL."
    if [[ -s "$NGROK_LOG" ]]; then
        printf '%s\n' "--- ngrok error details ---"
        tail -n 12 "$NGROK_LOG"
    else
        printf '%s\n' "ngrok exited without writing a log. Check internet, authtoken, and DNS."
    fi
    exit 1
fi
rm -f "$SCRIPT_DIR/ip.txt"
rm -f "$NGROK_LOG"
}
main "$@"

