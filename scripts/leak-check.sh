#!/usr/bin/env bash
# Prüft den tatsächlichen Index oder die Commit-Nachricht. Keine Treffer ausgeben.
set -eu
exec python3 - "$0" "$@" <<'PY'
import os
from pathlib import Path
import subprocess
import sys

root = Path(sys.argv[1]).resolve().parents[1]
env = dict(os.environ, GIT_NO_LAZY_FETCH="1", GIT_TERMINAL_PROMPT="0", LC_ALL="C")
patterns = [
    r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    r"ghp_[A-Za-z0-9]{20,}",
    r"github_pat_[A-Za-z0-9_]{20,}",
    r"eyJ[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{10,}",
    r"[Pp]ass(wor[dt]|wd)[[:space:]]*[:=][[:space:]]*[^[:space:]<]",
    r"[Tt]oken[[:space:]]*[:=][[:space:]]*[A-Za-z0-9]{16,}",
    r"[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}",
    r"[T]unnelSecret",
    r"[c]redentials-file",
]


def git(*args):
    return subprocess.run(["git", "--no-optional-locks", *args], cwd=root,
                          env=env, capture_output=True, check=True).stdout


def scan(data):
    if b"\0" in data:
        raise ValueError
    data.decode("utf-8")
    found = False
    for command in checks:
        result = subprocess.run(command, input=data, env=env, capture_output=True)
        if result.returncode not in (0, 1):
            raise ValueError
        found |= result.returncode == 0
    return found


def staged():
    paths = git("diff", "--cached", "--no-ext-diff", "--no-renames",
                "--name-only", "--diff-filter=d", "-z", "--")
    for raw in paths.split(b"\0"):
        if not raw:
            continue
        if scan(raw):
            yield "Dateiname"
        entry = git("--literal-pathspecs", "ls-files", "--stage", "-z", "--",
                    os.fsdecode(raw))
        header, name = entry.split(b"\t", 1)
        mode, oid, stage = header.split()
        if name != raw + b"\0" or stage != b"0" or mode not in (b"100644", b"100755"):
            raise ValueError
        if scan(git("cat-file", "blob", oid.decode("ascii"))):
            yield "Dateiinhalt"


try:
    if Path(os.fsdecode(git("rev-parse", "--show-toplevel")).rstrip("\n")).resolve() != root:
        raise ValueError
    local = root / os.fsdecode(git("rev-parse", "--git-path",
                                  "leak-patterns.local")).rstrip("\n")
    grep = ["grep", "-aE", "-c"]
    for pattern in patterns:
        grep.extend(["-e", pattern])
    checks = [grep]
    if local.is_symlink():
        raise ValueError
    try:
        extra = local.read_bytes()
    except FileNotFoundError:
        extra = b""
    if extra:
        if b"\0" in extra or b"\r" in extra or any(not x.strip() for x in extra.splitlines()):
            raise ValueError
        checks.append(["grep", "-aEi", "-c", "-f", str(local)])
    else:
        print("Hinweis: Nur allgemeine Muster aktiv.", file=sys.stderr)
    if scan(b"\n"):
        raise ValueError
    args = sys.argv[2:]
    if not args:
        hits = list(staged())
    elif len(args) == 2 and args[0] == "--message":
        hits = ["Commit-Nachricht"] if scan(Path(args[1]).read_bytes()) else []
    else:
        raise ValueError
except (OSError, ValueError, subprocess.SubprocessError):
    print("Leak-Check unvollständig. Git-Index, Muster und Textformat prüfen. "
          "Commit gestoppt.", file=sys.stderr)
    sys.exit(2)
if hits:
    print("Leak-Check: möglicher privater Inhalt (" + ", ".join(sorted(set(hits))) +
          "). Lokal prüfen. Commit gestoppt.", file=sys.stderr)
    sys.exit(1)
print("Leak-Check: keine Treffer in den geprüften Daten.")
PY
