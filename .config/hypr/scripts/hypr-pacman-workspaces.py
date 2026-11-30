#!/usr/bin/env python3
"""
Hyprland Pacman Workspace Synchronizer for Noctalia
- Active workspace: 󰮯 (Pacman, yellow via focused_color: #e4df4a)
- Occupied workspaces: 󰊠 (Ghost, randomly selected arcade color on workspace switch)
  - Blinky (Red: #ff3b30)
  - Pinky (Pink: #ec4899)
  - Inky (Cyan: #48d0e0)
  - Clyde (Orange: #fb8f6f)
- Empty workspaces: ○ (Pellet, white via empty_color: #ffffff)
"""
import os
import sys
import json
import time
import socket
import signal
import random
import re

ICON_ACTIVE = "󰮯"   # Pacman
ICON_OCCUPIED = "󰊠" # Ghost
ICON_EMPTY = "○"    # Dot / Pellet

# Classic Pac-Man Arcade Ghosts
GHOST_COLORS = [
    "#ff3b30",  # Blinky (Red)
    "#ec4899",  # Pinky (Pink)
    "#48d0e0",  # Inky (Cyan)
    "#fb8f6f",  # Clyde (Orange)
]

CONFIG_PATH = os.path.expanduser("~/.config/noctalia/config.toml")
running = True
current_ghost_color = None
last_active_id = None

def get_hypr_paths():
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    uid = os.getuid()
    hypr_dir = f"/run/user/{uid}/hypr"
    if not sig and os.path.exists(hypr_dir):
        for entry in os.listdir(hypr_dir):
            candidate = os.path.join(hypr_dir, entry, ".socket.sock")
            if os.path.exists(candidate):
                sig = entry
                break
    if not sig:
        return None, None
    sock1 = f"{hypr_dir}/{sig}/.socket.sock"
    sock2 = f"{hypr_dir}/{sig}/.socket2.sock"
    return sock1, sock2

def send_cmd(sock_path, cmd):
    try:
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(1.0)
        s.connect(sock_path)
        s.sendall(cmd.encode("utf-8"))
        res = b""
        while True:
            chunk = s.recv(4096)
            if not chunk:
                break
            res += chunk
        s.close()
        return res
    except Exception:
        return None

def update_workspaces(sock1):
    global last_active_id
    raw_ws = send_cmd(sock1, "j/workspaces")
    raw_active = send_cmd(sock1, "j/activeworkspace")
    if not raw_ws or not raw_active:
        return
    try:
        workspaces = json.loads(raw_ws.decode("utf-8"))
        active = json.loads(raw_active.decode("utf-8"))
    except Exception:
        return

    active_id = active.get("id", 1)
    ws_map = {}
    for ws in workspaces:
        wid = ws.get("id", 0)
        if wid > 0:
            ws_map[wid] = ws

    # Ensure workspaces 1 to 5 are tracked (persistent set)
    all_ids = sorted(set(list(ws_map.keys()) + [1, 2, 3, 4, 5]))

    for ws_id in all_ids:
        is_active = (ws_id == active_id)
        ws_info = ws_map.get(ws_id)
        has_windows = (ws_info.get("windows", 0) > 0) if ws_info else False

        if is_active:
            target_icon = ICON_ACTIVE
        elif has_windows:
            target_icon = ICON_OCCUPIED
        else:
            target_icon = ICON_EMPTY

        current_name = ws_info.get("name") if ws_info else None
        if current_name != target_icon:
            # Use Lua dispatch which is natively supported in this Hyprland setup
            cmd = f'eval hl.dispatch(hl.dsp.workspace.rename({{ workspace = {ws_id}, name = "{target_icon}" }}))'
            send_cmd(sock1, cmd)

    last_active_id = active_id

def signal_handler(signum, frame):
    global running
    running = False
    sys.exit(0)

def main():
    global running
    signal.signal(signal.SIGINT, signal_handler)
    signal.signal(signal.SIGTERM, signal_handler)

    sock1, sock2 = get_hypr_paths()
    if not sock1 or not sock2:
        sys.exit(1)

    # Initial sync
    update_workspaces(sock1)

    # Event listening loop
    while running:
        try:
            s2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s2.connect(sock2)
            buffer = ""
            while running:
                data = s2.recv(4096)
                if not data:
                    break
                buffer += data.decode("utf-8", errors="ignore")
                while "\n" in buffer:
                    line, buffer = buffer.split("\n", 1)
                    line = line.strip()
                    if not line:
                        continue
                    event_type = line.split(">>")[0]
                    if event_type in (
                        "workspace", "workspacev2", "focusedmon",
                        "openwindow", "closewindow", "movewindow", "movewindowv2",
                        "createworkspace", "createworkspacev2",
                        "destroyworkspace", "destroyworkspacev2",
                        "fullscreen", "activewindow", "activewindowv2"
                    ):
                        update_workspaces(sock1)
            s2.close()
        except Exception:
            time.sleep(1)
            sock1, sock2 = get_hypr_paths()

if __name__ == "__main__":
    main()
