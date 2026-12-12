#!/usr/bin/env bash
# Turboplan — install templates into a target project
# Usage: ./scripts/install-into.sh /absolute/path/to/YOUR_PROJECT
set -euo pipefail

# --- colours (disable if not a TTY) -----------------------------------------
if [[ -t 1 ]]; then
  BOLD=$'\033[1m'
  DIM=$'\033[2m'
  RED=$'\033[31m'
  GRN=$'\033[32m'
  YEL=$'\033[33m'
  BLU=$'\033[34m'
  MAG=$'\033[35m'
  CYN=$'\033[36m'
  WHT=$'\033[37m'
  RST=$'\033[0m'
  CLR=$'\033[2K'
else
  BOLD= DIM= RED= GRN= YEL= BLU= MAG= CYN= WHT= RST= CLR=
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACK_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

die() {
  printf '\r%s\n' "${CLR}${RED}${BOLD}✖   ${1}${RST}" >&2
  exit 1
}

ok()   { printf '%s\n' "${GRN}${BOLD}✓${RST}   ${1}"; }
info() { printf '%s\n' "${CYN}›${RST}   ${1}"; }
warn() { printf '%s\n' "${YEL}⚠${RST}   ${1}"; }

# --- spinner (braille, like the wizard) --------------------------------------
SPIN_PID=""
spin_start() {
  local msg="$1"
  if [[ ! -t 1 ]]; then
    printf '%s\n' "  ${DIM}${msg}...${RST}"
    return
  fi
  local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
  (
    local i=0
    while true; do
      printf '\r%s  %s  %s' "${CLR}" "${CYN}${frames[i]}${RST}" "${DIM}${msg}${RST}"
      i=$(( (i + 1) % ${#frames[@]} ))
      sleep 0.08
    done
  ) &
  SPIN_PID=$!
  disown "${SPIN_PID}" 2>/dev/null || true
}

spin_stop() {
  local final_msg="${1:-}" detail="${2:-}"
  if [[ -n "${SPIN_PID}" ]]; then
    kill "${SPIN_PID}" 2>/dev/null || true
    wait "${SPIN_PID}" 2>/dev/null || true
    SPIN_PID=""
    printf '\r%s' "${CLR}"
  fi
  if [[ -n "${final_msg}" ]]; then
    if [[ -n "${detail}" ]]; then
      printf '%s\n' "${GRN}${BOLD}✓${RST}   ${final_msg}  ${DIM}· ${detail}${RST}"
    else
      printf '%s\n' "${GRN}${BOLD}✓${RST}   ${final_msg}"
    fi
  fi
}

# --- step completion (wizard-style: ✓ N/T emoji title · detail) -------------
step_done() {
  local step="$1" total="$2" emoji="$3" title="$4" detail="$5"
  local badge
  badge="${DIM}${step}/${total}${RST}"
  printf '%s\n' "${GRN}${BOLD}✓${RST}   ${badge}  ${emoji}  ${BOLD}${title}${RST}  ${DIM}· ${detail}${RST}"
}

# --- banner (no animation in shell, but framed like the wizard) ---------------
banner() {
  printf '\n'
  printf '%s\n' "${MAG}${BOLD}"
  cat <<'EOF'
     ████████╗██╗   ██╗██████╗ ██████╗  ██████╗
     ╚══██╔══╝██║   ██║██╔══██╗██╔══██╗██╔═══██╗
        ██║   ██║   ██║██████╔╝██████╔╝██║   ██║
        ██║   ██║   ██║██╔══██╗██╔══██╗██║   ██║
        ██║   ╚██████╔╝██║  ██║██████╔╝╚██████╔╝
        ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═════╝  ╚═════╝
EOF
  printf '%s\n' "${RST}"
  printf '  %s\n' "${DIM}drop-in agent OS  ·  rules  ·  phases  ·  loop${RST}"
  printf '\n'
}

# --- args --------------------------------------------------------------------
banner

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  cat <<EOF
${BOLD}Usage${RST}
  ${CYN}$(basename "$0")${RST} ${YEL}/absolute/path/to/YOUR_PROJECT${RST}

${BOLD}What it does${RST}
  📦  Copies Turboplan ${DIM}templates/rules${RST}     →  ${DIM}.cursor/rules/${RST}
  🧠  Copies Turboplan ${DIM}templates/skills${RST}    →  ${DIM}.cursor/skills/${RST}
  📋  Copies Turboplan ${DIM}templates/phases${RST}    →  ${DIM}planning/phases/${RST}
  ✅  Copies ${DIM}templates/checklists/${RST}         →  ${DIM}planning/checklists/${RST}
  📎  Copies ${DIM}templates/spoke-seeds/${RST}        →  ${DIM}planning/spoke-seeds/${RST}
  🌱  Copies ${DIM}templates/seeds/${RST}              →  ${DIM}planning/*-SEED${RST}
       (readme · gitignore · verify → Makefile / lefthook / golangci)
       (checks → scripts/checks · hooks → .cursor/hooks.json)

${BOLD}Then${RST}
  Open the project and run ${MAG}/bootstrap-turboplan${RST} with your goal.
  Bootstrap adapts seeds to the ${BOLD}repo root${RST} (verify gate must not stay only under planning/).
EOF
  exit 0
fi

[[ $# -eq 1 ]] || die "Pass exactly one argument: absolute path to the target project. Try --help"

TARGET="$1"

[[ "${TARGET}" == /* ]] || die "Path must be absolute (start with /). Got: ${TARGET}"
[[ -d "${TARGET}" ]] || die "Directory does not exist: ${TARGET}"
[[ -d "${PACK_ROOT}/templates/rules" ]] || die "Pack templates missing under ${PACK_ROOT}"
[[ -d "${PACK_ROOT}/templates/skills" ]] || die "Pack templates missing under ${PACK_ROOT}"
[[ -d "${PACK_ROOT}/templates/phases" ]] || die "Pack templates missing under ${PACK_ROOT}"
[[ -d "${PACK_ROOT}/templates/checklists" ]] || die "Pack checklists missing: templates/checklists/"
[[ -f "${PACK_ROOT}/templates/phases/intent-template.md" ]] || die "Intent template missing"
[[ -f "${PACK_ROOT}/templates/checklists/definition-of-done.md" ]] || die "Definition of done checklist missing"
[[ -f "${PACK_ROOT}/templates/spoke-seeds/deprecation.mdc" ]] || die "Deprecation spoke seed missing"
for spoke in security.mdc api.mdc ui.mdc observability.mdc debug.mdc review.mdc decisions.mdc LANGUAGE-craft.mdc; do
  [[ -f "${PACK_ROOT}/templates/rules/${spoke}" ]] || die "Craft spoke missing: templates/rules/${spoke}"
done
[[ -d "${PACK_ROOT}/templates/seeds" ]] || die "Pack seeds missing: templates/seeds/"
[[ -f "${PACK_ROOT}/templates/seeds/readme/README-SEED.md" ]] || die "README seed missing"
[[ -f "${PACK_ROOT}/templates/seeds/gitignore/gitignore-SEED" ]] || die "gitignore seed missing"
[[ -d "${PACK_ROOT}/templates/seeds/verify" ]] || die "verify seeds missing: templates/seeds/verify/"
[[ -f "${PACK_ROOT}/templates/seeds/verify/Makefile" ]] || die "verify Makefile missing"
[[ -f "${PACK_ROOT}/templates/seeds/verify/lefthook.yml" ]] || die "verify lefthook missing"
[[ -f "${PACK_ROOT}/templates/seeds/verify/check-commit-subject.sh" ]] || die "verify check-commit-subject missing"
[[ -f "${PACK_ROOT}/templates/seeds/verify/cleanup-scaffold.sh" ]] || die "verify cleanup-scaffold missing"
[[ -f "${PACK_ROOT}/templates/seeds/verify/graphifyignore" ]] || die "verify graphifyignore missing"
[[ -f "${PACK_ROOT}/templates/seeds/checks/TEMPLATE.sh" ]] || die "checks TEMPLATE.sh missing"
[[ -f "${PACK_ROOT}/templates/seeds/checks/README.md" ]] || die "checks README missing"
[[ -f "${PACK_ROOT}/templates/seeds/checks/check-comments.sh" ]] || die "check-comments missing"
[[ -f "${PACK_ROOT}/templates/seeds/checks/check-index.sh" ]] || die "check-index missing"
[[ -f "${PACK_ROOT}/templates/seeds/hooks/hooks.json" ]] || die "hooks.json seed missing"
[[ -f "${PACK_ROOT}/templates/seeds/hooks/guard-shell.sh" ]] || die "guard-shell.sh missing"

# Refuse to install into the pack itself by accident
if [[ "$(cd "${TARGET}" && pwd)" == "${PACK_ROOT}" ]]; then
  die "Refusing to install into the Turboplan pack itself (${PACK_ROOT})"
fi

if [[ -f "${TARGET}/.cursor/rules/general.mdc" && -f "${TARGET}/.cursor/skills/dialectic-of-cognition/SKILL.md" ]]; then
  die "This project already has Turboplan. Run scripts/upgrade-into.sh ${TARGET}"
fi

echo
printf '%s\n' "  ${BOLD}${WHT}🎯  Target${RST}  ${WHT}${TARGET}${RST}"
printf '%s\n' "  ${BOLD}📦  Pack${RST}    ${DIM}${PACK_ROOT}${RST}"
printf '%s\n' "  ${DIM}══════════════════════════════════════════════════════════${RST}"
echo

TOTAL_STEPS=7
STEP=0

# --- step 1: dirs ------------------------------------------------------------
spin_start "Creating project directories"
mkdir -p \
  "${TARGET}/.cursor/rules" \
  "${TARGET}/.cursor/skills" \
  "${TARGET}/planning/phases" \
  "${TARGET}/planning/intents" \
  "${TARGET}/planning/checklists" \
  "${TARGET}/planning/spoke-seeds" \
  "${TARGET}/planning/verify-SEED"
sleep 2.5
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "📂" "Directories" ".cursor / planning"

# --- step 2: rules -----------------------------------------------------------
spin_start "Installing agent rules"
cp -R "${PACK_ROOT}/templates/rules/." "${TARGET}/.cursor/rules/"
cp "${PACK_ROOT}/templates/spoke-seeds/deprecation.mdc" "${TARGET}/planning/spoke-seeds/deprecation.mdc"
sleep 2.2
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "🧭" "Agent rules" ".cursor/rules/"

# --- step 3: skills ----------------------------------------------------------
spin_start "Installing agent skills"
shopt -s nullglob
for skill_dir in "${PACK_ROOT}/templates/skills/"*/; do
  name="$(basename "${skill_dir}")"
  mkdir -p "${TARGET}/.cursor/skills/${name}"
  cp -R "${skill_dir}." "${TARGET}/.cursor/skills/${name}/"
done
shopt -u nullglob
sleep 2.3
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "🧩" "Agent skills" ".cursor/skills/"

# --- step 4: phases ----------------------------------------------------------
spin_start "Seeding phase INDEX + template"
cp "${PACK_ROOT}/templates/phases/INDEX.md" "${TARGET}/planning/phases/INDEX.md"
cp "${PACK_ROOT}/templates/phases/TXX-template.md" "${TARGET}/planning/phases/_TEMPLATE.md"
cp "${PACK_ROOT}/templates/phases/intent-template.md" "${TARGET}/planning/phases/_INTENT_TEMPLATE.md"
cp "${PACK_ROOT}/templates/checklists/definition-of-done.md" "${TARGET}/planning/checklists/definition-of-done.md"
cp "${PACK_ROOT}/templates/checklists/security.md" "${TARGET}/planning/checklists/security.md"
cp "${PACK_ROOT}/templates/checklists/observability.md" "${TARGET}/planning/checklists/observability.md"
sleep 2.0
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "📋" "Phase plan" "INDEX / intent / checklists"

# --- step 5: human README seed -----------------------------------------------
spin_start "Installing README seed"
cp "${PACK_ROOT}/templates/seeds/readme/README-SEED.md" "${TARGET}/planning/README-SEED.md"
sleep 2.0
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "👤" "README seed" "planning/README-SEED.md"

# --- step 6: gitignore seed --------------------------------------------------
spin_start "Installing gitignore seed"
cp "${PACK_ROOT}/templates/seeds/gitignore/gitignore-SEED" "${TARGET}/planning/gitignore-SEED"
sleep 2.0
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "🙈" "gitignore seed" "planning/gitignore-SEED"

# --- step 7: verify seeds ----------------------------------------------------
spin_start "Installing verify seeds"
mkdir -p "${TARGET}/planning/verify-SEED"
cp "${PACK_ROOT}/templates/seeds/verify/Makefile" "${TARGET}/planning/verify-SEED/Makefile"
cp "${PACK_ROOT}/templates/seeds/verify/lefthook.yml" "${TARGET}/planning/verify-SEED/lefthook.yml"
cp "${PACK_ROOT}/templates/seeds/verify/check-commit-subject.sh" "${TARGET}/planning/verify-SEED/check-commit-subject.sh"
chmod +x "${TARGET}/planning/verify-SEED/check-commit-subject.sh"
cp "${PACK_ROOT}/templates/seeds/verify/cleanup-scaffold.sh" "${TARGET}/planning/verify-SEED/cleanup-scaffold.sh"
chmod +x "${TARGET}/planning/verify-SEED/cleanup-scaffold.sh"
cp "${PACK_ROOT}/templates/seeds/verify/graphifyignore" "${TARGET}/planning/verify-SEED/graphifyignore"
if [[ -f "${PACK_ROOT}/templates/seeds/verify/golangci.yml" ]]; then
  cp "${PACK_ROOT}/templates/seeds/verify/golangci.yml" "${TARGET}/planning/verify-SEED/golangci.yml"
fi
cp "${PACK_ROOT}/templates/seeds/checks/TEMPLATE.sh" "${TARGET}/planning/verify-SEED/TEMPLATE.sh"
cp "${PACK_ROOT}/templates/seeds/checks/README.md" "${TARGET}/planning/verify-SEED/checks-README.md"
cp "${PACK_ROOT}/templates/seeds/checks/check-comments.sh" "${TARGET}/planning/verify-SEED/check-comments.sh"
chmod +x "${TARGET}/planning/verify-SEED/check-comments.sh"
cp "${PACK_ROOT}/templates/seeds/checks/check-index.sh" "${TARGET}/planning/verify-SEED/check-index.sh"
chmod +x "${TARGET}/planning/verify-SEED/check-index.sh"
cp "${PACK_ROOT}/templates/seeds/hooks/hooks.json" "${TARGET}/planning/verify-SEED/hooks.json"
cp "${PACK_ROOT}/templates/seeds/hooks/guard-shell.sh" "${TARGET}/planning/verify-SEED/guard-shell.sh"
chmod +x "${TARGET}/planning/verify-SEED/guard-shell.sh"
sleep 2.8
STEP=$((STEP + 1))
spin_stop
step_done "${STEP}" "${TOTAL_STEPS}" "🧪" "Verify tooling" "Makefile / lefthook / checks / hooks / golangci"

# --- finale (wizard-style framed summary) -------------------------------------
echo

bar="${GRN}${BOLD}══════════════════════════════════════════════════════════${RST}"
printf '%s\n' "  ${bar}"
printf '  %s  %s\n' \
  "${GRN}${BOLD}✦${RST}" \
  "${BOLD}${WHT}Turboplan landed — ready for bootstrap${RST}"
printf '%s\n' "  ${bar}"
echo

printf '%s\n' "  ${BOLD}${WHT}📍  Installed into${RST}"
printf '    %s\n\n' "${WHT}${TARGET}${RST}"

printf '%s\n' "  ${BOLD}${WHT}🧪  Quick verify${RST}"
printf '    %s\n' "${DIM}ls ${TARGET}/.cursor/rules${RST}"
printf '    %s\n' "${DIM}ls ${TARGET}/.cursor/skills${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/README-SEED.md && echo README-SEED ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/gitignore-SEED && echo gitignore-SEED ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/verify-SEED/Makefile && echo verify-SEED ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/verify-SEED/cleanup-scaffold.sh && echo cleanup seed ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/verify-SEED/check-commit-subject.sh && echo commit-subject check ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/verify-SEED/graphifyignore && echo graphifyignore ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/verify-SEED/TEMPLATE.sh && echo checks template ok${RST}"
printf '    %s\n' "${DIM}test -x ${TARGET}/planning/verify-SEED/guard-shell.sh && echo shell guard ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/verify-SEED/hooks.json && echo hooks seed ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/checklists/definition-of-done.md && echo checklists ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/phases/_INTENT_TEMPLATE.md && echo intent template ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/planning/spoke-seeds/deprecation.mdc && echo spoke seed ok${RST}"
printf '    %s\n' "${DIM}test -f ${TARGET}/.cursor/rules/debug.mdc && echo moment spokes ok${RST}"
echo

# -- numbered next steps like wizard -------------------------------------------
printf '%s\n' "  ${BOLD}${WHT}🚀  Next steps${RST}"
echo
printf '%s\n' "  ${BOLD}${WHT}1️⃣${RST}   Open the project in Cursor"
printf '    %s\n\n' "${DIM}That's where the agent reads the rules you just installed.${RST}"
printf '%s\n' "  ${BOLD}${WHT}2️⃣${RST}   Run ${MAG}/grill-me${RST}"
printf '    %s\n\n' "${DIM}An explicit yes writes planning/intents/F01.md. Silence is not a yes.${RST}"
printf '%s\n' "  ${BOLD}${WHT}3️⃣${RST}   Run ${MAG}/bootstrap-turboplan${RST}"
printf '    %s\n\n' "${DIM}It reads that intent and adapts rules, phases, and the verify gate.${RST}"
printf '%s\n' "  ${BOLD}${WHT}4️⃣${RST}   Review architecture and slice shape, then ${MAG}/task-1-plan T01${RST}"
printf '    %s\n\n' "${DIM}Prefer a large model for the plan. Execute commits locally; complete pushes.${RST}"
echo

printf '%s\n' "${DIM}Docs: METHODOLOGY.md${RST}"
echo
printf '%s\n' "🏁  ${BOLD}Happy long-horizon building.${RST} 🛠️"
