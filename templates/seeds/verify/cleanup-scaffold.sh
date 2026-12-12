#!/usr/bin/env bash
# Remove Turboplan scaffolding that has already been promoted to its real home.
# Deletes a seed only when the artifact it seeds exists. Keeps unexpected files.
# The two phase templates stay: setup-tasks and grill-me read them.
# Usage: bash scripts/cleanup-scaffold.sh [--dry-run]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"

dry_run=0
case "${1:-}" in
  --dry-run) dry_run=1 ;;
  "") ;;
  *)
    printf 'usage: %s [--dry-run]\n' "$(basename "$0")" >&2
    exit 2
    ;;
esac

removed=0
kept=0

keep_path() {
  printf 'kept %s — %s\n' "$1" "$2"
  kept=$((kept + 1))
}

rm_path() {
  if [[ "${dry_run}" -eq 1 ]]; then
    printf 'would remove %s — %s\n' "$1" "$2"
  else
    rm -rf "$1"
    printf 'removed %s — %s\n' "$1" "$2"
  fi
  removed=$((removed + 1))
}

# Known seed names. Anything else in the directory means a human added notes.
VERIFY_SEED_NAMES=" Makefile lefthook.yml check-commit-subject.sh cleanup-scaffold.sh graphifyignore golangci.yml TEMPLATE.sh checks-README.md check-comments.sh check-index.sh hooks.json guard-shell.sh "
RULES_KNOWN=" general.mdc LANGUAGE-craft.mdc security.mdc api.mdc ui.mdc observability.mdc debug.mdc review.mdc decisions.mdc EXAMPLE-domain.mdc "

seed_dir="planning/verify-SEED"
if [[ -d "${seed_dir}" ]]; then
  unexpected=""
  for entry in "${seed_dir}"/*; do
    [[ -e "${entry}" ]] || continue
    name="$(basename "${entry}")"
    case "${VERIFY_SEED_NAMES}" in
      *" ${name} "*) ;;
      *) unexpected="${unexpected} ${name}" ;;
    esac
  done
  missing_ref=""
  if ! { [[ -f Makefile ]] && grep -q '^verify:' Makefile; }; then
    missing_ref="root Makefile with verify"
  elif [[ ! -f lefthook.yml ]]; then
    missing_ref="root lefthook.yml"
  elif grep -q 'check-commit-subject.sh' lefthook.yml && [[ ! -x scripts/check-commit-subject.sh ]]; then
    missing_ref="scripts/check-commit-subject.sh (lefthook commit-msg needs it)"
  elif [[ ! -d scripts/checks ]]; then
    missing_ref="scripts/checks/"
  elif ! grep -q '^checks:' Makefile; then
    missing_ref="Makefile checks target"
  elif [[ ! -x scripts/guard-shell.sh ]]; then
    missing_ref="scripts/guard-shell.sh"
  elif [[ ! -f .cursor/hooks.json ]]; then
    missing_ref=".cursor/hooks.json"
  fi
  if [[ -n "${unexpected}" ]]; then
    keep_path "${seed_dir}" "unexpected files:${unexpected}"
  elif [[ -n "${missing_ref}" ]]; then
    keep_path "${seed_dir}" "still needed by: ${missing_ref}"
  else
    rm_path "${seed_dir}" "root Makefile, lefthook.yml, and every script its hooks call are in place"
  fi
fi

if [[ -f planning/README-SEED.md ]]; then
  if [[ -f README.md ]]; then
    rm_path planning/README-SEED.md "root README.md exists"
  else
    keep_path planning/README-SEED.md "root README.md missing"
  fi
fi

if [[ -f planning/gitignore-SEED ]]; then
  if [[ -f .gitignore ]]; then
    rm_path planning/gitignore-SEED "root .gitignore exists"
  else
    keep_path planning/gitignore-SEED "root .gitignore missing"
  fi
fi

example_rule=".cursor/rules/EXAMPLE-domain.mdc"
if [[ -f "${example_rule}" ]]; then
  strangers=""
  for entry in .cursor/rules/*.mdc; do
    [[ -e "${entry}" ]] || continue
    name="$(basename "${entry}")"
    case "${RULES_KNOWN}" in
      *" ${name} "*) ;;
      *) strangers="${strangers} ${name}" ;;
    esac
  done
  if [[ -n "${strangers}" ]]; then
    rm_path "${example_rule}" "real spokes exist:${strangers}"
  else
    keep_path "${example_rule}" "no product spoke yet"
  fi
fi

for shape in planning/phases/_TEMPLATE.md planning/phases/_INTENT_TEMPLATE.md; do
  if [[ -f "${shape}" ]]; then
    keep_path "${shape}" "read by setup-tasks, task-1-plan, grill-me"
  fi
done

printf 'cleanup-scaffold: %s removed, %s kept\n' "${removed}" "${kept}"
