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
