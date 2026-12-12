#!/usr/bin/env bash
# A comment is a claim nothing checks. Refuse a comment inside a function
# body, a trailing comment on a statement, TODO/FIXME/HACK/XXX, and a comment
# run longer than three lines. Keep a short doc comment, a toolchain directive,
# and a blank import's justification.
#
# Escape for an inherited tree: --ratchet fails only on added lines.
# Or set TURBOPLAN_COMMENTS=whole, record the count, and sweep.
set -euo pipefail

MODE_DEFAULT=whole
mode="${TURBOPLAN_COMMENTS:-$MODE_DEFAULT}"
for arg in "$@"; do
  case "$arg" in
    --ratchet) mode=ratchet ;;
    --whole-tree) mode=whole ;;
    *)
      printf '%s\n' "scripts/checks/check-comments.sh:1: unknown argument ${arg}"
      printf '%s\n' "  fix: pass --ratchet or --whole-tree"
      exit 1
      ;;
  esac
done
case "$mode" in
  whole | ratchet) ;;
  *)
    printf '%s\n' "scripts/checks/check-comments.sh:1: TURBOPLAN_COMMENTS must be whole or ratchet"
    printf '%s\n' "  fix: unset it, or set TURBOPLAN_COMMENTS=whole or TURBOPLAN_COMMENTS=ratchet"
    exit 1
    ;;
esac

if ! command -v python3 >/dev/null 2>&1; then
  printf '%s\n' "scripts/checks/check-comments.sh:1: python3 is required to run the comment check"
  printf '%s\n' "  fix: install python3"
  exit 1
fi

export CHECK_COMMENTS_MODE="$mode"
exec python3 - "$mode" <<'PY'
import os
import re
import subprocess
import sys

mode = sys.argv[1]
root = os.getcwd()
EXTS = {
    ".go", ".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs",
    ".java", ".c", ".h", ".cc", ".cpp", ".hpp", ".hh",
    ".cs", ".rs", ".swift", ".kt", ".kts", ".scala", ".php",
}
SKIP_DIRS = {
    ".git", "vendor", "node_modules", "dist", "graphify-out",
    "third_party", "builtin", "examples",
}
TODO_RE = re.compile(r"(?<![A-Za-z0-9_])(TODO|FIXME|HACK|XXX)(?![A-Za-z0-9_])")
DIRECTIVE_RE = re.compile(
    r"^(//go:[A-Za-z0-9_].*"
    r"|//\s*prettier-ignore\s*"
    r"|//\s*\+goose\b.*"
    r"|//nolint(?::[A-Za-z0-9_,-]+)?(?:\s+//\s+\S.*)?)\s*$"
)
BLANK_IMPORT_RE = re.compile(
    r"(?:^|\s)_\s+(?:\"[^\"\n]*\"|'[^'\n]*')\s*$"
)

FIX_BODY = "extract a named function, or introduce a constant that carries the rule"
FIX_TRAIL = "delete the comment; name the value or move the rule into a test"
FIX_TODO = "delete the comment and track the work in the phase index, or do the work"
FIX_RUN = "keep at most three lines stating what a caller may rely on, and delete the rest"


def added_map():
    """None means scan every line (no HEAD, or whole mode)."""
    if mode == "whole":
        return None
    try:
        head = subprocess.run(
            ["git", "rev-parse", "--verify", "HEAD"],
            cwd=root,
            capture_output=True,
            text=True,
        )
    except FileNotFoundError:
        return None
    if head.returncode != 0:
        return None
    diff = subprocess.run(
        ["git", "diff", "-U0", "HEAD"],
        cwd=root,
        capture_output=True,
        text=True,
    )
    added = {}
    path = None
    new_line = None
    for line in diff.stdout.splitlines():
        if line.startswith("+++ "):
            p = line[4:]
            if p.startswith("b/"):
                p = p[2:]
            path = None if p == "/dev/null" else p
            new_line = None
            continue
        if line.startswith("@@"):
            m = re.search(r"\+(\d+)", line)
            new_line = int(m.group(1)) if m else None
            continue
        if path is None or new_line is None:
            continue
        if line.startswith("+") and not line.startswith("+++"):
            added.setdefault(path, set()).add(new_line)
            new_line += 1
        elif line.startswith("-"):
            continue
        elif line.startswith("\\"):
            continue
        else:
            new_line += 1
    untracked = subprocess.run(
        ["git", "ls-files", "--others", "--exclude-standard"],
        cwd=root,
        capture_output=True,
        text=True,
    )
    for rel in untracked.stdout.splitlines():
        if not rel:
            continue
        full = os.path.join(root, rel)
        if not os.path.isfile(full):
            continue
        try:
            nlines = open(full, "rb").read().count(b"\n") + 1
        except OSError:
            continue
        added.setdefault(rel, set()).update(range(1, nlines + 1))
    return added


