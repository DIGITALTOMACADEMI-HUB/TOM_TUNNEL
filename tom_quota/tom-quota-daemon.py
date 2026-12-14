#!/usr/bin/env python3
"""
TOM Tunnel Quota Daemon
Measures SSH/Dropbear session traffic every 2s, enforces quotas and login limits.
Persists counters across reboots.
"""
import os
import sys
import time
import json
import subprocess
import signal
import logging
from pathlib import Path
from collections import defaultdict

# Config
DB_DIR = Path("/etc/tom_tunnel/ssh_db")
USAGE_DIR = Path("/var/lib/tom-quota")
USAGE_FILE = USAGE_DIR / "usage.json"
STATE_FILE = USAGE_DIR / "state.json"  # previous bytes per socket
LOG_FILE = "/var/log/tom-quota.log"
INTERVAL = 2

logging.basicConfig(
    filename=LOG_FILE,
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s"
)
log = logging.getLogger("tom-quota")

DB_DIR.mkdir(parents=True, exist_ok=True)
USAGE_DIR.mkdir(parents=True, exist_ok=True)

def load_json(path, default=None):
    if default is None:
        default = {}
    try:
        if path.exists():
            with open(path, "r") as f:
                return json.load(f)
    except Exception as e:
        log.warning(f"Failed to load {path}: {e}")
    return default

def save_json_atomic(path, data):
    tmp = path.with_suffix(".tmp")
    try:
        with open(tmp, "w") as f:
            json.dump(data, f)
            f.flush()
            os.fsync(f.fileno())
        tmp.rename(path)
    except Exception as e:
        log.error(f"Failed to save {path}: {e}")

def get_tunnel_users():
    """Return dict of username -> {quota_bytes, max_login, created} for tunnel accounts (uid>=1000, shell=/bin/false)"""
    users = {}
    try:
        with open("/etc/passwd") as f:
            for line in f:
                parts = line.strip().split(":")
                if len(parts) < 7:
                    continue
                user, _, uid, _, _, _, shell = parts[:7]
                try:
                    uid = int(uid)
                except ValueError:
                    continue
                if uid >= 1000 and shell == "/bin/false" and user != "nobody":
                    conf_path = DB_DIR / f"{user}.conf"
                    conf = {}
                    if conf_path.exists():
                        try:
                            with open(conf_path) as cf:
                                for cline in cf:
                                    if "=" in cline:
                                        k, v = cline.strip().split("=", 1)
                                        conf[k] = v
                        except Exception:
                            pass
                    quota_gb = float(conf.get("quota_gb", "0") or "0")
                    max_login = int(conf.get("max_login", "0") or "0")
                    users[user] = {
                        "quota_bytes": int(quota_gb * 1024**3) if quota_gb > 0 else 0,
                        "max_login": max_login,
                        "created": conf.get("created", ""),
                        "locked": is_locked(user)
                    }
    except Exception as e:
        log.error(f"Error reading users: {e}")
    return users

def is_locked(user):
    try:
        out = subprocess.check_output(["passwd", "-S", user], text=True, stderr=subprocess.DEVNULL)
        return out.split()[1] == "L"
    except Exception:
        return False

def is_expired(user):
    try:
        out = subprocess.check_output(["chage", "-l", user], text=True, stderr=subprocess.DEVNULL)
        for line in out.splitlines():
            if "Account expires" in line:
                exp = line.split(":", 1)[1].strip()
                if exp == "never" or exp == "never":
                    return False
                # Parse date, locale neutral
                try:
                    exp_ts = time.mktime(time.strptime(exp, "%b %d, %Y"))
                    return time.time() > exp_ts
                except Exception:
                    # Fallback
                    return False
        return False
    except Exception:
        return False

