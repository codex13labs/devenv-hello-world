# Lab 01: first signed contribution

Run every command below from the repository root. Start from the tutorial
revision named by the publication in your own fork (for the maintained
exercise, use the current `main` until a newer release candidate is named).
Create a new branch for your work:

```bash
git fetch origin main
git switch --detach origin/main
git switch -c exercise/first-contribution
```

`lab/git/first-commit` remains an immutable v0.1 historical checkpoint and its
original commands are preserved for publications that explicitly reference
that revision. It is not silently moved to pick up this maintained exercise.

Open `devenv-hello-world.code-workspace`, reopen it in the Dev Container, and
confirm `pwd` prints `/workspaces/devenv-hello-world`. Do not publish personal
details in the exercise data. A public commit still exposes the author name and
email configured in Git; a GitHub `noreply` address is a valid privacy choice.

1. Copy the template from the repository root:

   ```bash
   cp labs/01-first-contribution/developer.example.json \
     labs/01-first-contribution/developer.json
   ```

2. Replace the example values with a fictitious display name and message.
   Choose one of `windows-native`, `wsl`, `linux`, or `devcontainer`, and leave
   `ready` as `false` until validation succeeds.
3. Validate with the project-owned Node.js runtime inside the Dev Container:

   ```bash
   task lab:validate
   ```

4. Set `ready` to `true`, validate again, and review exactly what changed:

   ```bash
   task lab:validate
   git diff --check
   git diff -- labs/01-first-contribution/developer.json
   ```

5. Confirm the signing identity before creating the commit:

   ```bash
   git config --get user.name
   git config --get user.email
   git config --get user.signingkey
   git add labs/01-first-contribution/developer.json
   git diff --cached --check
   git diff --cached
   ```

   If privacy matters, configure a GitHub-provided `noreply` address before
   committing. Never put a real name or email inside `developer.json`.

6. Create and verify the signed commit:

   ```bash
   git commit -S -m "docs(lab): add first practice contribution"
   git verify-commit HEAD
   git log -1 --show-signature
   ```

7. Push only to the corresponding branch in your personal fork if desired:

   ```bash
   git remote -v
   git push -u origin exercise/first-contribution
   ```

   Before pushing, verify that `origin` is your fork, not
   `codex13labs/devenv-hello-world`. Do not open an upstream pull request for
   this exercise. On your fork, inspect the commit page and record whether
   GitHub shows **Verified**; local cryptographic validity and GitHub's badge
   are distinct checks.

Recovery before committing: remove only the exercise copy with
`rm labs/01-first-contribution/developer.json`. After committing, switch back
with `git switch -`. Never copy credentials, real environment variables, SSH
output, or host paths into this exercise.
