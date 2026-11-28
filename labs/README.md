# Learning labs

These labs use real Git objects while keeping intentionally divergent history
away from `main`. Work in a fork: the canonical repository is a reference, not
a collection point for learner data.

| Lab                | Starting branch         | Outcome                                             |
| ------------------ | ----------------------- | --------------------------------------------------- |
| First contribution | `lab/git/first-commit`  | Create and sign a small JSON contribution           |
| Merge conflict     | `lab/git/conflict-base` | Reproduce and safely abort a deterministic conflict |

The signed `learning/*` tags expose coherent implementation checkpoints. See
[checkpoints](checkpoints.md) before checking out an old tag: earlier snapshots
are intentionally incomplete and should not be treated as current releases.

Future branching, rebase, cherry-pick, revert, bisect, pull-request, debugging,
and failing-test labs remain backlog items. Empty branches are deliberately not
published.