def is_directive(text):
    return DIRECTIVE_RE.match(text.strip()) is not None


def is_blank_import(code_before):
    return BLANK_IMPORT_RE.search(code_before) is not None


def scan(text):
    """Return (line, message, fix) tuples. Line numbers are 1-based."""
    violations = []
    n = len(text)
    i = 0
    line = 1
    brace = 0
    run = []
    just_closed_comment = False

    def flush_run():
        nonlocal run
        if len(run) > 3:
            ln = run[3][0]
            violations.append((ln, "comment run longer than three lines", FIX_RUN))
        run = []

    def line_of(idx):
        return text.count("\n", 0, idx) + 1

    while i < n:
        c = text[i]
        if c == "\n":
            if not just_closed_comment:
                flush_run()
            just_closed_comment = False
            line += 1
            i += 1
            continue
        if c in " \t\r":
            i += 1
            continue

        # Start of a non-space token. Find the current line's leading slice.
        line_start = text.rfind("\n", 0, i) + 1

        if text.startswith("//", i):
            eol = text.find("\n", i)
            if eol < 0:
                eol = n
            body = text[i:eol]
            code_before = text[line_start:i]
            depth_here = brace
            trailing = code_before.strip() != ""
            if is_directive(body) or is_blank_import(code_before):
                flush_run()
            elif TODO_RE.search(body):
                flush_run()
                violations.append((line, "TODO comment", FIX_TODO))
            elif depth_here > 0:
                flush_run()
                violations.append((line, "comment inside a function body", FIX_BODY))
            elif trailing:
                flush_run()
                violations.append((line, "trailing comment on a statement", FIX_TRAIL))
            else:
                run.append((line, body))
                just_closed_comment = True
            # Advance to end of line. The newline step increments `line`.
            i = eol
            continue

        if text.startswith("/*", i):
            end = text.find("*/", i + 2)
            if end < 0:
                end = n - 2
            body = text[i : end + 2]
            code_before = text[line_start:i]
            start_line = line
            depth_here = brace
            trailing = code_before.strip() != ""
            span = body.count("\n")
            if is_directive(body.split("\n", 1)[0]) or is_blank_import(code_before):
                flush_run()
            elif TODO_RE.search(body):
                flush_run()
                violations.append((start_line, "TODO comment", FIX_TODO))
            elif depth_here > 0:
                flush_run()
                violations.append((start_line, "comment inside a function body", FIX_BODY))
            elif trailing:
                flush_run()
                violations.append((start_line, "trailing comment on a statement", FIX_TRAIL))
            elif span + 1 > 3:
                flush_run()
                violations.append((start_line, "comment run longer than three lines", FIX_RUN))
            else:
                flush_run()
            # Braces and newlines inside the comment do not count.
            line += body.count("\n")
            i = end + 2
            continue

        if c == "`":
            j = i + 1
            while j < n and text[j] != "`":
                j += 1
            chunk = text[i : j + 1]
            line += chunk.count("\n")
            i = j + 1 if j < n else n
            flush_run()
            continue

        if c in "\"'":
            quote = c
            j = i + 1
            while j < n:
                if text[j] == "\\":
                    j += 2
                    if j > n:
                        j = n
                    continue
                if text[j] == "\n":
                    break
                if text[j] == quote:
                    j += 1
                    break
                j += 1
            i = j
            flush_run()
            continue

        if c == "{":
            brace += 1
            flush_run()
            i += 1
            continue
        if c == "}":
            brace = max(0, brace - 1)
            flush_run()
            i += 1
            continue

        # Other code. A non-comment token breaks a comment run.
        flush_run()
        i += 1

    flush_run()
    return violations


def source_files():
    found = []
    for dirpath, dirnames, filenames in os.walk(root):
        dirnames[:] = [d for d in dirnames if d not in SKIP_DIRS and not d.startswith(".")]
        for name in filenames:
            ext = os.path.splitext(name)[1]
            if ext in EXTS:
                found.append(os.path.join(dirpath, name))
    return found


added = added_map()
violations = []
for full in source_files():
    rel = os.path.relpath(full, root)
    try:
        text = open(full, encoding="utf-8", errors="replace").read()
    except OSError:
        continue
    keep = None if added is None else added.get(rel, set())
    for ln, msg, fix in scan(text):
        if keep is not None and ln not in keep:
            continue
        violations.append((rel, ln, msg, fix))

violations.sort()
for rel, ln, msg, fix in violations:
    sys.stdout.write(f"{rel}:{ln}: {msg}\n")
    sys.stdout.write(f"  fix: {fix}\n")
sys.exit(1 if violations else 0)
PY
