#!/usr/bin/env bash
set -euo pipefail

EWW_DIR="$HOME/.config/eww"
SCRIPTS_DIR="$EWW_DIR/scripts"

mkdir -p "$SCRIPTS_DIR"

# ----------------------------------------------------------------------
# 1. Multi-Account & Multi-Email Bridge
# ----------------------------------------------------------------------
cat << 'EOF' > "$SCRIPTS_DIR/gworkspace_eww.py"
#!/usr/bin/env python3
import sys
import os
import json
import re
from datetime import datetime, timezone, timedelta

APP_DIR = "/home/hime/.local/share/gworkspace/src"
if APP_DIR not in sys.path:
    sys.path.insert(0, APP_DIR)

try:
    import db
except Exception as err:
    print(json.dumps({
        "events": [],
        "emails": [],
        "accounts": [],
        "total_unread": 0,
        "error": str(err)[:24]
    }))
    sys.exit(0)

def parse_iso(ts_str):
    if not ts_str:
        return None
    try:
        clean_ts = ts_str.replace("Z", "+00:00")
        dt = datetime.fromisoformat(clean_ts)
        if dt.tzinfo is None:
            dt = dt.replace(tzinfo=timezone.utc)
        return dt
    except Exception:
        return None

def sanitize_link(link, account_email):
    if not link:
        return f"https://mail.google.com/mail/?authuser={account_email}#all" if account_email else "https://mail.google.com"
    if "/mail/u/" in link:
        link = re.sub(r"/mail/u/[^/#?]+/?", f"/mail/?authuser={account_email}", link)
        link = link.replace("/#inbox/", "#all/").replace("#inbox/", "#all/")
    elif "/calendar/u/" in link:
        link = re.sub(r"/calendar/u/[^/#?]+/?", f"/calendar/r?authuser={account_email}&", link)
    return link

def format_acc_label(email_str):
    if not email_str:
        return ""
    name = email_str.split("@")[0]
    return name[:12]

def main():
    try:
        db.init_db()
        now_utc = datetime.now(timezone.utc)
        now_local = datetime.now()

        # 1. Accounts breakdown & unread counts
        raw_accounts = db.get_accounts()
        accounts_data = []
        total_unread = 0

        with db.get_db() as conn:
            cursor = conn.cursor()
            for acc in raw_accounts:
                email = acc['email']
                cursor.execute(
                    "SELECT COUNT(*) as unread FROM emails WHERE account_email = ? AND is_read = 0 AND is_spam = 0",
                    (email,)
                )
                cnt = cursor.fetchone()['unread']
                total_unread += cnt
                accounts_data.append({
                    "email": email,
                    "short": format_acc_label(email),
                    "unread": cnt,
                    "inbox_url": f"https://mail.google.com/mail/?authuser={email}#all"
                })

        # 2. Upcoming meetings (up to 2)
        raw_events = db.get_upcoming_events(limit=8)
        events_list = []
        for ev in raw_events:
            end_dt = parse_iso(ev['end_time'])
            if end_dt and end_dt >= now_utc:
                start_dt = parse_iso(ev['start_time'])
                if start_dt:
                    diff_sec = (start_dt - now_utc).total_seconds()
                    is_urgent = 0 <= diff_sec <= 900

                    local_dt = start_dt.astimezone()
                    if local_dt.date() == now_local.date():
                        time_str = local_dt.strftime("%I:%M %p")
                    elif local_dt.date() == (now_local + timedelta(days=1)).date():
                        time_str = f"Tmrw {local_dt.strftime('%I:%M %p')}"
                    else:
                        time_str = local_dt.strftime("%b %d %I:%M")
                else:
                    time_str = "--:--"
                    is_urgent = False

                link = ev['hangout_link'] or ev['html_link'] or f"https://calendar.google.com/calendar/r?authuser={ev['account_email']}"

                events_list.append({
                    "summary": (ev['summary'] or "Meeting")[:26],
                    "time": time_str,
                    "account": format_acc_label(ev['account_email']),
                    "link": link,
                    "urgent": "true" if is_urgent else "false"
                })
                if len(events_list) == 2:
                    break

        # 3. Recent unread/active emails (up to 3)
        raw_emails = db.get_recent_emails(limit=3, include_spam=False)
        emails_list = []
        for em in raw_emails:
            sender_raw = em['sender'] or "Unknown"
            sender_name = sender_raw.split("<")[0].strip("\"' ")
            subject = (em['subject'] or "(No Subject)").strip()
            web_link = sanitize_link(em['web_link'], em['account_email'])

            emails_list.append({
                "subject": subject[:28],
                "sender": sender_name[:24],
                "account": format_acc_label(em['account_email']),
                "link": web_link,
                "is_unread": "true" if em['is_read'] == 0 else "false"
            })

        print(json.dumps({
            "events": events_list,
            "emails": emails_list,
            "accounts": accounts_data,
            "total_unread": total_unread,
            "has_events": len(events_list) > 0,
            "has_emails": len(emails_list) > 0
        }))

    except Exception as e:
        print(json.dumps({
            "events": [],
            "emails": [],
            "accounts": [],
            "total_unread": 0,
            "error": str(e)[:24]
        }))

