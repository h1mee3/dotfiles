#!/usr/bin/env bash
# ==============================================================================
# mount_dotfiles.sh - Sync or bind-mount dotfiles between $HOME and repo
# ==============================================================================
# Supports:
# - sync: Copy your live dotfiles from $HOME into this repo (no sudo needed),
#         excluding backups, logs, and sensitive runtime files.
# - mount/unmount/status/fstab/systemd: Bind-mount folders/files directly into
#         this git repository so edits in ~/.config reflect live in git.
# ==============================================================================

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Identify the target non-root user (even when running under sudo)
if [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "root" ]; then
  TARGET_USER="$SUDO_USER"
elif [ "$(id -u)" -eq 0 ]; then
  TARGET_USER="$(stat -c '%U' "$REPO_DIR")"
else
  TARGET_USER="$(id -un)"
fi

HOME_DIR="$(getent passwd "$TARGET_USER" | cut -d: -f6)"

# Config folders to track (paths relative to HOME and REPO)
FOLDERS=(
  ".config/hypr"
  ".config/noctalia"
  ".config/waybar"
  ".config/rofi"
  ".config/kitty"
  ".config/btop"
  ".config/nvim"
  ".config/mako"
  ".config/fastfetch"
  ".config/oh-my-posh"
  ".config/sunshine"
  ".config/mpv"
  ".config/wofi"
  ".config/wlogout"
  ".config/eww"
  ".config/gtk-3.0"
  ".config/gtk-4.0"
  ".icons/default"
  ".local/share/rofi"
  ".scripts"
)

# Individual files to track
FILES=(
  ".bashrc"
  ".config/brave-flags.conf"
  ".config/systemd/user/hypr-pacman-workspaces.service"
  ".config/systemd/user/noctalia-solaar-bridge.service"
  ".config/systemd/user/wengine.service"
  ".local/bin/noctalia"
)

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

check_root() {
  if [ "$(id -u)" -ne 0 ]; then
    echo -e "${YELLOW}[!] Root privileges required for bind mounts. Re-running with sudo...${NC}"
    exec sudo bash "$0" "$@"
  fi
}

do_sync() {
  echo -e "${BLUE}==> Syncing dotfiles from ${HOME_DIR} into repository: ${REPO_DIR}${NC}"
  python3 - "$HOME_DIR" "$REPO_DIR" "${FOLDERS[@]}" -- "${FILES[@]}" << 'PYEOF'
import fnmatch
import shutil
import sys
from pathlib import Path

args = sys.argv[1:]
home = Path(args[0])
repo = Path(args[1])
rest = args[2:]
sep = rest.index("--")
folders = rest[:sep]
files = rest[sep + 1:]

EXCLUDE_PATTERNS = {
    "*.bak",
    "*.backup",
    "*.log",
    "credentials",
    "sunshine_state.json",
    "bookmarks",
    "servers",
    "__pycache__",
}

def ignore_func(dirpath, names):
    ignored = set()
    for name in names:
        for pat in EXCLUDE_PATTERNS:
            if fnmatch.fnmatch(name, pat):
                ignored.add(name)
                break
    return ignored

for rel in folders:
    src = home / rel
    dst = repo / rel
    if not src.is_dir():
        print(f"[SKIP] Missing directory: {src}")
        continue
    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst, symlinks=True, ignore=ignore_func)
    print(f"[OK] Synced {rel}")

# Convert known absolute symlinks inside the repo to relative symlinks
current_theme = repo / ".config/hypr/themes/current.conf"
if current_theme.is_symlink():
    current_theme.unlink()
    current_theme.symlink_to("noctalia.conf")

gtk4_css = repo / ".config/gtk-4.0/gtk.css"
if gtk4_css.is_symlink():
    gtk4_css.unlink()
    gtk4_css.symlink_to("../gtk-3.0/gtk.css")

for rel in files:
    src = home / rel
    dst = repo / rel
    if not src.is_file():
        print(f"[SKIP] Missing file: {src}")
        continue
    dst.parent.mkdir(parents=True, exist_ok=True)
    if rel.startswith(".config/systemd/user/") and rel.endswith(".service"):
        dst.write_text(src.read_text().replace(str(home), "%h"))
    elif rel == ".local/bin/noctalia":
        dst.write_text("""#!/usr/bin/env bash
# Noctalia wrapper: sets DBUS_SYSTEM_BUS_ADDRESS if noctalia-solaar-bridge is active
SOCKET_PATH="/run/user/$(id -u)/noctalia-system-bus.sock"
if [ -S "$SOCKET_PATH" ]; then
    export DBUS_SYSTEM_BUS_ADDRESS="unix:path=$SOCKET_PATH"
fi
if [ -x "$HOME/.local/lib/noctalia/noctalia" ]; then
    exec "$HOME/.local/lib/noctalia/noctalia" "$@"
fi
exec /usr/bin/noctalia "$@"
""")
        dst.chmod(0o755)
    else:
        shutil.copy2(src, dst)
    print(f"[OK] Synced {rel}")
PYEOF
  echo -e "\n${GREEN}[SUCCESS]${NC} Dotfiles synced into ${REPO_DIR}."
}

