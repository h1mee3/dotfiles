#!/usr/bin/env python3
"""
Noctalia Solaar Bridge:
Bridges Solaar-reported Logitech mouse battery status into Noctalia via a UPower D-Bus proxy.
Exposes a synthetic UPower device at /org/freedesktop/UPower/devices/mouse_solaar so Noctalia's
Control Center displays the mouse under 'Dispositivos conectados' (Peripherals).
"""

import os
import sys
import time
import socket
import struct
import select
import threading
import logging
from gi.repository import Gio, GLib

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")
logger = logging.getLogger("noctalia-solaar-bridge")

PROX_PATH = "/org/freedesktop/UPower/devices/mouse_solaar"
REAL_SYSBUS = "/run/dbus/system_bus_socket"
UID = os.getuid()
PROXY_SOCK = f"/run/user/{UID}/noctalia-system-bus.sock"

# Shared mouse state
state_lock = threading.Lock()
mouse_state = {
    "name": "PRO X Wireless",
    "serial": "8EDF9A6F",
    "vendor": "Logitech",
    "percentage": 50.0,
    "state": 2,  # 1: charging, 2: discharging, 4: fully charged
    "online": True,
    "last_update": int(time.time()),
}

connected_clients = set()
clients_lock = threading.Lock()
global_signal_serial = 1000000

def query_solaar_mouse():
    """Queries solaar / logitech_receiver directly to fetch the mouse battery."""
    try:
        from solaar import cli
        for d in cli._receivers_and_devices():
            for sub in d:
                kind = str(getattr(sub, "kind", "")).lower()
                name = getattr(sub, "name", "")
                if "mouse" in kind or "pro x" in name.lower():
                    batt = sub.battery()
                    if batt is not None and getattr(batt, "level", None) is not None:
                        status_str = str(getattr(batt, "status", "")).lower()
                        if "charg" in status_str and "discharg" not in status_str:
                            st = 1
                        elif "full" in status_str:
                            st = 4
                        else:
                            st = 2
                        return {
                            "name": name or "PRO X Wireless",
                            "serial": getattr(sub, "serial", "8EDF9A6F") or "8EDF9A6F",
                            "vendor": "Logitech",
                            "percentage": float(batt.level),
                            "state": st,
                            "online": True,
                            "last_update": int(time.time()),
                        }
                    else:
                        return {
                            "name": name or "PRO X Wireless",
                            "serial": getattr(sub, "serial", "8EDF9A6F") or "8EDF9A6F",
                            "vendor": "Logitech",
                            "percentage": mouse_state["percentage"],
                            "state": mouse_state["state"],
                            "online": True,
                            "last_update": int(time.time()),
                        }
    except Exception as e:
        logger.warning(f"Error querying solaar: {e}")
    return None

def background_battery_poller():
    """Polls mouse battery state every 30s and emits PropertiesChanged on change."""
    while True:
        try:
            info = query_solaar_mouse()
            if info:
                changed = False
                with state_lock:
                    if info["percentage"] != mouse_state["percentage"] or info["state"] != mouse_state["state"]:
                        changed = True
                    mouse_state.update(info)
                
                if changed:
                    logger.info(f"Mouse battery updated: {mouse_state['percentage']}% (state={mouse_state['state']})")
                    notify_clients_properties_changed()
        except Exception as e:
            logger.warning(f"Battery poller error: {e}")
        time.sleep(30)

def notify_clients_properties_changed():
    """Broadcasts org.freedesktop.DBus.Properties.PropertiesChanged to connected clients."""
    global global_signal_serial
    with state_lock:
        p = float(mouse_state["percentage"])
        s = int(mouse_state["state"])
    
    props = {
        "Percentage": GLib.Variant("d", p),
        "State": GLib.Variant("u", s),
        "UpdateTime": GLib.Variant("t", int(time.time())),
    }
    
    sig = Gio.DBusMessage.new_signal(
        PROX_PATH,
        "org.freedesktop.DBus.Properties",
        "PropertiesChanged"
    )
    sig.set_sender("org.freedesktop.UPower")
    sig.set_serial(global_signal_serial)
    global_signal_serial += 1
    sig.set_body(GLib.Variant("(sa{sv}as)", ("org.freedesktop.UPower.Device", props, [])))
    blob = sig.to_blob(Gio.DBusCapabilityFlags.UNIX_FD_PASSING)
    
    with clients_lock:
        to_remove = set()
        for sock in connected_clients:
            try:
                sock.sendall(blob)
            except Exception:
                to_remove.add(sock)
        connected_clients.difference_update(to_remove)

