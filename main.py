#!/usr/bin/env python3
import os
import sys
import time
import shutil
import subprocess
from modules.ip_tracer import trace_ip
from modules.random_ip import generate_many

WHITE = "\033[1;37m"
GREY = "\033[0;37m"
GREEN = "\033[1;32m"
RED = "\033[1;31m"
YELLOW = "\033[1;33m"
CYAN = "\033[1;36m"
RESET = "\033[0m"

APP_NAME = "N-TRACE"
AUTHOR = "Nabil Rahman"
GITHUB = "github.com/Nabil-Official"
VERSION = "v1.0.0"

GRADIENT_STOPS = [
    (99, 102, 241),
    (45, 212, 191),
]

BANNER_ART = [
    r" _   _       _____ ____      _    ____ _____ ",
    r"| \ | |     |_   _|  _ \    / \  / ___| ____|",
    r"|  \| | ____  | | | |_) |  / _ \| |   |  _|  ",
    r"| |\  ||____| | | |  _  < / ___ \ |___| |___  ",
    r"|_| \_|       |_| |_| \_\/_/   \_\____|_____|",
]


def lerp(a, b, t):
    return a + (b - a) * t


def gradient_color(t):
    """t in [0,1] -> interpolated (r,g,b) across GRADIENT_STOPS."""
    segments = len(GRADIENT_STOPS) - 1
    pos = t * segments
    i = min(int(pos), segments - 1)
    local_t = pos - i
    r1, g1, b1 = GRADIENT_STOPS[i]
    r2, g2, b2 = GRADIENT_STOPS[i + 1]
    return (
        round(lerp(r1, r2, local_t)),
        round(lerp(g1, g2, local_t)),
        round(lerp(b1, b2, local_t)),
    )


def print_gradient_line(line, width):
    out = []
    for idx, ch in enumerate(line):
        if ch == " ":
            out.append(" ")
            continue
        r, g, b = gradient_color(idx / max(width - 1, 1))
        out.append(f"\033[1m\033[38;2;{r};{g};{b}m{ch}{RESET}")
    print("".join(out))


def print_banner():
    width = max(len(l) for l in BANNER_ART)
    for line in BANNER_ART:
        print_gradient_line(line, width)


def clear():
    os.system("clear" if os.name == "posix" else "cls")


def pause():
    input(f"\n{GREY}Press Enter to continue...{RESET}")


def term_width(default=50):
    try:
        columns = shutil.get_terminal_size().columns
    except Exception:
        return default
    return max(40, min(columns, 90))


def box_top(width):
    print(CYAN + "+" + "-" * (width - 2) + "+" + RESET)


def box_bottom(width):
    print(CYAN + "+" + "-" * (width - 2) + "+" + RESET)


def box_divider(width):
    print(CYAN + "+" + "-" * (width - 2) + "+" + RESET)


def box_line(text, width, color=WHITE, center=False):
    inner = width - 4
    text = text.center(inner) if center else text.ljust(inner)
    print(CYAN + "| " + RESET + color + text + RESET + CYAN + " |" + RESET)


def print_info_box():
    width = term_width()
    box_top(width)
    box_line(f"Version     {VERSION}", width, color=WHITE)
    box_line(f"Created by  {AUTHOR}", width, color=WHITE)
    box_line(f"GitHub      {GITHUB}", width, color=WHITE)
    box_bottom(width)


def print_header():
    print_banner()
    print()
    print_info_box()


def print_menu():
    items = [
        ("1", "IP-TRACER", "geolocation & ISP lookup for a public IP"),
        ("2", "IP-PHISH", "capture the Target's IP Address"),
        ("3", "RANDOM-IP-GENERATOR", "generate random public IPv4 addresses"),
        ("4", "UPDATE", "check update instructions"),
        ("5", "EXIT", "close N-TRACE"),
    ]
    width = term_width()
    print()
    box_top(width)
    box_line("MAIN MENU", width, color=WHITE, center=True)
    box_divider(width)
    for number, label, desc in items:
        inner = width - 4
        label_field = f"{number}.".ljust(4) + label
        box_line(label_field, width, color=GREEN)
        if desc:
            box_line(f"    {desc}", width, color=GREY)
        box_line("", width)
    box_bottom(width)


def menu():
    while True:
        clear()
        print_header()
        print_menu()
        print()
        choice = input(f"{WHITE}Select : {RESET}").strip()

        if choice == "1":
            ip = input(f"{CYAN}Enter public IP (blank = your public IP): {RESET}").strip()
            trace_ip(ip or None)
            pause()
        elif choice == "2":
            script_path = os.path.join(
                os.path.dirname(os.path.abspath(__file__)),
                "modules",
                "ip-phish",
                "start.sh"
            )

            if os.path.isfile(script_path):
                subprocess.run(["bash", script_path], check=False)
                input("\\nPress Enter to return to N-TRACE menu...")
            else:
                print(RED + "[!] IP-PHISH script not found!" + RESET)
                pause()
        elif choice == "3":
            try:
                raw = input(f"{CYAN}How many random IPs do you want (max 50): {RESET}").strip()
                count = int(raw) if raw else 1
            except ValueError:
                print(RED + "[!] Invalid number." + RESET)
                pause()
                continue
            ips = generate_many(count)
            print(f"\n{WHITE}Random IPv4 addresses:{RESET}\n")
            for addr in ips:
                print(f"  {GREEN}{addr}{RESET}")
            pause()
        elif choice == "4":
             repo_dir = os.path.dirname(os.path.abspath(__file__))
             git_dir = os.path.join(repo_dir, ".git")

             if not os.path.isdir(git_dir):
                print(RED + "\n[!] This copy wasn't installed via 'git clone'." + RESET)
                print(GREY + "    Re-download N-TRACE from GitHub to enable auto-update." + RESET)
                pause()
                continue

             if shutil.which("git") is None:
                print(RED + "\n[!] git is not installed." + RESET)
                if os.environ.get("PREFIX", "").find("com.termux") != -1:
                   print(GREY + "    Run: pkg install git -y" + RESET)
                else:
                   print(GREY + "    Install git using your package manager." + RESET)
                   pause()
                   continue

             print(CYAN + "\n[+] Checking for updates..." + RESET)
             result = subprocess.run(
                     ["git", "-C", repo_dir, "pull", "--ff-only"],
             capture_output=True, text=True )
             print(result.stdout.strip())
             if result.returncode != 0:
                print(RED + "[!] Update failed:" + RESET)
                print(result.stderr.strip())
             else:
                print(GREEN + "[+] N-TRACE is up to date." + RESET)
                pause()
        elif choice == "5":
            print(GREEN + "\n[+] N-TRACE closed." + RESET)
            break
        else:
            print(RED + "[!] Invalid option." + RESET)
            time.sleep(1)


if __name__ == "__main__":
    try:
        menu()
    except KeyboardInterrupt:
        print("\n" + YELLOW + "[!] Interrupted." + RESET)
        sys.exit(0)
