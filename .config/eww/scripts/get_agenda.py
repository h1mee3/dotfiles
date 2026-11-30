#!/usr/bin/env python3
import os
import json
import imaplib
import email
from email.header import decode_header
import urllib.request
import re
from datetime import datetime, timezone, timedelta

CONFIG_PATH = os.path.expanduser("~/.config/eww/agenda_config.json")

def decode_mime(header_val):
    if not header_val:
        return ""
    decoded_parts = decode_header(header_val)
    text = ""
    for part, enc in decoded_parts:
        if isinstance(part, bytes):
            text += part.decode(enc or "utf-8", errors="ignore")
        else:
            text += str(part)
    return text

def fetch_mail(conf):
    if not conf.get("enabled", False):
        return {"count": 0, "latest": "Mail disabled in config", "sender": "Local"}
    try:
        mail = imaplib.IMAP4_SSL(conf["imap_server"], conf.get("port", 993), timeout=5)
        mail.login(conf["user"], conf["password"])
        mail.select("INBOX")
        
        status, messages = mail.search(None, "UNSEEN")
        if status != "OK":
            return {"count": 0, "latest": "None", "sender": ""}
        
        msg_ids = messages[0].split()
        count = len(msg_ids)
        if count == 0:
            return {"count": 0, "latest": "Inbox zero", "sender": ""}
        
        # Get latest unread message header
        status, data = mail.fetch(msg_ids[-1], "(BODY[HEADER.FIELDS (SUBJECT FROM)])")
        raw_email = data[0][1].decode("utf-8", errors="ignore")
        msg = email.message_from_string(raw_email)
        
        sender = decode_mime(msg.get("From", "Unknown")).split("<")[0].strip("\"' ")
        subject = decode_mime(msg.get("Subject", "(No Subject)")).strip()
        
        mail.close()
        mail.logout()
        return {"count": count, "latest": subject[:32], "sender": sender[:18]}
    except Exception as e:
        return {"count": "!", "latest": "Connection error", "sender": "IMAP"}

def fetch_calendar(conf):
    if not conf.get("enabled", False) or not conf.get("ics_url_or_path"):
        return {"title": "No upcoming meetings", "time": "Free today", "urgent": "false"}
    
    raw_ics = ""
    target = conf["ics_url_or_path"]
    try:
        if target.startswith("http://") or target.startswith("https://"):
            req = urllib.request.Request(target, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=5) as response:
                raw_ics = response.read().decode("utf-8", errors="ignore")
        else:
            with open(os.path.expanduser(target), "r", encoding="utf-8") as f:
                raw_ics = f.read()

        # Parse basic VEVENT objects
        events = []
        raw_events = re.findall(r"BEGIN:VEVENT(.*?)END:VEVENT", raw_ics, re.DOTALL)
        now = datetime.now()

        for ev in raw_events:
            summary = re.search(r"SUMMARY:(.*)", ev)
            dtstart = re.search(r"DTSTART(?:;[^:]+)?:(\d{8}T\d{6}Z?)", ev)
            
            if summary and dtstart:
                title = summary.group(1).strip()
                t_str = dtstart.group(1).strip()
                try:
                    if t_str.endswith("Z"):
                        dt = datetime.strptime(t_str, "%Y%m%dT%H%M%SZ").replace(tzinfo=timezone.utc).astimezone()
                        dt = dt.replace(tzinfo=None)
                    else:
                        dt = datetime.strptime(t_str, "%Y%m%dT%H%M%S")
                    
                    if dt >= (now - timedelta(minutes=15)):
                        events.append((dt, title))
                except Exception:
                    continue
        
        if not events:
            return {"title": "No pending meetings", "time": "Clear schedule", "urgent": "false"}
        
        events.sort(key=lambda x: x[0])
        next_dt, next_title = events[0]
        
        diff_minutes = (next_dt - now).total_seconds() / 60
        urgent = "true" if 0 <= diff_minutes <= 15 else "false"
        
        if next_dt.date() == now.date():
            time_label = next_dt.strftime("%H:%M")
        else:
            time_label = next_dt.strftime("%b %d %H:%M")
            
        return {"title": next_title[:28], "time": time_label, "urgent": urgent}
    except Exception:
        return {"title": "Calendar sync failed", "time": "--:--", "urgent": "false"}

def main():
    conf = {}
    if os.path.exists(CONFIG_PATH):
        try:
            with open(CONFIG_PATH, "r") as f:
                conf = json.load(f)
        except Exception:
            pass
    
    mail_info = fetch_mail(conf.get("email", {}))
    cal_info = fetch_calendar(conf.get("calendar", {}))
    
    payload = {
        "mail_count": mail_info["count"],
        "mail_latest": mail_info["latest"],
        "mail_sender": mail_info["sender"],
        "meeting_title": cal_info["title"],
        "meeting_time": cal_info["time"],
        "meeting_urgent": cal_info["urgent"]
    }
    print(json.dumps(payload))

if __name__ == "__main__":
    main()