def get_mouse_props():
    with state_lock:
        p = float(mouse_state["percentage"])
        s = int(mouse_state["state"])
        name = str(mouse_state["name"])
        serial = str(mouse_state["serial"])
        vendor = str(mouse_state["vendor"])
        t = int(mouse_state["last_update"])

    icon = "battery-good-symbolic"
    if s == 1:
        icon = "battery-charging-symbolic"
    elif p <= 20:
        icon = "battery-caution-symbolic"
    elif p >= 90:
        icon = "battery-full-symbolic"

    return {
        "NativePath": GLib.Variant("s", "hidraw3"),
        "Vendor": GLib.Variant("s", vendor),
        "Model": GLib.Variant("s", name),
        "Serial": GLib.Variant("s", serial),
        "UpdateTime": GLib.Variant("t", t),
        "Type": GLib.Variant("u", 5),  # 5 = UP_DEVICE_KIND_MOUSE
        "PowerSupply": GLib.Variant("b", False),  # False = Peripheral (Dispositivos conectados)
        "HasHistory": GLib.Variant("b", False),
        "HasStatistics": GLib.Variant("b", False),
        "Online": GLib.Variant("b", False),
        "Energy": GLib.Variant("d", 0.0),
        "EnergyEmpty": GLib.Variant("d", 0.0),
        "EnergyFull": GLib.Variant("d", 0.0),
        "EnergyFullDesign": GLib.Variant("d", 0.0),
        "EnergyRate": GLib.Variant("d", 0.0),
        "Voltage": GLib.Variant("d", 0.0),
        "ChargeCycles": GLib.Variant("i", 0),
        "Luminosity": GLib.Variant("d", 0.0),
        "TimeToEmpty": GLib.Variant("x", 0),
        "TimeToFull": GLib.Variant("x", 0),
        "Percentage": GLib.Variant("d", p),
        "Temperature": GLib.Variant("d", 0.0),
        "IsPresent": GLib.Variant("b", True),
        "State": GLib.Variant("u", s),  # 1: charging, 2: discharging, 4: full
        "IsRechargeable": GLib.Variant("b", True),
        "Capacity": GLib.Variant("d", 100.0),
        "Technology": GLib.Variant("u", 1),  # Lithium-ion
        "WarningLevel": GLib.Variant("u", 1),  # None
        "BatteryLevel": GLib.Variant("u", 1),  # 1 = UP_DEVICE_LEVEL_NONE (uses percentage)
        "IconName": GLib.Variant("s", icon),
        "ChargeStartThreshold": GLib.Variant("u", 0),
        "ChargeEndThreshold": GLib.Variant("u", 0),
        "ChargeThresholdEnabled": GLib.Variant("b", False),
        "ChargeThresholdSupported": GLib.Variant("b", False),
        "ChargeThresholdSettingsSupported": GLib.Variant("u", 0),
        "VoltageMinDesign": GLib.Variant("d", 0.0),
        "VoltageMaxDesign": GLib.Variant("d", 0.0),
        "CapacityLevel": GLib.Variant("s", "Normal"),
    }

INTROSPECT_XML = """<!DOCTYPE node PUBLIC "-//freedesktop//DTD D-BUS Object Introspection 1.0//EN"
"http://www.freedesktop.org/standards/dbus/1.0/introspect.dtd">
<node>
  <interface name="org.freedesktop.DBus.Introspectable">
    <method name="Introspect">
      <arg name="data" direction="out" type="s"/>
    </method>
  </interface>
  <interface name="org.freedesktop.DBus.Properties">
    <method name="Get">
      <arg name="interface" direction="in" type="s"/>
      <arg name="property" direction="in" type="s"/>
      <arg name="value" direction="out" type="v"/>
    </method>
    <method name="GetAll">
      <arg name="interface" direction="in" type="s"/>
      <arg name="properties" direction="out" type="a{sv}"/>
    </method>
    <signal name="PropertiesChanged">
      <arg name="interface" type="s"/>
      <arg name="changed_properties" type="a{sv}"/>
      <arg name="invalidated_properties" type="as"/>
    </signal>
  </interface>
  <interface name="org.freedesktop.UPower.Device">
    <property name="NativePath" type="s" access="read"/>
    <property name="Vendor" type="s" access="read"/>
    <property name="Model" type="s" access="read"/>
    <property name="Serial" type="s" access="read"/>
    <property name="UpdateTime" type="t" access="read"/>
    <property name="Type" type="u" access="read"/>
    <property name="PowerSupply" type="b" access="read"/>
    <property name="HasHistory" type="b" access="read"/>
    <property name="HasStatistics" type="b" access="read"/>
    <property name="Online" type="b" access="read"/>
    <property name="Energy" type="d" access="read"/>
    <property name="EnergyEmpty" type="d" access="read"/>
    <property name="EnergyFull" type="d" access="read"/>
    <property name="EnergyFullDesign" type="d" access="read"/>
    <property name="EnergyRate" type="d" access="read"/>
    <property name="Voltage" type="d" access="read"/>
    <property name="ChargeCycles" type="i" access="read"/>
    <property name="Luminosity" type="d" access="read"/>
    <property name="TimeToEmpty" type="x" access="read"/>
    <property name="TimeToFull" type="x" access="read"/>
    <property name="Percentage" type="d" access="read"/>
    <property name="Temperature" type="d" access="read"/>
    <property name="IsPresent" type="b" access="read"/>
    <property name="State" type="u" access="read"/>
    <property name="IsRechargeable" type="b" access="read"/>
    <property name="Capacity" type="d" access="read"/>
    <property name="Technology" type="u" access="read"/>
    <property name="WarningLevel" type="u" access="read"/>
    <property name="BatteryLevel" type="u" access="read"/>
    <property name="IconName" type="s" access="read"/>
  </interface>
</node>"""