do_mount() {
  check_root "$@"
  echo -e "${BLUE}==> Mounting dotfiles into repository: ${REPO_DIR}${NC}"

  # Mount folders
  for rel in "${FOLDERS[@]}"; do
    src="${HOME_DIR}/${rel}"
    dst="${REPO_DIR}/${rel}"

    if [ ! -d "$src" ]; then
      echo -e "${YELLOW}[SKIP]${NC} Source directory does not exist: $src"
      continue
    fi

    if [ ! -d "$dst" ]; then
      mkdir -p "$dst"
      chown "$TARGET_USER:$TARGET_USER" "$dst"
    fi

    if mountpoint -q "$dst"; then
      echo -e "${GREEN}[MOUNTED]${NC} Already mounted: $dst"
    else
      mount --bind "$src" "$dst"
      echo -e "${GREEN}[OK]${NC} Mounted $src -> $dst"
    fi
  done

  # Mount files
  for rel in "${FILES[@]}"; do
    src="${HOME_DIR}/${rel}"
    dst="${REPO_DIR}/${rel}"

    if [ ! -f "$src" ]; then
      echo -e "${YELLOW}[SKIP]${NC} Source file does not exist: $src"
      continue
    fi

    mkdir -p "$(dirname "$dst")"
    if [ ! -e "$dst" ]; then
      touch "$dst"
      chown "$TARGET_USER:$TARGET_USER" "$dst"
    fi

    if mountpoint -q "$dst"; then
      echo -e "${GREEN}[MOUNTED]${NC} Already mounted: $dst"
    else
      mount --bind "$src" "$dst"
      echo -e "${GREEN}[OK]${NC} Mounted $src -> $dst"
    fi
  done

  echo -e "\n${GREEN}[SUCCESS]${NC} All dotfiles are mounted. Any edits in ~/.config are immediately live in git!"
}

do_unmount() {
  check_root "$@"
  echo -e "${BLUE}==> Unmounting dotfiles from repository: ${REPO_DIR}${NC}"

  for rel in "${FOLDERS[@]}" "${FILES[@]}"; do
    dst="${REPO_DIR}/${rel}"
    if [ -e "$dst" ] && mountpoint -q "$dst"; then
      umount "$dst"
      echo -e "${GREEN}[OK]${NC} Unmounted $dst"
    fi
  done

  echo -e "\n${GREEN}[SUCCESS]${NC} All dotfiles unmounted."
}

do_status() {
  echo -e "${BLUE}==> Mount status for ${REPO_DIR}:${NC}"
  printf "%-52s %-15s\n" "TARGET" "STATUS"
  printf "%-52s %-15s\n" "------" "------"

  for rel in "${FOLDERS[@]}" "${FILES[@]}"; do
    dst="${REPO_DIR}/${rel}"
    if [ -e "$dst" ] && mountpoint -q "$dst"; then
      printf "%-52s ${GREEN}%-15s${NC}\n" "$rel" "MOUNTED"
    else
      printf "%-52s ${YELLOW}%-15s${NC}\n" "$rel" "not mounted"
    fi
  done
}

do_fstab() {
  echo -e "# Add the following lines to /etc/fstab for automatic bind-mounting on boot:"
  for rel in "${FOLDERS[@]}" "${FILES[@]}"; do
    src="${HOME_DIR}/${rel}"
    dst="${REPO_DIR}/${rel}"
    if [ -e "$src" ]; then
      echo "$src  $dst  none  bind,nofail  0  0"
    fi
  done
}

do_systemd() {
  cat << EOF
# Systemd Service template: /etc/systemd/system/dotfiles-bindmount.service
# To install:
#   sudo bash mount_dotfiles.sh systemd | sudo tee /etc/systemd/system/dotfiles-bindmount.service
#   sudo systemctl daemon-reload
#   sudo systemctl enable --now dotfiles-bindmount.service

[Unit]
Description=Bind Mount Dotfiles to Git Repo
After=local-fs.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=${REPO_DIR}/mount_dotfiles.sh mount
ExecStop=${REPO_DIR}/mount_dotfiles.sh unmount

[Install]
WantedBy=multi-user.target
EOF
}

usage() {
  echo "Usage: $0 {sync|mount|unmount|status|fstab|systemd}"
  echo ""
  echo "Commands:"
  echo "  sync      - Copy tracked dotfiles from \$HOME into this repo (no sudo needed)"
  echo "  mount     - Bind mount all needed folders and files into the repo"
  echo "  unmount   - Unmount all dotfile mountpoints from the repo"
  echo "  status    - Show mount status of all tracked dotfile paths"
  echo "  fstab     - Output fstab entries for persistent mounts on boot"
  echo "  systemd   - Output a systemd unit file to auto-mount on boot"
  exit 1
}

case "${1:-mount}" in
  sync)
    do_sync
    ;;
  mount)
    do_mount "$@"
    ;;
  unmount|umount)
    do_unmount "$@"
    ;;
  status)
    do_status
    ;;
  fstab)
    do_fstab
    ;;
  systemd)
    do_systemd
    ;;
  *)
    usage
    ;;
esac