if __name__ == '__main__':
    main()
EOF

chmod +x "$SCRIPTS_DIR/gworkspace_eww.py"

# ----------------------------------------------------------------------
# 2. Eww Layout (eww.yuck)
# ----------------------------------------------------------------------
cat << 'EOF' > "$EWW_DIR/eww.yuck"
(defpoll time :interval "1s" "date '+%I:%M %p'")
(defpoll date :interval "1m" "date '+%A, %B %d'")
(defpoll workspace :interval "8s" "~/.config/eww/scripts/gworkspace_eww.py")

(defwidget sidebar_widget []
  (box :class "sidebar-container" :orientation "v" :space-evenly false :spacing 12
    
    ;; Header
    (box :class "sidebar-header" :orientation "h" :space-evenly false
      (box :class "header-text" :orientation "v" :space-evenly false :hexpand true
        (label :class "header-time" :halign "start" :text time)
        (label :class "header-date" :halign "start" :text date))
      (button :class "close-btn" :valign "start" :onclick "eww close sidebar" "󰅖"))

    (box :class "section-divider")

    ;; Accounts Overview Pills (Clickable directly to inbox)
    (box :class "accounts-bar" :orientation "h" :space-evenly false :spacing 6
      (for acc in "${workspace.accounts}"
        (eventbox :cursor "pointer" :onclick "~/.config/eww/scripts/open_url.sh '${acc.inbox_url}'"
          (box :class "account-pill" :orientation "h" :space-evenly false :spacing 6
            (label :class "account-name" :text "${acc.short}")
            (label :class "account-unread-badge ${acc.unread > 0 ? 'unread-active' : ''}" :text "${acc.unread}")))))

    ;; Calendar Section
    (box :class "section-box" :orientation "v" :space-evenly false :spacing 6
      (box :class "section-title-box" :orientation "h" :space-evenly false :spacing 8
        (label :class "section-icon violet-icon" :text "󰃭")
        (label :class "section-title" :text "CALENDAR"))
      
      (box :orientation "v" :space-evenly false :spacing 6 :visible "${workspace.has_events}"
        (for ev in "${workspace.events}"
          (eventbox :cursor "pointer" :onclick "~/.config/eww/scripts/open_url.sh '${ev.link}'"
            (box :class "item-card ${ev.urgent == 'true' ? 'card-urgent' : ''}" :orientation "v" :space-evenly false :spacing 4
              (box :orientation "h" :space-evenly false :spacing 8
                (label :class "time-badge" :text "${ev.time}")
                (label :class "item-title" :hexpand true :limit-width 22 :text "${ev.summary}"))
              (box :orientation "h" :space-evenly false :spacing 6
                (label :class "account-tag" :text "${ev.account}"))))))

      (box :class "empty-state" :visible "${!workspace.has_events}"
        (label :text "No upcoming meetings scheduled")))

    ;; Gmail Section
    (box :class "section-box" :orientation "v" :space-evenly false :spacing 6
      (box :class "section-title-box" :orientation "h" :space-evenly false :spacing 8
        (label :class "section-icon cyan-icon" :text "󰇮")
        (label :class "section-title" :text "GMAIL")
        (box :hexpand true)
        (label :class "total-unread-badge" :text "${workspace.total_unread} unread"))
      
      (box :orientation "v" :space-evenly false :spacing 6 :visible "${workspace.has_emails}"
        (for em in "${workspace.emails}"
          (eventbox :cursor "pointer" :onclick "~/.config/eww/scripts/open_url.sh '${em.link}'"
            (box :class "item-card ${em.is_unread == 'true' ? 'mail-unread-card' : ''}" :orientation "v" :space-evenly false :spacing 4
              (box :orientation "h" :space-evenly false :spacing 8
                (label :class "account-tag" :text "${em.account}")
                (label :class "item-title" :halign "start" :hexpand true :limit-width 22 :text "${em.subject}"))
              (label :class "item-sub" :halign "start" :limit-width 30 :text "${em.sender}")))))

      (box :class "empty-state" :visible "${!workspace.has_emails}"
        (label :text "Inbox zero")))

    (box :class "section-divider")

    ;; Quick Actions
    (box :class "actions-row" :orientation "h" :space-evenly true :spacing 8
      (button :class "action-btn" 
              :onclick "bash -c 'python3 /home/hime/.local/share/gworkspace/src/cli.py sync-once && eww reload'" 
              "󰑐 Sync")
      (button :class "action-btn" 
              :onclick "bash -c 'python3 /home/hime/.local/share/gworkspace/src/cli.py compose'" 
              "󰛓 Compose")
      (button :class "action-btn" 
              :onclick "bash -c 'eww close sidebar && python3 /home/hime/.local/share/gworkspace/src/cli.py menu'" 
              "󰍜 Menu"))))

(defwindow sidebar
  :monitor 0
  :geometry (geometry :x "14px"
                      :y "46px"
                      :width "340px"
                      :anchor "top right")
  :stacking "overlay"
  :exclusive false
  :focusable false
  :namespace "eww-sidebar"
  (sidebar_widget))