def try_pop_msg(buf):
    if len(buf) < 16:
        return None, None, buf
    body_len, serial, fields_len = struct.unpack("<III", buf[4:16])
    total = 16 + fields_len
    if total % 8 != 0:
        total += 8 - (total % 8)
    total += body_len
    if len(buf) < total:
        return None, None, buf
    raw = buf[:total]
    rem = buf[total:]
    try:
        msg = Gio.DBusMessage.new_from_blob(raw, Gio.DBusCapabilityFlags.UNIX_FD_PASSING)
    except Exception:
        msg = None
    return raw, msg, rem

def do_sasl_handshake(c_sock, s_sock):
    """Bidirectional SASL handshake supporting pipelined (sd-bus) and conversational (GDBus) clients."""
    c_buf = b""
    s_buf = b""
    c_leftover = b""
    s_leftover = b""
    client_sent_begin = False
    negotiate_fd = False
    server_done = False

    c_sock.setblocking(False)
    s_sock.setblocking(False)

    while True:
        if client_sent_begin and server_done:
            c_sock.setblocking(True)
            s_sock.setblocking(True)
            return True, c_leftover, s_leftover

        r, _, _ = select.select([c_sock, s_sock], [], [], 5.0)
        if not r:
            logger.warning("SASL select timed out")
            return False, b"", b""

        if c_sock in r:
            chunk = c_sock.recv(4096)
            if not chunk:
                return False, b"", b""
            if not client_sent_begin:
                c_buf += chunk
                if b"NEGOTIATE_UNIX_FD" in c_buf:
                    negotiate_fd = True
                if b"BEGIN\r\n" in c_buf:
                    idx = c_buf.find(b"BEGIN\r\n") + 7
                    s_sock.sendall(c_buf[:idx])
                    c_leftover = c_buf[idx:]
                    client_sent_begin = True
                else:
                    s_sock.sendall(c_buf)
                    c_buf = b""
            else:
                c_leftover += chunk

        if s_sock in r:
            chunk = s_sock.recv(4096)
            if not chunk:
                return False, b"", b""
            s_buf += chunk
            if (negotiate_fd and b"AGREE_UNIX_FD\r\n" in s_buf) or (not negotiate_fd and b"OK " in s_buf and b"\r\n" in s_buf[s_buf.find(b"OK "):]):
                if negotiate_fd:
                    end_idx = s_buf.find(b"AGREE_UNIX_FD\r\n") + 15
                else:
                    ok_idx = s_buf.find(b"OK ")
                    end_idx = s_buf.find(b"\r\n", ok_idx) + 2
                c_sock.sendall(s_buf[:end_idx])
                s_leftover = s_buf[end_idx:]
                s_buf = b""
                server_done = True
            else:
                c_sock.sendall(s_buf)
                s_buf = b""

