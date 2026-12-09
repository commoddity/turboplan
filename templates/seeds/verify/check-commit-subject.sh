#!/usr/bin/env bash
# The Fnn Tnn Sn grammar, enforced once instead of repeated in ten templates.
set -euo pipefail
msg_file="${1:?usage: check-commit-subject.sh <message-file>}"
subject="$(head -n1 "${msg_file}")"
case "${subject}" in
  Merge\ *|Revert\ *) exit 0 ;;
esac
if [[ ! "${subject}" =~ ^F[0-9]{2,}\ T[0-9]{2,}\ S[1-9][0-9]*\ [A-Z][^.!?]*\.$ ]]; then
  printf 'commit subject must match: Fnn Tnn Sn One sentence.\n  got: %s\n' "${subject}" >&2
  printf 'next S = highest used for this task + 1; no body, trailer or prefix.\n' >&2
  exit 1
fi