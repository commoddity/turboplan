#!/usr/bin/env bash
# The phase INDEX is a state machine. Five status literals, one InProgress,
# dependencies point at an earlier row, Next names the following row.
set -euo pipefail

index="${1:-planning/phases/INDEX.md}"
if [[ ! -f $index ]]; then
  printf '%s\n' "${index}:1: phase index is missing"
  printf '%s\n' "  fix: create planning/phases/INDEX.md from the phase template"
  exit 1
fi
if ! command -v python3 >/dev/null 2>&1; then
  printf '%s\n' "${index}:1: python3 is required to run the index check"
  printf '%s\n' "  fix: install python3"
  exit 1
fi

exec python3 - "$index" <<'PY'
import re
import sys

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
lines = text.splitlines()

STATUSES = {"Pending", "Planned", "InProgress", "Blocked", "✅"}
DASH = {"—", "–", "-", ""}
task_re = re.compile(r"^T[A-Za-z0-9]+$")

header_at = None
for i, line in enumerate(lines):
    cells = [c.strip() for c in line.strip().strip("|").split("|")]
    if cells[:3] == ["ID", "Feature", "Title"] and "Status" in cells and "Depends-on" in cells:
        header_at = i
        break

if header_at is None:
    sys.stdout.write(f"{path}:1: task table is missing\n")
    sys.stdout.write("  fix: add the ID, Feature, Title, Status, Depends-on, Next table\n")
    sys.exit(1)

rows = []
for i in range(header_at + 1, len(lines)):
    line = lines[i]
    if not line.strip().startswith("|"):
        if rows:
            break
        continue
    cells = [c.strip() for c in line.strip().strip("|").split("|")]
    if not cells or not task_re.match(cells[0]):
        continue
    while len(cells) < 6:
        cells.append("")
    rows.append(
        {
            "line": i + 1,
            "id": cells[0],
            "status": cells[3],
            "depends": cells[4],
            "next": cells[5],
        }
    )

violations = []


def add(line, msg, fix):
    violations.append((line, msg, fix))


if not rows:
    add(header_at + 1, "task table has no rows", "add one row per task")

seen = {}
for row in rows:
    if row["id"] in seen:
        add(row["line"], f"{row['id']} is duplicated", f"keep a single row for {row['id']}")
    seen[row["id"]] = row

in_progress = [row for row in rows if row["status"] == "InProgress"]
if len(in_progress) > 1:
    ids = ", ".join(row["id"] for row in in_progress)
    add(
        in_progress[1]["line"],
        f"two tasks are InProgress ({ids})",
        "leave only one row InProgress",
    )

order = {row["id"]: n for n, row in enumerate(rows)}
literals = "Pending, Planned, InProgress, ✅, Blocked"

for n, row in enumerate(rows):
    status = row["status"]
    if "Done" in status or status == "done":
        add(row["line"], f"status {status} is not a status literal", "write ✅ in the Status column")
    elif status not in STATUSES:
        add(
            row["line"],
            f"status {status or '(empty)'} is not a status literal",
            f"set Status to one of {literals}",
        )

    dep = row["depends"].strip()
    if dep not in DASH:
        parts = [p.strip() for p in dep.split(",") if p.strip()]
        for part in parts:
            if part in DASH:
                continue
            if part not in order:
                add(
                    row["line"],
                    f"{row['id']} depends on {part}, which is not an earlier row",
                    f"name a row that appears above {row['id']}, or —",
                )
            elif order[part] >= n:
                add(
                    row["line"],
                    f"{row['id']} depends on {part}, which is not an earlier row",
                    f"name a row that appears above {row['id']}, or —",
                )

    last = n == len(rows) - 1
    nxt = row["next"].strip()
    if last:
        if nxt not in DASH:
            add(row["line"], f"{row['id']} Next is {nxt} on the last row", "set Next to —")
    else:
        following = rows[n + 1]["id"]
        if nxt != following:
            add(
                row["line"],
                f"{row['id']} Next is {nxt or '(empty)'}, but the following row is {following}",
                f"set Next to {following}, or reorder the rows",
            )

for line, msg, fix in violations:
    sys.stdout.write(f"{path}:{line}: {msg}\n")
    sys.stdout.write(f"  fix: {fix}\n")
sys.exit(1 if violations else 0)
PY