def get_sessions():
    """Return list of dicts: {pid, user, ip, local_port, bytes_acked, bytes_received, inode or key}"""
    sessions = []
    # Use ss -tinp for TCP sockets of sshd/dropbear
    try:
        ss_out = subprocess.check_output(["ss", "-tinp"], text=True, stderr=subprocess.DEVNULL)
    except Exception as e:
        log.warning(f"ss failed: {e}")
        return sessions

    # Parse ss output. Format is complex; we look for lines with sshd or dropbear
    lines = ss_out.splitlines()
    current = None
    for line in lines:
        if line.startswith("ESTAB") or line.startswith("SYN-SENT") or "sshd" in line or "dropbear" in line:
            # Better parse with -p for process
            pass
    # Re-run with better parsing using ss -tnp and then -i for info, but for simplicity use combined
    # Practical approach: use ss -tinp and extract
    # Example line: ESTAB 0 0 127.0.0.1:22 1.2.3.4:54321 users:(("sshd",pid=1234,fd=3))
    # Then next lines may have bytes_acked:xxx bytes_received:yyy

    # Simpler reliable way: get processes first
    try:
        ps_out = subprocess.check_output(["ps", "-eo", "pid,user,comm,args"], text=True)
    except Exception:
        ps_out = ""

    pid_to_user = {}
    for pline in ps_out.splitlines()[1:]:
        parts = pline.split(None, 3)
        if len(parts) >= 3:
            try:
                pid = int(parts[0])
                user = parts[1]
                comm = parts[2]
                if "sshd" in comm or "dropbear" in comm:
                    pid_to_user[pid] = user
            except Exception:
                continue

    # For Dropbear, override with log if available (auth succeeded)
    # Check recent journal or auth.log for dropbear
    try:
        # journalctl -u dropbear or grep auth.log
        log_out = ""
        if Path("/var/log/auth.log").exists():
            log_out = subprocess.check_output(["grep", "-i", "dropbear.*auth succeeded", "/var/log/auth.log"], text=True, stderr=subprocess.DEVNULL)
        elif Path("/var/log/secure").exists():
            log_out = subprocess.check_output(["grep", "-i", "dropbear.*Password auth succeeded", "/var/log/secure"], text=True, stderr=subprocess.DEVNULL)
        for lline in log_out.splitlines()[-100:]:  # recent
            # Typical: dropbear[1234]: auth succeeded for 'user' from 1.2.3.4
            if "dropbear[" in lline and "succeeded" in lline.lower():
                try:
                    pid_str = lline.split("dropbear[")[1].split("]")[0]
                    pid = int(pid_str)
                    if "for '" in lline:
                        user = lline.split("for '")[1].split("'")[0]
                        pid_to_user[pid] = user
                except Exception:
                    pass
    except Exception:
        pass

    # Now parse ss -tinp for sockets belonging to these PIDs
    try:
        ss_full = subprocess.check_output(["ss", "-tinp"], text=True, stderr=subprocess.DEVNULL)
    except Exception:
        return sessions

    # Parse multi-line
    socket_info = {}
    current_socket = None
    for line in ss_full.splitlines():
        if "users:((\"sshd\"" in line or "users:((\"dropbear\"" in line or "sshd" in line or "dropbear" in line:
            # Extract pid
            if "pid=" in line:
                try:
                    pid = int(line.split("pid=")[1].split(",")[0])
                    # Extract local and remote
                    # Rough: look for ip:port
                    parts = line.split()
                    local = ""
                    remote = ""
                    for p in parts:
                        if ":" in p and not p.startswith("users:"):
                            if not local:
                                local = p
                            else:
                                remote = p
                                break
                    current_socket = {
                        "pid": pid,
                        "user": pid_to_user.get(pid, "unknown"),
                        "local": local,
                        "remote": remote,
                        "bytes_acked": 0,
                        "bytes_received": 0
                    }
                    socket_info[id(current_socket)] = current_socket  # temp
                except Exception:
                    current_socket = None
        elif current_socket and ("bytes_acked:" in line or "bytes_received:" in line):
            for item in line.split():
                if item.startswith("bytes_acked:"):
                    try:
                        current_socket["bytes_acked"] = int(item.split(":")[1])
                    except Exception:
                        pass
                elif item.startswith("bytes_received:"):
                    try:
                        current_socket["bytes_received"] = int(item.split(":")[1])
                    except Exception:
                        pass
            sessions.append(current_socket)
            current_socket = None

    # Fallback if parsing incomplete: at least count sessions by process
    if not sessions:
        for pid, user in pid_to_user.items():
            if user != "unknown" and user in get_tunnel_users():  # rough
                sessions.append({
                    "pid": pid,
                    "user": user,
                    "local": "127.0.0.1:?",
                    "remote": "127.0.0.1:?",
                    "bytes_acked": 0,
                    "bytes_received": 0,
                    "key": f"{pid}"
                })
    return sessions

