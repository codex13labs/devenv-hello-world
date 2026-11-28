# Lab 01: first signed contribution

Start from `lab/git/first-commit` in your fork. Do not publish personal details
in the exercise data. A public commit still exposes the author name and email
configured in Git; a GitHub `noreply` address is a valid privacy choice.

1. Create your own branch: `git switch -c exercise/first-contribution`.
2. Copy `developer.example.json` to `developer.json`.
3. Replace values with a fictitious display name and message. Choose the
   applicable environment and set `ready` only after validation.
4. Validate and review: `python -m json.tool developer.json` when Python is
   available, then `git diff --check` and `git diff`.
5. Commit with signing enabled:

   ```bash
   git add labs/01-first-contribution/developer.json
   git commit -S -m "docs(lab): add first practice contribution"
   git verify-commit HEAD
   ```

6. Push only to your own fork if desired. No pull request to the canonical
   repository is required.

Recovery: remove the uncommitted copy or switch back to the starting branch.
Never copy credentials, real environment variables, SSH output, or host paths
into this exercise.
