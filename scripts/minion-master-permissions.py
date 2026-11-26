#!/usr/bin/env python3
"""Add (or remove) Claude Code permission allow rules for a Minion master session.

In a master session (or a session that holds grants) the agent runs minion
operations on other Workers all the time; Claude Code asks, or its auto-mode
check blocks, each one. This script adds allow rules for exactly the minion
operations such a session needs and for the minion-control helpers.

These rules WIDEN what the agent may run without asking (including
`minion send_text ... --force`). Use them in a master session only.

Standard library only. Exit status: 0 ok (or nothing to change), 1 error,
2 usage, 3 refused (this session has no reach of its own).
"""

import argparse
import datetime
import json
import os
import shutil
import subprocess
import sys
import tempfile

MINION_OPS = [
    "workers_list",
    "sessions_list",
    "session_snapshot",
    "session_capture",
    "send_text",
    "send_keys",
    "answer",
    "set_task",
    "pipe_read",
    "pipe_wait",
    "pipe_send",
]
HELPERS = [
    "minion-ctl-detect",
    "minion-ctl-whoami",
    "minion-ctl-reach",
    "minion-ctl-peek",
    "minion-ctl-inbox",
    "minion-ctl-send-prompt",
    "minion-ctl-send-reply",
]
# Exact forms too, so a helper called without arguments matches as well.
BARE = ["minion-ctl-detect", "minion-ctl-whoami", "minion-ctl-reach", "minion-ctl-inbox"]


def rules():
    out = ["Bash(minion %s *)" % op for op in MINION_OPS]
    out += ["Bash(%s *)" % h for h in HELPERS]
    out += ["Bash(%s)" % h for h in BARE]
    return out


def settings_path(scope):
    if scope == "user":
        return os.path.join(os.path.expanduser("~"), ".claude", "settings.json")
    return os.path.join(os.getcwd(), ".claude", "settings.local.json")


def detect():
    """Same detection as the SessionStart hook: bin/minion-ctl-detect."""
    here = os.path.dirname(os.path.abspath(__file__))
    det = os.path.join(here, "..", "bin", "minion-ctl-detect")
    try:
        res = subprocess.run([det], capture_output=True, text=True, timeout=15)
    except (OSError, subprocess.SubprocessError) as exc:
        return {"error": str(exc)}
    info = {}
    for line in res.stdout.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            info[k] = v
    return info


def load(path):
    if not os.path.exists(path):
        return {}, False
    with open(path, "r", encoding="utf-8") as fh:
        text = fh.read()
    if not text.strip():
        return {}, True
    data = json.loads(text)
    if not isinstance(data, dict):
        raise ValueError("%s: top level is not a JSON object" % path)
    return data, True


def write_atomic(path, data):
    d = os.path.dirname(path)
    os.makedirs(d, exist_ok=True)
    fd, tmp = tempfile.mkstemp(prefix=".settings-", dir=d)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2)
            fh.write("\n")
        if os.path.exists(path):
            shutil.copymode(path, tmp)
        os.replace(tmp, path)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def main(argv=None):
    ap = argparse.ArgumentParser(
        prog="minion-master-permissions.py",
        description="Add Claude Code allow rules for the minion operations a Minion master "
        "session needs (and the minion-control helpers), or remove exactly those rules. "
        "The rules widen what the agent may run without asking: master sessions only.",
    )
    ap.add_argument("--scope", choices=["user", "project"], default="project",
                    help="project (default): .claude/settings.local.json of the current directory; "
                    "user: ~/.claude/settings.json")
    ap.add_argument("--dry-run", action="store_true", help="print what would change, write nothing")
    ap.add_argument("--remove", action="store_true", help="remove exactly the rules this script adds")
    ap.add_argument("--force-setup", action="store_true",
                    help="skip the check that this session is a master session or holds grants "
                    "(for setting up outside the session)")
    ap.add_argument("--list", action="store_true", help="print the rules and exit")
    args = ap.parse_args(argv)

    mine = rules()
    if args.list:
        print("\n".join(mine))
        return 0

    if not args.remove and not args.force_setup:
        info = detect()
        if info.get("reach") != "yes":
            print("refused: this session is not a Minion master session and holds no grants "
                  "(minion-ctl-detect: reach=%s). These rules are for master sessions only; "
                  "use --force-setup to set them up from outside the session."
                  % info.get("reach", "unknown"), file=sys.stderr)
            return 3

    path = settings_path(args.scope)
    try:
        data, existed = load(path)
    except (ValueError, json.JSONDecodeError) as exc:
        print("error: cannot read %s: %s (fix it first; nothing changed)" % (path, exc), file=sys.stderr)
        return 1
    perms = data.get("permissions", {})
    if not isinstance(perms, dict):
        print("error: %s: permissions is not an object; nothing changed" % path, file=sys.stderr)
        return 1
    allow = perms.get("allow", [])
    if not isinstance(allow, list):
        print("error: %s: permissions.allow is not a list; nothing changed" % path, file=sys.stderr)
        return 1

    if args.remove:
        changed = [r for r in allow if r in mine]
        new_allow = [r for r in allow if r not in mine]
        verb = "remove"
    else:
        changed = [r for r in mine if r not in allow]
        new_allow = allow + changed
        verb = "add"

    if not changed:
        print("%s: nothing to change (%s)" % (path, "none of the rules present" if args.remove
                                              else "all %d rules already present" % len(mine)))
        return 0

    print("%s %s %d rule(s) %s permissions.allow:" % (
        "would" if args.dry_run else "will", verb, len(changed),
        "from" if args.remove else "to"))
    print("  file: %s" % path)
    for r in changed:
        print("  %s %s" % ("-" if args.remove else "+", r))
    if args.dry_run:
        print("dry run: nothing written")
        return 0

    if existed:
        stamp = datetime.datetime.now().strftime("%Y%m%d-%H%M%S")
        backup = "%s.bak-%s" % (path, stamp)
        n = 1
        while os.path.exists(backup):
            n += 1
            backup = "%s.bak-%s-%d" % (path, stamp, n)
        shutil.copy2(path, backup)
        print("  backup: %s" % backup)
    if args.remove and not new_allow:
        perms.pop("allow", None)
    else:
        perms["allow"] = new_allow
    if perms:
        data["permissions"] = perms
    else:
        data.pop("permissions", None)
    write_atomic(path, data)
    print("done: %s %d rule(s)." % ("removed" if args.remove else "added", len(changed)))
    if not args.remove:
        print("Undo: minion-master-permissions.py --remove --scope %s" % args.scope)
    return 0


if __name__ == "__main__":
    sys.exit(main())
