---
description: Review a pull request, commit, branch, or working tree and emit a machine-readable status
---

Review $ARGUMENTS for bugs and missing tests. Perform the review directly in the current session; do not delegate it to another agent.

If $ARGUMENTS is `pr`, identify the current pull request with `gh pr view` and review its diff with `gh pr diff`. Otherwise review the named commit, branch, path, or the current uncommitted diff.

Read every changed file in full, not just the diff. Check repository conventions such as AGENTS.md. Focus on correctness, behavior changes, error handling, race conditions, security, platform assumptions, and missing regression tests. Only flag issues you can substantiate with a concrete scenario.

If the arguments include `TOKEN=<value>`, use that value as the status prefix; otherwise use `REVIEW_STATUS`.

Report findings in severity order with file and line references. If there are no issues, write `No issues found.` Then finish with exactly one status line:

<TOKEN>: CLEAN

if there are no findings, or:

<TOKEN>: ISSUES

if there is at least one finding. Do not edit files.