def handle_client(conn):
    with clients_lock:
        connected_clients.add(conn)

    s_sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    try:
        s_sock.connect(REAL_SYSBUS)
    except Exception as e:
        logger.error(f"Failed to connect to real system bus: {e}")
        with clients_lock:
            connected_clients.discard(conn)
        conn.close()
        return

    ok, c_rem, s_rem = do_sasl_handshake(conn, s_sock)
    if not ok:
        s_sock.close()
        conn.close()
        with clients_lock:
            connected_clients.discard(conn)
        return

    enum_serials = set()
    next_synthetic_serial = 900000

    while True:
        try:
            # Process all incoming client messages
            while True:
                raw, msg, c_rem = try_pop_msg(c_rem)
                if raw is None:
                    break
                if msg and msg.get_message_type() == Gio.DBusMessageType.METHOD_CALL:
                    path = msg.get_path()
                    member = msg.get_member()
                    dest = msg.get_destination()
                    if path == "/org/freedesktop/UPower" and member == "EnumerateDevices":
                        enum_serials.add(msg.get_serial())
                        s_sock.sendall(raw)
                        continue
                    elif path == PROX_PATH:
                        reply = Gio.DBusMessage.new_method_reply(msg)
                        reply.set_sender(dest or "org.freedesktop.UPower")
                        reply.set_destination(msg.get_sender())
                        reply.set_serial(next_synthetic_serial)
                        next_synthetic_serial += 1
                        if member == "GetAll":
                            props = get_mouse_props()
                            reply.set_body(GLib.Variant("(a{sv})", (props,)))
                        elif member == "Get":
                            args = msg.get_body().unpack() if msg.get_body() else ()
                            prop_name = args[1] if len(args) > 1 else ""
                            props = get_mouse_props()
                            val = props.get(prop_name, GLib.Variant("s", ""))
                            reply.set_body(GLib.Variant("(v)", (val,)))
                        elif member == "Introspect":
                            reply.set_body(GLib.Variant("(s)", (INTROSPECT_XML,)))
                        elif member == "Refresh":
                            reply.set_body(None)
                            threading.Thread(target=query_solaar_mouse, daemon=True).start()
                        blob = reply.to_blob(Gio.DBusCapabilityFlags.UNIX_FD_PASSING)
                        conn.sendall(blob)
                        continue
                s_sock.sendall(raw)

            # Process all incoming server messages
            while True:
                raw, msg, s_rem = try_pop_msg(s_rem)
                if raw is None:
                    break
                if msg and msg.get_message_type() == Gio.DBusMessageType.METHOD_RETURN:
                    r_serial = msg.get_reply_serial()
                    if r_serial in enum_serials:
                        enum_serials.remove(r_serial)
                        body = msg.get_body()
                        devs = list(body.unpack()[0]) if body else []
                        if PROX_PATH not in devs:
                            devs.append(PROX_PATH)
                        new_rep = Gio.DBusMessage.new()
                        new_rep.set_message_type(Gio.DBusMessageType.METHOD_RETURN)
                        new_rep.set_serial(msg.get_serial())
                        new_rep.set_reply_serial(r_serial)
                        new_rep.set_sender(msg.get_sender() or "org.freedesktop.UPower")
                        new_rep.set_destination(msg.get_destination())
                        new_rep.set_body(GLib.Variant("(ao)", (devs,)))
                        raw = new_rep.to_blob(Gio.DBusCapabilityFlags.UNIX_FD_PASSING)
                conn.sendall(raw)

            r, _, _ = select.select([conn, s_sock], [], [], 0.5)
            if not r:
                continue
            if conn in r:
                c = conn.recv(4096)
                if not c:
                    break
                c_rem += c
            if s_sock in r:
                s = s_sock.recv(4096)
                if not s:
                    break
                s_rem += s
        except Exception as e:
            break

    with clients_lock:
        connected_clients.discard(conn)
    s_sock.close()
    conn.close()

def main():
    if os.path.exists(PROXY_SOCK):
        try:
            os.unlink(PROXY_SOCK)
        except OSError:
            pass

    # Initial battery read
    initial_info = query_solaar_mouse()
    if initial_info:
        with state_lock:
            mouse_state.update(initial_info)
        logger.info(f"Initial mouse battery: {mouse_state['percentage']}% ({mouse_state['name']})")

    # Start poller thread
    t = threading.Thread(target=background_battery_poller, daemon=True)
    t.start()

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(PROXY_SOCK)
    srv.listen(32)
    os.chmod(PROXY_SOCK, 0o600)
    logger.info(f"Noctalia Solaar Bridge listening on {PROXY_SOCK}")

    try:
        while True:
            conn, _ = srv.accept()
            t_client = threading.Thread(target=handle_client, args=(conn,), daemon=True)
            t_client.start()
    except KeyboardInterrupt:
        pass
    finally:
        srv.close()
        if os.path.exists(PROXY_SOCK):
            os.unlink(PROXY_SOCK)

if __name__ == "__main__":
    main()
