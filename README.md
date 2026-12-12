![Turboplan](.github/img/turboplan.png)

**🧠 Introduction**

**Turboplan** is a drop-in methodology pack for agentic long-horizon software work with [Cursor](https://cursor.com/docs).

It allows planning and execution of complex software engineering features using a structured methodology that captures a unique knowledge base for the specific product or codebase as it progresses.

- 📦 **One install** — copies rules, skills, and phase templates into your repo
- 🔥 **Grill first** — `/grill-me` interviews you until nothing is silently assumed
- 🎯 **Context before code** — the agent refuses to build without a goal, scope, and constraints
- 🏗️ **Build in phases** — `plan → execute → complete`, one verifiable layer at a time
- 🤖 **Subagents do the legwork** — explorers, reviewers, and verifiers work in parallel; the parent keeps design
- ♻️ **Evolve as you learn** — a repeated miss becomes a check, a lint ban, or a hook. A problem class in a rule is what a machine cannot refuse.
- 🔎 **Local code graph** — a free on-machine index of product source; rules stay the authority
- 🧩 **Product-agnostic** — no sample product bundled; adapts to your stack

**📖 Methodology**

> [💡 For full methodology details, see METHODOLOGY.md](METHODOLOGY.md).

**📋 Table of Contents**

- [⚡ Quickstart](#-quickstart)
- [🔁 Running the Work Loop](#-running-the-work-loop)
- [🔎 Local code graph](#-local-code-graph)
- [🔌 Cursor Configuration](#-cursor-configuration)
- [🛡️ Hard Rules](#️-hard-rules)
- [🌀 Dialectic of Cognition Methodology](#-dialectic-of-cognition-methodology)
- [📂 Files and Directories](#-files-and-directories)

---

## ⚡ Quickstart

One argument: the **absolute path** of the target project.

```bash
# From this pack (Mac / Linux)
./scripts/install-into.sh /absolute/path/to/YOUR_PROJECT
```

The script copies rules, skills, phase templates, checklists, and the seeds into `planning/`. The verify seed includes the Makefile, lefthook, the commit-msg checker, the cleanup helper, the checks (`TEMPLATE.sh`, the comment check, the index check), and the shell-guard hook. It does not build a code graph, and it does not promote those seeds to the repo root. `/bootstrap-turboplan` does that.

A project that already has `.cursor/rules/general.mdc` and the dialectic skill is already on Turboplan. Do not run the installer again. Upgrade it:

```bash
./scripts/upgrade-into.sh /absolute/path/to/YOUR_PROJECT
```

![Installing Turboplan](.github/img/turboplan.gif)  
*Installing Turboplan*

Then (install only copies generic Turboplan scaffolding — `/grill-me` grills your **idea**, not product code):

1. Open `YOUR_PROJECT` in Cursor
2. Run `/grill-me` (💡 `large` model — see [Model recommendations](#️-model-recommendations)) — stress-tests assumptions in rounds; an explicit **yes** writes `planning/intents/Fnn.md`
3. Run `/bootstrap-turboplan` (new project) or `/setup-tasks` (existing project — new phases without rebuilding infrastructure)
   - 💡 `large` model — complex reasoning; the skill reads the confirmed intent file
   - ❕ BE THOROUGH — this input drives rules, phases, and README quality
4. Review the architecture, layer order, and README the agent produced
5. Enter the **work loop** and begin building 💫

## 🔁 Running the Work Loop

Once bootstrap is complete, enter the work loop:

```mermaid
flowchart TD
    P["/task-1-plan T01 (medium, large for complex)"] --> E["/task-2-execute T01 (medium or small)"]
    E -->|"local commits Fnn Tnn Sn"| C["/task-3-complete T01 (medium or small)"]
    C -->|"push + Manual test + next branch"| P
```

Every idea starts with the same grill: [/grill-me](METHODOLOGY.md#-grilling-before-planning--for-any-idea)
interrogates it in rounds over a design tree (facts via sub-agents, decisions
via the human). Silence is not a decision. An explicit **yes** writes
`planning/intents/Fnn.md`, and the turn stops there. Most valuable on
greenfield work, where nothing is settled yet. Then:

- **New project** → `/bootstrap-turboplan`, which reads that intent and turns it into rules + phases.
- **New feature** → `/setup-tasks`, which reads the new intent plus current rules and INDEX, then appends phase stubs without disturbing existing infrastructure.

Plans will be **handoff-ready** for a lesser execute agent (see hub "[Model split](#model-split)").
Only flag large-model execute when the task is exceptionally hard.

Execute commits each green slice **locally** on the task branch. The subject is one line:

```
F01 T04 S1 Add the tunnel URL parser.
```

`F01` is the feature, `T04` is the task, `S1` is that task’s commit sequence
(`S1`, `S2`, `S3`, …). The rest is **one sentence**: capital letter, one
period at the end, no second sentence. Machine check:

```
^F[0-9]{2,} T[0-9]{2,} S[1-9][0-9]* [A-Z][^.!?]*\.$
```

`/task-3-complete` adds the close-out commit in the same shape, then pushes.
Execute does not push. Execute captures a runtime artifact when the slice has
one. Complete’s manual test names the command, what the operator sees, and the
path of that artifact. A pure library may say `Nothing to test` and why.

`make verify` is lint + test + build + every script in `scripts/checks/`. The comment check and the index check need `python3`. A new
project’s comment check scans the whole tree, because the tree starts clean.
An upgrade ships that same check in ratchet mode: legacy comments stay, and a
comment this change added fails. `scripts/checks/check-index.sh` checks the
phase index. `.cursor/hooks.json` runs `scripts/guard-shell.sh` before a shell
command. The commands it refuses are named in the hub Safety rails.

During execute, **ponytail** is the size rule for product source: the smallest change that still reaches callers, the failing test, and `make verify`. It does not shorten rules, skills, plans, or the README, and it does not skip an irreversible pause.

### Model split

See [Model recommendations](#️-model-recommendations) for the specific providers and models
behind each size tier.

| Skill                                   | Recommended model                         |
| --------------------------------------- | ----------------------------------------- |
| `/grill-me`                             | Large                                     |
| `/bootstrap-turboplan` / `/setup-tasks` | Large                                     |
| `/task-1-plan`                          | Medium or large |
| `/task-2-execute`                       | Medium or small                           |
| `/task-3-complete`                      | Medium or small                           |

> 💡 **This is a recommendation, not a hard rule.** Use the largest model you have
> access to when the task warrants it; scale down when mechanical execution suffices.

> For full work loop details see [METHODOLOGY.md#-running-the-loop](METHODOLOGY.md#-running-the-loop).
> For how skills delegate to subagents see
> `METHODOLOGY.md` [— Subagent delegation](METHODOLOGY.md#4--subagent-delegation).

## 🔎 Local code graph

Turboplan keeps a code graph beside the repo so an agent can ask who calls a function before it walks the tree. The graph indexes Go, TypeScript, Astro, and the other source languages Graphify already parses. It does not index rules, skills, plans, or markdown.

`/bootstrap-turboplan` installs the CLI when `graphify` is not already on your PATH. The package on PyPI is `graphifyy`. The command is `graphify`. It is the free local tool only. Every call sets `GRAPHIFY_BACKEND=none`, so repository data stays on the machine. The only commands this pack runs are:

```bash
GRAPHIFY_BACKEND=none graphify update .
GRAPHIFY_BACKEND=none graphify query "who calls this handler"
```

`update` rebuilds the graph from source on the machine. `query` reads `graphify-out/graph.json`. That folder is gitignored. Do not commit it.

What you should expect:

- Bootstrap installs the CLI with `uv tool install graphifyy`, then `pipx install graphifyy`, then `python3 -m pip install --user graphifyy`. If all three fail, bootstrap still finishes and lists the errors. `scripts/upgrade-into.sh` does not install it.
- T01 runs `update` once when source exists. An empty tree skips it. `make verify` is still the bar for T01.
- If `update` cannot create the graph, the task records "graph absent" and continues.
- After that, each commit refreshes the graph from lefthook's post-commit hook. A missing binary makes that hook red and does not undo the commit. The binary has to be on the PATH lefthook uses, not only in an interactive shell.
- An `EXTRACTED` edge is a file to open. An `INFERRED` edge is a hint. The spokes remain the rules. The graph does not author them.

## 🔌 Cursor Configuration

This workflow is built for **Cursor**. After install, a project has:

- **Rules** under `.cursor/rules/` — hub is `general.mdc`; domain spokes sit beside it. Cursor loads these as project rules.
- **Skills** under `.cursor/skills/*/SKILL.md` — invocable commands (`/grill-me`, `/task-1-plan`, `/task-2-execute`, `/task-3-complete`, …) for Cursor agents.

Bootstrap then adds `.cursor/hooks.json`, which runs `scripts/guard-shell.sh` before a shell command, and `scripts/checks/`, which `make verify` runs.

Combined with the hub's routing map, the evolving `.cursor/rules/*.mdc` files are maintained by `/dialectic-of-cognition`.

## 🛡️ Hard Rules

- ❌ **Do not** create rules anywhere but `.cursor/rules/`. Skills live in `.cursor/skills/`.
- 1️⃣ **One InProgress phase task** at a time unless the human explicitly allows more.
- ✅ **INDEX Status** uses `✅` when complete (not the word `Done` in the INDEX column).
- 📝 **Commit subjects** are `Fnn Tnn Sn One sentence.` Execute commits locally. Complete pushes. A seeded `commit-msg` hook refuses a subject that does not match.
- 🧪 **`make verify`** is lint + test + build + `scripts/checks/`. The comment check and the index check ship in that directory. The shell guard is `scripts/guard-shell.sh`, wired from `.cursor/hooks.json`.
- 💬 **Comments** state what a caller may rely on, in at most three lines, or they are a toolchain directive. A comment inside a function body is a failed check.
- 🪜 **Verification** has four rungs in the definition of done. Rung 4 is required only when the intent names an invariant.
- 🧪 **Behavior changes** start from a test that fails, then the code that makes it pass.
- ⏸️ **Irreversible steps** (auth, destructive data changes, payments, secrets, anything `git revert` cannot undo) wait for an explicit yes.
- 🚫 Product **features** are out of scope for bootstrap; bootstrap produces rules +
phases + skills wiring + dependency spokes from docs + human `README.md` +
`.gitignore` + **root verify gate** (Makefile / lefthook / lint config / `scripts/checks/` / shell guard; not the app itself).
- 🧪 Execute/complete **fail closed** if verify tooling is missing — package tests alone are not green.
- 📏 **Ponytail** sizes product source during execute. It does not size rules, skills, plans, or the README.
- 🔎 **Code graph** stays on the machine. Free local `graphify` CLI only. `GRAPHIFY_BACKEND=none`. Commands are `update` and `query`. Do not commit `graphify-out/`.
- 👥 **Rules/skills = agents; README = humans** — both evolve; keep Dependencies & docs
and architecture narrative aligned with `.cursor/rules/` as the project grows.

### 🛠️ Model recommendations

### 📢 Public Service Announcement

> If you would prefer to use alternative AI providers with Cursor, you can use [commoddity/discursive](https://github.com/commoddity/discursive).
>
> ![Discursive](.github/img/Discursive.png)
>
> Discursive is a custom gateway proxy that enables Cursor's full agentic and tool calling capabilities with Z.ai, DeepSeek, Moonshot and Thaura.

Where "large", "medium", and "small" appear throughout the docs, they refer to:

| Size       | Provider & Model                                                                                                                      |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| **Large**  | [GLM-5.3](https://docs.z.ai/guides/llm/glm-5.3) or [Kimi K3](https://platform.kimi.ai/docs/guide/kimi-k3-quickstart)                  |
| **Medium** | [DeepSeek V4 Pro](https://api-docs.deepseek.com/quick_start/pricing)                                                                  |
| **Small**  | [DeepSeek V4 Flash](https://api-docs.deepseek.com/quick_start/pricing) or [GLM-5.3 Flash](https://docs.z.ai/guides/llm/glm-5.3-flash) |

> 💡 **These are recommendations, not hard rules.** Use the best model you have
> access to that fits the task's complexity budget.

## 🌀 Dialectic of Cognition Methodology

### 📣 Motto

> *From the particular to the general, then from the general to the particular.*

In agent terms, a miss lands in the first row that can refuse it:

| What can refuse the miss | Where it is written |
| --- | --- |
| `make verify` can fail the next run | `scripts/checks/<rule>.sh`. Copy the template, prove the check fails, name the `fix:`, re-run `make verify`. |
| A linter already knows the shape | The lint config, after a measurement. The finding count goes in the commit that enables it. |
| A command must not run | Lefthook, or `.cursor/hooks.json` → `scripts/guard-shell.sh`. |
| A specified behavior can be wrong | A test that failed before the production edit. |
| None of those | One symptom / cause / fix row in the spoke that owns the path. |

A paragraph in `.cursor/rules/` is the last row. The abort gate still applies to that row: a recognition class must be statable without a specific file, function, class, variable, or endpoint. A map entry may name files, routes, and components.

### Guidelines

Installed projects keep two stores. The one that changes behavior on the next run is the verify gate: `scripts/checks/`, the lint config, lefthook, and `.cursor/hooks.json`. `/dialectic-of-cognition` (also run from `/task-3-complete`) writes into that gate in the same session. `.cursor/rules/` holds what the gate cannot refuse. The hub
`[templates/rules/general.mdc](templates/rules/general.mdc)` → Rule Maintenance
is the procedure; the skill is the harness.

The hub also carries always-on cores that dialectic does **not** replace:

1. 🧭 **Karpathy Behavioral Guidelines** — think / simplicity / surgical / goal-driven
2. ♻️ **Rule Maintenance** — dialectic of cognition steps 0–7
3. 🛡️ **Safety / Workflow Rails** — no-gos, verification defaults, commit/push policy

- `/task-2-execute` and `/task-3-complete` must run `make verify` and hard-abort if verify
tooling is missing (Makefile, lint config, lefthook pre-commit→verify). Package tests alone
are not the gate.
- `/task-3-complete` **pushes** the completed branch by default (`--no-push` to skip) and always
emits a **Manual test** section with Command, Observable, and Artifact (or `Nothing to test` + why).
- `/bootstrap-turboplan` creates the verify gate from seed files (Makefile, lint config, lefthook, checks, shell guard),
using latest stable toolchain versions. For Go projects, the seed Makefile includes
`lint`, `test`, `build`, `build-all` (multi-platform), `checks`, and `verify` (= lint+test+build+checks).
Bootstrap ships this to the project root (from `templates/seeds/` →
`planning/verify-SEED/` after install — bootstrap must still copy/adapt to
**repo root** + `lefthook install`). The same seeds ship
`scripts/check-commit-subject.sh` and the `commit-msg` hook, so the subject
grammar is enforced instead of repeated across skills. They also ship
`scripts/checks/` (`check-comments.sh` whole-tree, `check-index.sh`, an inert
template) and `.cursor/hooks.json` → `scripts/guard-shell.sh`. A lint ban the
intent names is an entry in the lint config after a measurement, not a paragraph.
As its last step, bootstrap runs `scripts/cleanup-scaffold.sh`, which deletes a
seed only once the root artifact it seeds exists, and keeps the phase templates
that `/setup-tasks` and `/grill-me` read.

### 📕 Influence

Mapped onto this workflow:

| Idea from *On Practice*                                                                                     | How it shows up here                                                                                           |
| ----------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| Knowledge begins in **practice** (contact with the thing); perceptual → rational                            | Hard debugging, failed attempts, and real code changes are the "perceptual" material — not invented principles |
| Rational knowledge grasps **essence / internal relations**, not isolated incidents                          | A check, a lint ban, or a hook refuses the class. A symptom row is the remainder.                              |
| Theory must **return to practice**; practice is the criterion of truth                                      | `make verify` runs the new check. A rule entry that no check can cover still has to pass a cold read.          |
| Oppose **dogmatism** (formulas without practice) and **empiricism** (fragmentary experience without theory) | Don't paste bookish rules that never matched this codebase; don't leave one-off fixes only in chat history     |
| *Practice, knowledge, again practice, and again knowledge* — an ascending spiral                            | Each session adds a check or a hook. `/dialectic-of-cognition` is the turn of that spiral.                     |

Closing line of the essay (the spiral of cognition):

> Discover the truth through practice, and again through practice verify and develop the truth. … Practice, knowledge, again practice, and again knowledge. This form repeats itself in endless cycles, and with each cycle the content of practice and knowledge rises to a higher level.

That is the warrant for treating the verify gate as a product of work on the stack. A check written after a real miss is practice returning as a refusal. A rule file is the remainder.

### 🧰 What `/dialectic-of-cognition` does (summary)

Authority: Rule Maintenance in the installed `general.mdc`. Invoke manually after non-trivial sessions; `/task-3-complete` runs it as part of close-out.

- **Disposition** — Before Mode A, pick the first row in the table above. Write the check, the lint entry, or the hook in this session, and paste the output where it failed. A symptom / cause / fix row is written when that table’s last row is the one that fits. Prose that survives restates no openable command, pin, or path.
- **Mode A** — After qualifying debugging (>5 min, docs consulted, multiple attempts, or non-obvious root cause): the check, lint entry, or hook was already written in disposition. Encode a class only when the table’s last row was the one that fit.
- **Mode B** — After structural code changes: update the map. A map entry may name files, routes, and components. It does not have to pass the class test.
- **Shared** — Prefer refining overlapping entries over proliferating duplicates; propose a human-approved split if a rule file exceeds ~600 lines (earlier if approaching ~550); timestamp `<!-- last-verified: YYYY-MM -->`; review entries older than six months when working in that domain.

If Modes A/B find nothing: *"Nothing to capture — session was routine."*

## 📂 Files and Directories

```
.
├── scripts/
│   ├── install-into.sh ........... 🎯 One-shot installer (absolute project path)
│   ├── upgrade-into.sh ........... ⬆ Existing project → methodology 2, checks, shell guard
│   └── validate-skills.sh ........ 🧪 Structure check for skills, commit format, checklists
├── METHODOLOGY.md ................ 🧠 Why this works; entry points; work loop
├── templates/
│   ├── seeds/ .................... 🌱 readme · gitignore · verify · checks · hooks
│   ├── checklists/ ............... ✅ definition of done · security · observability
│   ├── rules/ .................... 📜 Hub, domain example, file-craft spokes, moment spokes
│   ├── spoke-seeds/ .............. 📎 deprecation.mdc (copied live only for a removal)
│   ├── skills/ ................... 🧩 Grill-me, bootstrap, setup-tasks, plan, execute, complete, dialectic, audit
│   └── phases/ ................... 🗂️ INDEX.md · TXX-template.md · intent-template.md
```

