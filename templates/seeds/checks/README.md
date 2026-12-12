A check is a lesson made repeatable. `make verify` runs every `scripts/checks/*.sh`.
Exit 0 when clean and exit 1 on a violation. Nothing else is a result.
Print `<file>:<line>: <what is wrong>` and then `  fix: <the exact edit>`.
Fail on lines this change added, or on the whole tree when the rule is new and the tree is clean.
Copy `TEMPLATE.sh`, rename it for the rule, and delete its instructions. This directory is checks only.
