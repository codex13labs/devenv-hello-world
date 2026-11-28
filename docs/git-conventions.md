# Git conventions

Project commits use Conventional Commits, an English imperative subject, and a
body that explains context, rationale, impact, and verification actually
performed. Every maintained project and educational-branch commit is signed
with the owner's configured SSH signing identity. Release and learning tags are
annotated and signed.

Before committing:

```bash
git diff --check
git diff --cached
task check
git commit -S
git verify-commit HEAD
```

Never disable signing to bypass an unavailable key. Diagnose the key or agent,
leave the work uncommitted, and report the blocker. Do not rewrite published
history, force-push, mirror-push, or indiscriminately push all local refs.

`main` stays linear and usable. Educational conflicts live only on explicit
`lab/git/*` branches. Release publication uses explicit refspecs, and remote
hashes are compared with local hashes after each push. Local cryptographic
validity and GitHub's **Verified** UI are reported independently.
