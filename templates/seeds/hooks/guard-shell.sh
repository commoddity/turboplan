#!/usr/bin/env bash
# Refuse four git operations the hub Safety rails name.
# The git invocation must sit in command position: the start of the command,
# or after &&, ||, ;, |, $(, or a newline. A quoted mention is not a use.
# .cursor/hooks.json sets failClosed false: unreadable input is allowed.
set -euo pipefail

allow() {
  printf '%s\n' '{"permission":"allow"}'
  exit 0
}

json_escape() {
  local s=$1
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\n'/\\n}
  s=${s//$'\r'/\\r}
  s=${s//$'\t'/\\t}
  printf '%s' "$s"
}

deny() {
  local msg=$1 fix=$2
  local text agent user
  text=$(printf '%s\n  fix: %s' "$msg" "$fix")
  agent=$(json_escape "$text")
  user=$(json_escape "$msg")
  printf '{"permission":"deny","user_message":"%s","agent_message":"%s"}\n' "$user" "$agent"
  exit 0
}

command_value() {
  local s=$1 rest c out="" esc=0 i n
  rest=${s#*'"command"'}
  [[ $rest != "$s" ]] || return 1
  rest=${rest#"${rest%%[![:space:]]*}"}
  [[ ${rest:0:1} == ':' ]] || return 1
  rest=${rest:1}
  rest=${rest#"${rest%%[![:space:]]*}"}
  [[ ${rest:0:1} == '"' ]] || return 1
  rest=${rest:1}
  n=${#rest}
  for ((i = 0; i < n; i++)); do
    c=${rest:i:1}
    if [[ $esc -eq 1 ]]; then
      case $c in
        n) out+=$'\n' ;;
        t) out+=$'\t' ;;
        *) out+=$c ;;
      esac
      esc=0
      continue
    fi
    if [[ $c == '\' ]]; then
      esc=1
      continue
    fi
    if [[ $c == '"' ]]; then
      printf '%s' "$out"
      return 0
    fi
    out+=$c
  done
  return 1
}

check_segment() {
  local -a args=("$@")
  local -a cmd=()
  local a base i w sub
  local -a rest=()
  for a in "${args[@]}"; do
    if [[ ${#cmd[@]} -eq 0 && $a =~ ^[A-Za-z_][A-Za-z0-9_]*= ]]; then
      continue
    fi
    base=${a##*/}
    base=${base%.exe}
    if [[ ${#cmd[@]} -eq 0 && ( $base == sudo || $base == command || $base == env || $base == time ) ]]; then
      continue
    fi
    cmd+=("$a")
  done
  [[ ${#cmd[@]} -gt 0 ]] || return 0
  base=${cmd[0]##*/}
  base=${base%.exe}
  [[ $base == git ]] || return 0

  i=1
  sub=""
  while [[ $i -lt ${#cmd[@]} ]]; do
    w=${cmd[$i]}
    case $w in
      -C | -c | --git-dir | --work-tree | --namespace | --super-prefix | --config-env)
        i=$((i + 2))
        continue
        ;;
      --git-dir=* | --work-tree=* | --namespace=* | --super-prefix=* | --config-env=* | -c*)
        i=$((i + 1))
        continue
        ;;
      --paginate | --no-pager | --bare | --no-replace-objects | --literal-pathspecs | --glob-pathspecs | --noglob-pathspecs | --icase-pathspecs | --no-optional-locks | -p | -P)
        i=$((i + 1))
        continue
        ;;
      -*)
        i=$((i + 1))
        continue
        ;;
      *)
        sub=$w
        break
        ;;
    esac
  done
  [[ -n $sub ]] || return 0
  if [[ $((i + 1)) -lt ${#cmd[@]} ]]; then
    rest=("${cmd[@]:i+1}")
  fi

  has() {
    local want=$1 x
    for x in "${rest[@]+"${rest[@]}"}"; do
      [[ $x == "$want" ]] && return 0
    done
    return 1
  }

  if [[ $sub == add ]]; then
    if has -A; then
      deny "git add -A is forbidden: stage the paths the commit sentence names." "git add -- path/one path/two"
    fi
    if has --all; then
      deny "git add --all is forbidden: stage the paths the commit sentence names." "git add -- path/one path/two"
    fi
    if has .; then
      deny "git add . is forbidden: stage the paths the commit sentence names." "git add -- path/one path/two"
    fi
  fi
  if [[ $sub == commit ]] && has --amend; then
    deny "git commit --amend is forbidden: create a new commit with the next S id." "git commit with the next S id"
  fi
  if [[ $sub == push ]] && { has -f || has --force; }; then
    deny "git push --force is forbidden: it rewrites shared history." "git push without --force"
  fi
  if has --no-verify; then
    deny "--no-verify is forbidden: fix the hook failure and create a new commit." "fix the failure, then git commit with the next S id"
  fi
}

# Quote-aware split. Nested $(...) is scanned as its own command.
walk() {
  local s=$1
  local n=${#s} i=0 c nxt token="" quote="" esc=0
  local -a tokens=()

  flush_token() {
    if [[ -n $token ]]; then
      tokens+=("$token")
      token=""
    fi
  }
  flush_segment() {
    flush_token
    if [[ ${#tokens[@]} -gt 0 ]]; then
      check_segment "${tokens[@]}"
      tokens=()
    fi
  }

  while [[ $i -lt $n ]]; do
    c=${s:i:1}
    nxt=""
    if [[ $((i + 1)) -lt $n ]]; then
      nxt=${s:i+1:1}
    fi
    if [[ $esc -eq 1 ]]; then
      token+=$c
      esc=0
      i=$((i + 1))
      continue
    fi
    if [[ -n $quote ]]; then
      if [[ $quote == '"' && $c == '\' ]]; then
        esc=1
        i=$((i + 1))
        continue
      fi
      if [[ $c == "$quote" ]]; then
        quote=""
      else
        token+=$c
      fi
      i=$((i + 1))
      continue
    fi
    if [[ $c == '\' ]]; then
      esc=1
      i=$((i + 1))
      continue
    fi
    if [[ $c == '"' || $c == "'" ]]; then
      quote=$c
      i=$((i + 1))
      continue
    fi
    if [[ $c == '$' && $nxt == '(' ]]; then
      flush_segment
      i=$((i + 2))
      local depth=1 inner="" iq="" ie=0 d
      while [[ $i -lt $n && $depth -gt 0 ]]; do
        d=${s:i:1}
        if [[ $ie -eq 1 ]]; then
          inner+=$d
          ie=0
          i=$((i + 1))
          continue
        fi
        if [[ -n $iq ]]; then
          if [[ $iq == '"' && $d == '\' ]]; then
            ie=1
            inner+=$d
            i=$((i + 1))
            continue
          fi
          if [[ $d == "$iq" ]]; then
            iq=""
          fi
          inner+=$d
          i=$((i + 1))
          continue
        fi
        if [[ $d == '"' || $d == "'" ]]; then
          iq=$d
          inner+=$d
          i=$((i + 1))
          continue
        fi
        if [[ $d == '(' ]]; then
          depth=$((depth + 1))
          inner+=$d
          i=$((i + 1))
          continue
        fi
        if [[ $d == ')' ]]; then
          depth=$((depth - 1))
          if [[ $depth -eq 0 ]]; then
            i=$((i + 1))
            break
          fi
          inner+=$d
          i=$((i + 1))
          continue
        fi
        inner+=$d
        i=$((i + 1))
      done
      walk "$inner"
      continue
    fi
    if [[ $c == $'\n' || $c == ';' ]]; then
      flush_segment
      i=$((i + 1))
      continue
    fi
    if [[ $c == '|' && $nxt == '|' ]]; then
      flush_segment
      i=$((i + 2))
      continue
    fi
    if [[ $c == '&' && $nxt == '&' ]]; then
      flush_segment
      i=$((i + 2))
      continue
    fi
    if [[ $c == '|' ]]; then
      flush_segment
      i=$((i + 1))
      continue
    fi
    if [[ $c == ' ' || $c == $'\t' ]]; then
      flush_token
      i=$((i + 1))
      continue
    fi
    token+=$c
    i=$((i + 1))
  done
  flush_segment
}

input=$(cat || true)
[[ -n $input ]] || allow
cmd=$(command_value "$input") || allow
[[ -n $cmd ]] || allow
walk "$cmd"
allow
