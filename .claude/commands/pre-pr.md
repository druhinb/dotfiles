---
description: Fresh-context adversarial review of a branch's new code before its PR is opened or updated
---
Review the code a PR reviewer has not yet seen, before a PR is opened or new commits are pushed to one.

Input: $ARGUMENTS (optional base ref; default: the PR's base from `gh pr view --json baseRefName`, else the repository's default branch)

1. Pick the range to review.
   - New PR: the whole branch against its base. In a stack, the base is the branch below, not main.
   - Open PR: only what is new since the reviewed head, `origin/<branch>..HEAD`. Use the whole branch only when the new commits rewrite most of it.
   - Rebase or restack with no new code: no critic. Show that each PR's patch is unchanged (`git diff <old-base> <old-head>` against `git diff <new-base> <new-head>`, ignoring `index` and `@@` lines), then run the checks on each branch head and on any commit that needed a conflict resolution.
2. Spawn one `ship-critic` with ONLY the range, the PR body, and a one-paragraph statement of what the branch is for. Do not pass your own reasoning, rubric, or what you believe is already fine: a reviewer anchored on the author's view misses what the author missed. Tell it there is no rubric and to grade the change set against step 3 of its instructions. For a stack, give one critic every PR with new code, in a single prompt.
3. Fix every blocker and major finding, adding a regression test where the repository allows it. For a finding you decline, write down why; that note goes into the PR reply.
4. Run the critic a second time only when a fix was for a blocker, or changed behavior beyond a few dozen lines. A fix proven by a test that fails without it needs no second round.
5. Report what was fixed (commit SHAs), what was declined and why, and the checks that ran.