def kill_user_sessions(user):
    try:
        subprocess.run(["pkill", "-u", user], stderr=subprocess.DEVNULL)
        # Also kill specific PIDs if needed
        log.info(f"Killed all sessions for {user}")
    except Exception as e:
        log.error(f"Failed to kill sessions for {user}: {e}")

def lock_account(user):
    try:
        subprocess.run(["usermod", "-L", user], stderr=subprocess.DEVNULL)
        log.info(f"Locked account {user}")
    except Exception as e:
        log.error(f"Failed to lock {user}: {e}")

def main_loop():
    log.info("TOM Quota daemon started")
    usage = load_json(USAGE_FILE, {})
    prev_bytes = load_json(STATE_FILE, {})  # key: socket_key -> (acked, recv)

    while True:
        try:
            users = get_tunnel_users()
            sessions = get_sessions()

            # Group sessions by user
            user_sessions = defaultdict(list)
            for s in sessions:
                u = s.get("user")
                if u and u in users:
                    user_sessions[u].append(s)

            current_bytes = {}
            deltas = defaultdict(int)

            for s in sessions:
                key = f"{s.get('pid')}:{s.get('local')}:{s.get('remote')}"
                acked = s.get("bytes_acked", 0)
                recv = s.get("bytes_received", 0)
                total = acked + recv
                current_bytes[key] = (acked, recv)
                prev = prev_bytes.get(key, (0, 0))
                delta = max(0, (acked - prev[0]) + (recv - prev[1]))
                if delta > 0 and s.get("user") in users:
                    deltas[s["user"]] += delta

            # Update usage
            for user, delta in deltas.items():
                usage[user] = usage.get(user, 0) + delta
                log.debug(f"{user} +{delta} bytes, total {usage[user]}")

            # Enforce
            for user, info in users.items():
                used = usage.get(user, 0)
                quota = info["quota_bytes"]
                max_log = info["max_login"]
                sess_list = user_sessions.get(user, [])
                n_sess = len(sess_list)

                # Expired
                if is_expired(user):
                    if not info["locked"]:
                        lock_account(user)
                        kill_user_sessions(user)
                        log.info(f"Expired and locked {user}")
                    continue

                # Quota exceeded
                if quota > 0 and used >= quota:
                    if not info["locked"]:
                        lock_account(user)
                        kill_user_sessions(user)
                        log.info(f"Quota exceeded for {user} ({used}/{quota})")
                    continue

                # Login limit
                if max_log > 0 and n_sess > max_log:
                    # Kill newest (highest PID first)
                    excess = sorted(sess_list, key=lambda x: x.get("pid", 0), reverse=True)[:n_sess - max_log]
                    for ex in excess:
                        try:
                            os.kill(ex["pid"], signal.SIGKILL)
                            log.info(f"Killed excess session PID {ex['pid']} for {user}")
                        except Exception:
                            pass

            # Persist
            save_json_atomic(USAGE_FILE, usage)
            save_json_atomic(STATE_FILE, current_bytes)

        except Exception as e:
            log.error(f"Loop error: {e}")

        time.sleep(INTERVAL)

if __name__ == "__main__":
    try:
        main_loop()
    except KeyboardInterrupt:
        log.info("Daemon stopped")
        sys.exit(0)
