---
name: review-pr
description: >-
  Use this skill whenever a Pull Request is opened, updated, or ready for review
  or merge in Daayakattai. Delegates an independent code, rules, test, and
  visual review to the pr-reviewer subagent before merging to main.
---

# Review Pull Request (Independent Gate)

Every Pull Request targeting `main` must pass an independent review by the `pr-reviewer` subagent before merging.

## Workflow
1. Ensure all intended changes are committed and pushed to a feature branch, and a Pull Request is open against `main`.
2. Record the PR number, repository (`owner/repo`), head branch name, and exact `headRefOid`.
3. Invoke the `pr-reviewer` subagent via `invoke_subagent`:
   - `TypeName`: `pr-reviewer`
   - `Role`: `Independent PR Reviewer`
   - `Prompt`: Include the PR number, repository, head branch, and `headRefOid`, instructing it to follow its full review rubric (diff audit, secret/hygiene gate, `AGENTS.md` compliance, independent `scripts/check_game.ps1` execution, high-res visual capture inspection if changed, and posting its GitHub review verdict without editing files or merging).
4. Wait for the `pr-reviewer` subagent's report:
   - If **`CHANGES REQUESTED`**: fix every blocking issue on the feature branch, push the updated commits, and re-invoke `pr-reviewer` on the new `headRefOid`.
   - If **`APPROVED`**: report the verdict, test evidence, and PR review link to the user. Only merge after approval (and explicit user confirmation when required).

## Notes
- When the GitHub plugin is authenticated as the same account that opened the PR, GitHub rejects `--approve` (`HTTP 422`). The reviewer posts a structured `--comment` review with `## Independent Reviewer Verdict: APPROVED` / `CHANGES REQUESTED` and notes that a second GitHub account is needed for GitHub's native green Approve check.
