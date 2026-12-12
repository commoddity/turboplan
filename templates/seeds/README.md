# Turboplan seeds

Installer copies these into `planning/` on the target project. **`/bootstrap-turboplan`**
must adapt them to the **repo root** (seeds under `planning/` alone are not enough).

| Seed folder | Installs as | Bootstrap adapts to |
| ----------- | ----------- | ------------------- |
| [`readme/`](readme/) | `planning/README-SEED.md` | Root `README.md` |
| [`gitignore/`](gitignore/) | `planning/gitignore-SEED` | Root `.gitignore` |
| [`verify/`](verify/) | `planning/verify-SEED/` | Root `Makefile`, `lefthook.yml`, `scripts/check-commit-subject.sh`, `scripts/cleanup-scaffold.sh`, `.golangci.yml` (Go), `.graphifyignore` |
| [`checks/`](checks/) | `planning/verify-SEED/` (`TEMPLATE.sh`, `checks-README.md`, `check-comments.sh`, `check-index.sh`) | `scripts/checks/` (`README.sh.txt` stays inert; the `.sh` checks run from `make verify`) |
| [`hooks/`](hooks/) | `planning/verify-SEED/` (`hooks.json`, `guard-shell.sh`) | `.cursor/hooks.json`, `scripts/guard-shell.sh` |

**Leftovers:** `/bootstrap-turboplan` runs `cleanup-scaffold.sh` as its last
step, after the root artifacts exist. It deletes a seed only once the artifact
it seeds exists, and keeps anything it does not recognise. Lines it prints as
`kept` still have work to do.
`planning/phases/_TEMPLATE.md` and `_INTENT_TEMPLATE.md` are **not** leftovers;
`/setup-tasks` and `/grill-me` read them.

**Verify contract:** execute/complete hard-abort if root verify tooling is missing.
`make verify` must mean lint + test (+ build when applicable) + `checks` — package tests alone
are not the gate. `checks` runs every `scripts/checks/*.sh`. Go seed Makefile also ships `build-all` (multi-platform) — not
part of the default verify gate. A project ban belongs in the lint config only after it is measured.
