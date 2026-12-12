#!/usr/bin/env bash
# A check is a lesson made repeatable. Copy this file, rename it for the rule
# it enforces, delete these lines, and add it to scripts/checks/.
#
# Contract, all three parts:
#   1. Exit 0 clean, exit 1 on a violation. Nothing else is a result.
#   2. Print <file>:<line>: <what is wrong>.
#   3. Print "  fix: <the exact edit that makes it pass>".
# A check that cannot name its fix is prose with an exit code.
#
# Scope: fail only on what this change introduced, or on the whole tree when
# the rule is new and the tree is already clean. A check that fails on 300
# legacy lines is disabled within a week.
set -euo pipefail
