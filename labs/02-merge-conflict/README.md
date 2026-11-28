# Lab 02: deterministic merge conflict

Three published branches share one signed base:

- `lab/git/conflict-base` contains this fixture and instructions;
- `lab/git/conflict-left` changes the greeting one way;
- `lab/git/conflict-right` changes the same line another way.

Use a disposable clone so the demonstration cannot disturb normal work:

```bash
git clone git@github.com:codex13labs/devenv-hello-world.git conflict-lab
cd conflict-lab
git switch --detach origin/lab/git/conflict-left
git merge --no-commit origin/lab/git/conflict-right
git status --short
git diff --check
git merge --abort
```

The merge must report a content conflict in `greeting.txt`; that nonzero merge
exit is the expected result. After `git merge --abort`, the worktree must be
clean. To practise resolution instead, create a local branch, edit the conflict
markers into one intended sentence, stage the file, and create your own signed
commit. The divergent example branches are never merged into `main`.

The exact base hash is recorded in the release review package because it is not
known until the signed documentation commit exists.
