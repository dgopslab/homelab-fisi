#!/usr/bin/env bash
# Lokaler Abgleich. Nur --remote fragt origin ab.
set -eu
exec python3 - "$0" "$@" <<'PY'
import argparse
from collections import Counter
import os
from pathlib import Path
import re
import subprocess
import sys
from urllib.parse import unquote

args = argparse.ArgumentParser()
args.add_argument("--remote", action="store_true")
args.add_argument("note", nargs="?", default=os.getenv("HOMELAB_NOTE") or
                  "~/Dokumente/FISI-Second-Brain/04_Projekte/Homelab/Homelab.md")
opts = args.parse_args(sys.argv[2:])
root = Path(sys.argv[1]).resolve().parents[1]
env = dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_NO_LAZY_FETCH="1")
for key in ("GIT_DIR", "GIT_WORK_TREE", "GIT_COMMON_DIR", "GIT_INDEX_FILE",
            "GIT_OBJECT_DIRECTORY", "GIT_ALTERNATE_OBJECT_DIRECTORIES", "GIT_PREFIX"):
    env.pop(key, None)
issues = []
errors = []


def git(*cmd):
    result = subprocess.run(["git", "--no-optional-locks", *cmd], cwd=root,
                            env=env, capture_output=True, timeout=30, check=True)
    return os.fsdecode(result.stdout).strip()


def compare():
    if Path(git("rev-parse", "--show-toplevel")).resolve() != root:
        raise ValueError
    if git("status", "--porcelain"):
        issues.append("Offene Änderungen im Arbeitsverzeichnis oder Index.")
    head = git("rev-parse", "--verify", "HEAD")
    try:
        counts = git("rev-list", "--left-right", "--count",
                     "refs/remotes/origin/main...HEAD")
        behind, ahead = map(int, counts.split())
        print(f"Lokaler Vergleich mit origin/main: {ahead} voraus, {behind} zurück.")
        if ahead or behind:
            issues.append("HEAD weicht vom gespeicherten Stand von origin/main ab.")
    except (subprocess.SubprocessError, ValueError):
        errors.append("Lokaler Vergleich mit origin/main nicht möglich.")
    if not opts.remote:
        print("Aktueller Remote-Stand nicht abgefragt.")
        return
    try:
        remote, ref = git("ls-remote", "--exit-code", "origin", "refs/heads/main").split()
        if ref != "refs/heads/main" or not re.fullmatch(r"[a-f0-9]{40}|[a-f0-9]{64}", remote):
            raise ValueError
        if head != remote:
            issues.append("Aktuelles main auf origin weicht von HEAD ab.")
        else:
            print("HEAD entspricht dem abgefragten main auf origin.")
    except (subprocess.SubprocessError, ValueError):
        errors.append("Remote-Abfrage fehlgeschlagen oder main fehlt.")


def links():
    docs = root / "docs"
    if not docs.is_dir():
        errors.append("docs/ fehlt.")
        return
    files = {p.relative_to(root).as_posix() for p in docs.rglob("*.md") if p.is_file()}
    if not files:
        errors.append("Keine Markdown-Dokumente in docs/ gefunden.")
    numbers = Counter(int(m[1]) for f in files if (m := re.match(r"docs/(\d+)-", f)))
    for n, count in numbers.items():
        if count > 1:
            issues.append(f"Doppelte Hauptnummer {n}.")
    for label, path in (("README", root / "README.md"),
                        ("Projektnotiz", Path(opts.note).expanduser())):
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeError):
            errors.append(f"{label} fehlt oder ist nicht lesbar.")
            continue
        if label == "README":
            refs = {unquote(x) for x in re.findall(
                r"\]\(<?(?:\./)?(docs/[^?#)>\s]+\.md)(?=[?#)>\s])", text)}
        else:
            refs = set(re.findall(r"docs/[A-Za-z0-9_./-]+\.md\b", text))
            if re.search(r"\bcommit\s+`?[a-f0-9]{7,40}\b", text, re.I):
                issues.append("Projektnotiz enthält einen Commit-Verweis.")
        for f in sorted(files - refs):
            issues.append(f"{label} nennt dieses Dokument nicht: {f!r}")
        if refs - files:
            issues.append(f"{label}: {len(refs - files)} fehlende Dokumentziele.")


try:
    compare()
except (OSError, ValueError, subprocess.SubprocessError):
    errors.append("Repository oder Git-Stand nicht prüfbar.")
try:
    links()
except (OSError, RuntimeError, ValueError):
    errors.append("Dokumentprüfung unvollständig.")
for message in issues + errors:
    print("!", message)
print(f"Sync-Check: {len(issues)} Hinweise, {len(errors)} Prüffehler.")
sys.exit(2 if errors else int(bool(issues)))
PY
