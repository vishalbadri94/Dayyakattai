---
name: review-pr
description: >-
  Use this skill whenever a Pull Request is opened, updated, or ready for review
  or merge in Daayakattai. Delegates the full PR lifecycle (review, test,
  targeted fixes pushed to the PR branch, GitHub approval, and pre-merge
  verification summary for the user) to the independent pr-reviewer subagent
  before merging to main.
---

# Review Pull Request (Independent Gate)

Whenever a Pull Request is opened or updated targeting `main`, delegate the review lifecycle to the independent `pr-reviewer` subagent and obtain **explicit user confirmation** with a complete verification summary before merging.

## Workflow
1. Ensure all intended changes are committed and pushed to a feature branch, and a Pull Request is open against `main`.
2. Record the PR number, repository (`owner/repo`), head branch name, and exact `headRefOid`.
3. Invoke the `pr-reviewer` subagent via `invoke_subagent`:
   - `TypeName`: `pr-reviewer`
   - `Role`: `Independent PR Reviewer`
   - `Prompt`: Include the PR number, repository, head branch, and `headRefOid`. Instruct it to execute its 6-stage lifecycle: audit the diff and rules, run `scripts/check_game.ps1` independently, inspect changed captures at high resolution, apply and push minimal targeted fixes to the PR branch if needed (re-verifying afterwards), post its GitHub review verdict/approval (using `--body-file` or `gh api --input -` on Windows), and return a complete **Pre-Merge Verification Summary** without merging.
4. Wait for the `pr-reviewer` report:
   - If **`CHANGES REQUESTED`** (e.g., product decision or unresolvable blocker): share the findings with the user before making changes or re-running review.
   - If **`APPROVED`**: present the complete **Pre-Merge Verification Summary** (PR URL, final SHA, all changes + reviewer fixes, test evidence log, visual inspection notes, review link, and unverified scopes) and **ask the user to confirm merging**.
5. **Only after explicit user confirmation**, merge the PR (`gh pr merge <PR> -R <owner/repo> --merge --delete-branch`), then sync local `main` and delete the merged local branch.

## Notes
- When the GitHub plugin is authenticated as the same account that opened the PR, GitHub rejects `--approve` (`HTTP 422`). The reviewer posts a structured `--comment` review headed with `## Independent Reviewer Verdict: APPROVED` / `CHANGES REQUESTED` and notes that a second GitHub account is needed for GitHub's native green Approve check.