EOF

# ----------------------------------------------------------------------
# 3. Eww SCSS Styling
# ----------------------------------------------------------------------
cat << 'EOF' > "$EWW_DIR/eww.scss"
$fg-main:        #e0e2f5;
$fg-muted:       #8a8fad;

$cyan:           #48d0e0;
$violet:         #8a5cf6;
$rose:           #ec4899;

window {
  background-color: transparent;
}

* {
  all: unset;
  font-family: "JetBrainsMono Nerd Font", sans-serif;
}

.sidebar-container {
  background-color: rgba(12, 14, 25, 0.55);
  border: 1px solid rgba(138, 92, 246, 0.3);
  border-radius: 20px;
  padding: 18px;
  box-shadow: 0 16px 36px rgba(0, 0, 0, 0.45);
}

.sidebar-header {
  margin-bottom: 2px;
}

.header-time {
  font-size: 26px;
  font-weight: 800;
  color: $fg-main;
}

.header-date {
  font-size: 12px;
  font-weight: 500;
  color: $fg-muted;
  margin-top: 2px;
}

.close-btn {
  font-size: 15px;
  color: $fg-muted;
  padding: 6px 10px;
  border-radius: 10px;
  transition: all 0.2s ease;
}

.close-btn:hover {
  background-color: rgba(236, 72, 153, 0.2);
  color: $rose;
}

.section-divider {
  min-height: 1px;
  background-color: rgba(255, 255, 255, 0.08);
  margin: 2px 0;
}

/* Account Overview Bar */
.accounts-bar {
  margin: 2px 0 4px 0;
}

.account-pill {
  background-color: rgba(22, 24, 42, 0.55);
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 8px;
  padding: 4px 8px;
}

.account-pill:hover {
  border-color: $violet;
}

.account-name {
  font-size: 11px;
  font-weight: 600;
  color: $fg-main;
}

.account-unread-badge {
  font-size: 10px;
  font-weight: 700;
  color: $fg-muted;
  background-color: rgba(255, 255, 255, 0.06);
  padding: 1px 5px;
  border-radius: 6px;
}

.account-unread-badge.unread-active {
  color: $cyan;
  background-color: rgba(72, 208, 224, 0.18);
}

/* Section Titles */
.section-icon {
  font-size: 14px;
}

.violet-icon {
  color: $violet;
}

.cyan-icon {
  color: $cyan;
}

.section-title {
  font-size: 11px;
  font-weight: 700;
  letter-spacing: 1px;
  color: $fg-muted;
}

.total-unread-badge {
  font-size: 10px;
  font-weight: 700;
  color: $cyan;
  background-color: rgba(72, 208, 224, 0.14);
  border: 1px solid rgba(72, 208, 224, 0.35);
  padding: 2px 8px;
  border-radius: 12px;
}

/* Cards */
.item-card {
  background-color: rgba(22, 24, 42, 0.42);
  border: 1px solid rgba(255, 255, 255, 0.07);
  border-radius: 12px;
  padding: 9px 12px;
  transition: all 0.2s ease;
}

.item-card:hover {
  background-color: rgba(30, 32, 56, 0.65);
  border-color: rgba(138, 92, 246, 0.45);
}

.mail-unread-card {
  border-left: 3px solid $cyan;
}

.card-urgent {
  border: 1px solid rgba(236, 72, 153, 0.6);
  background-color: rgba(236, 72, 153, 0.15);
}

.time-badge {
  font-size: 10px;
  font-weight: 700;
  background-color: rgba(72, 208, 224, 0.16);
  color: $cyan;
  border: 1px solid rgba(72, 208, 224, 0.3);
  padding: 2px 6px;
  border-radius: 6px;
}

.account-tag {
  font-size: 9px;
  font-weight: 600;
  background-color: rgba(138, 92, 246, 0.18);
  color: $violet;
  border: 1px solid rgba(138, 92, 246, 0.3);
  padding: 1px 5px;
  border-radius: 4px;
}

.item-title {
  font-size: 12px;
  font-weight: 600;
  color: $fg-main;
}

.item-sub {
  font-size: 10px;
  color: $fg-muted;
}

.empty-state {
  padding: 8px 12px;
  font-size: 11px;
  color: $fg-muted;
  font-style: italic;
}

/* Actions */
.actions-row {
  margin-top: 2px;
}

.action-btn {
  font-size: 11px;
  font-weight: 600;
  background-color: rgba(22, 24, 42, 0.5);
  color: $fg-main;
  border: 1px solid rgba(255, 255, 255, 0.08);
  border-radius: 10px;
  padding: 8px 4px;
  transition: all 0.2s ease;
}

.action-btn:hover {
  background-color: rgba(138, 92, 246, 0.45);
  border-color: $violet;
  color: #ffffff;
}
EOF

# ----------------------------------------------------------------------
# 4. Reload Eww
# ----------------------------------------------------------------------
if command -v eww &>/dev/null; then
    eww reload || true
fi

echo "==> Done. Multi-account overview and multi-mail cards deployed."