#!/usr/bin/env python3
import argparse
import getpass
import os
import shutil
import stat
import subprocess
import sys
from pathlib import Path

import install_fonts

BLUE = '\033[0;34m'
GREEN = '\033[0;32m'
YELLOW = '\033[1;33m'
RED = '\033[0;31m'
NC = '\033[0m'


def print_info(msg):
    print(f"{BLUE}[INFO]{NC} {msg}")


def print_success(msg):
    print(f"{GREEN}[SUCCESS]{NC} {msg}")


def print_warn(msg):
    print(f"{YELLOW}[WARN]{NC} {msg}")


def print_error(msg):
    print(f"{RED}[ERROR]{NC} {msg}")


def run_command(cmd, shell=True, check=True):
    try:
        subprocess.run(cmd, shell=shell, check=check)
    except subprocess.CalledProcessError:
        print_error(f"Command failed: {cmd}")
        sys.exit(1)


def copy_folder(src_name):
    script_dir = Path(__file__).resolve().parent
    source = script_dir / src_name
    destination = Path.home() / src_name

    if not source.is_dir():
        print_warn(f"Source {src_name} not found in script directory.")
        return

    print_info(f"Copying {src_name} to {destination}...")
    destination.mkdir(parents=True, exist_ok=True)
    # Preserve symlinks, permissions, and dotfiles while merging into destination
    shutil.copytree(source, destination, symlinks=True, dirs_exist_ok=True)


def copy_file(file_name):
    script_dir = Path(__file__).resolve().parent
    source = script_dir / file_name
    destination = Path.home() / file_name

    if not source.is_file():
        print_warn(f"{file_name} not found in script directory.")
        return

    print_info(f"Copying {file_name} to {destination}...")
    destination.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(source, destination)


def make_scripts_executable():
    user_home = Path.home()
    script_dirs = [
        user_home / ".scripts",
        user_home / ".local/bin",
        user_home / ".config/hypr/scripts",
        user_home / ".config/noctalia/scripts",
        user_home / ".config/eww/scripts",
        user_home / ".config/waybar/scripts",
        user_home / ".config/sunshine/scripts",
        user_home / ".config/rofi/scripts",
    ]
    for directory in script_dirs:
        if not directory.is_dir():
            continue
        for item in directory.rglob("*"):
            if item.is_file() and not item.is_symlink():
                if item.suffix in {".sh", ".py"} or directory == user_home / ".local/bin":
                    mode = item.stat().st_mode
                    item.chmod(mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def main(confirm=None, install_sunshine=None, skip_packages=False):
    current_user = getpass.getuser()
    user_home = str(Path.home())

    print(f"\n{BLUE}╔════════════════════════════════════════════╗{NC}")
    print(f"{BLUE}║           YukiOS dotfiles installer        ║{NC}")
    print(f"{BLUE}╚════════════════════════════════════════════╝{NC}\n")

    auto_yes = confirm is not None and confirm.lower() == 'y'
    if confirm is None:
        confirm = input(f"{YELLOW}[?]{NC} Proceed with installation for user '{current_user}'? [y/N]: ")
    if confirm.lower() != 'y':
        return

    sunshine_url = 'https://github.com/LizardByte/Sunshine/releases/download/v2026.131.3509/sunshine-2026.131.3509-1-x86_64.pkg.tar.zst'

    # --- 1. Install Packages ---
    if not skip_packages:
        pkgs = (
            "hyprland xdg-desktop-portal-hyprland wayland wl-clipboard xorg-xwayland "
            "hyprpolkitagent noctalia waybar rofi wofi wlogout mako eww swaybg "
            "libnotify jq kitty btop fastfetch neovim oh-my-posh mpv yt-dlp wget "
            "pacman-contrib python nautilus grim slurp cliphist brightnessctl "
            "pipewire wireplumber pipewire-pulse pavucontrol playerctl "
            "network-manager-applet power-profiles-daemon blueman solaar polkit "
            "gnome-keyring sddm vesktop brave-bin papirus-icon-theme "
            "bibata-cursor-theme ttf-jetbrains-mono-nerd"
        )

        print_info("Installing Arch/AUR packages with yay...")
        run_command(f"yay -Syu --needed --noconfirm {pkgs}")

        if install_sunshine is None and not auto_yes:
            sunshine_ans = input(f"{YELLOW}[?]{NC} Install Sunshine (Game Streaming Server)? [y/N]: ")
            install_sunshine = sunshine_ans.lower() == 'y'

        if install_sunshine:
            print_info("Installing Sunshine...")
            sunshine_pkg = os.path.join(user_home, "sunshine.pkg.tar.zst")
            sunshine_commands = (
                f"wget '{sunshine_url}' -O '{sunshine_pkg}'",
                f"sudo pacman -U '{sunshine_pkg}' --noconfirm",
                f"rm -f '{sunshine_pkg}'",
                "systemctl --user enable sunshine",
            )
            for command in sunshine_commands:
                run_command(command)

    # --- 2. Deploy Dotfiles ---
    for folder in [".config", ".local", ".scripts", ".icons"]:
        copy_folder(folder)
    copy_file(".bashrc")
    make_scripts_executable()
    print_success("Dotfiles deployed.")

    # --- 3. Fonts ---
    if not skip_packages:
        install_fonts.main(auto_yes=auto_yes)

    # --- 4. Enable Services ---
    print_info("Configuring user and system services...")
    subprocess.run("systemctl --user daemon-reload", shell=True, check=False)

    # Mask dunst so Noctalia / Mako owns org.freedesktop.Notifications
    subprocess.run("systemctl --user mask dunst.service", shell=True, check=False)

    user_services = [
        "hyprpolkitagent",
        "pipewire",
        "wireplumber",
        "hypr-pacman-workspaces",
        "noctalia-solaar-bridge",
    ]
    for svc in user_services:
        subprocess.run(f"systemctl --user enable {svc}.service", shell=True, check=False)

    system_services = ["sddm", "NetworkManager", "power-profiles-daemon"]
    for svc in system_services:
        subprocess.run(f"sudo systemctl enable {svc}.service", shell=True, check=False)

    # --- 5. System Configuration ---
    print_info("Configuring system time and timezone...")
    try:
        run_command("sudo timedatectl set-timezone America/Santiago")
        run_command("sudo timedatectl set-ntp true")
        run_command("sudo hwclock --systohc")
        print_success("Timezone and NTP configured.")
    except SystemExit:
        print_warn("Skipped or failed timezone/NTP configuration.")

    print_info("Tip: Switch between Noctalia and Classic Waybar anytime with: ~/.config/hypr/scripts/switch-shell.sh")
    print_success(f"YukiOS setup complete for {current_user}! Please reboot.")


if __name__ == "__main__":
    if os.geteuid() == 0:
        print_error("Please do not run this script as root (use sudo within the script instead)")
        sys.exit(1)

    parser = argparse.ArgumentParser(description="YukiOS Hyprland + Noctalia dotfiles installer")
    parser.add_argument("-y", "--yes", action="store_true", help="Non-interactive confirmation")
    parser.add_argument("--sunshine", action="store_true", help="Also install Sunshine game streaming server")
    parser.add_argument("--dotfiles-only", action="store_true", help="Only copy dotfiles and configure user services (skip package installation)")
    args = parser.parse_args()
    main(
        confirm='y' if args.yes else None,
        install_sunshine=True if args.sunshine else (False if args.yes else None),
        skip_packages=args.dotfiles_only,
    )
