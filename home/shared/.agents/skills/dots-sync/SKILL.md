---
name: dots-sync
description: Sync dots across my machines with `dots push` and `dots pull`.
disable-model-invocation: true
---

# Sync my machines

1. Identify the source and the machines Nik wants to update. Ask if the direction is unclear.
   Use Rex or a trusted SSH connection over Tailscale. Check each machine’s identity. With Git
   alone, leave the pull pending on each machine you can’t reach.
2. Compare each reachable checkout at `${DOTS_DIR:-$HOME/repos/nikbrunner/dots}` with GitHub.
   Check local edits, unpublished commits and the requested result. Stop for staged work, a dirty
   receiver or divergent history. Skip work that’s already done.
3. Show the direction, changes and follow-up work. Account for chores: `dots push` can commit whole
   files and clean sessions. `dots pull` installs packages and updates other repos. Stop if either
   command would include unrelated edits or commits.
4. Ask once before making changes unless Nik already approved this exact plan. Include any new
   commit in the same approval. On decline, go straight to the final report. Use `nbr-git-commit` for the approved
   changes before chores run. Leave existing staged work alone.
5. Run `dots push` once on the source if there’s something to publish. Check the GitHub commit.
   On each reachable destination, review incoming changes and run `dots pull` if needed. Pull
   even at the same commit if setup needs repair. Answer prompts only as approved. Never
   auto-stash, reset or force-push. Check output and exit status. Stop on errors or changed scope.
   Inspect an uncertain write before doing anything else. Never retry it over another connection.
6. Finish only the setup each machine needs. Check the affected link, active version or service
   on each platform where it applies.

## Final report

End every run with one table, even if nothing changed, Nik declined, or a step failed or stopped.
Include a row for GitHub and one for each selected machine, including the source and offline machines.

Use these columns: **Location | Branch and short commit | Working tree | Result | Next step**.
Check GitHub’s current `main` directly with `git ls-remote origin refs/heads/main`. Its working tree
is `n/a`. On each reachable machine, report whether the checkout is clean and name any local edits.
State what changed or what you checked. Mark unchecked facts `unknown` and name any pending action.
