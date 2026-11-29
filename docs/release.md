# Release procedure

## Candidate gate

1. Run frozen setup, `task check`, Doctor tests, real MySQL integration, smoke,
   browser acceptance, REUSE, ShellCheck, actionlint, Compose validation, a
   no-cache Docker build, and an isolated Dev Container lifecycle.
2. Generate sanitized Doctor reports and verify their schemas and revision.
3. Verify every commit reachable from intended branches and every intended tag
   cryptographically with a temporary allowed-signers file.
4. Inventory and remove only owned test resources; compare with the baseline.
5. Create annotated signed `learning/09-complete` and `v0.1.0-rc.1` tags.
6. Push `main`, the four lab branches, and each intended tag with explicit
   refspecs and no force. Compare local and remote object IDs.
7. Inspect remote CI and GitHub signature presentation when authenticated
   access makes them observable.
8. Produce and validate the ignored review archive.

## Stable gate

`v0.1.0` additionally requires the primary WSL + real VS Code GUI workflow,
agent and port forwarding, Windows-browser/watch acceptance, passing observable
remote CI, and GitHub **Verified** evidence. Windows Native and Podman may remain
explicitly alternate/experimental, but no critical blocker may remain.

When all evidence exists, update tracked release evidence if necessary, create
the stable annotated signed tag, push that one explicit ref, and verify its
remote object and peeled commit. Do not move or replace published tags. This
iteration does not create a GitHub Release or deploy a service.

E1.2 was squash-merged through the protected workflow after all four required
checks passed. The reference-baseline documentation and dependency-action
updates must follow the same workflow. Create the annotated, signed
`v0.1.0-rc.2` tag only from the resulting eligible `main` commit, verify its
peeled commit locally and through the remote, and never move the published tag.

## Recommended GitHub settings

For `main`, the owner should enable a ruleset requiring pull requests, passing
CI checks, linear history, and signed commits; block force pushes and deletion.
Require review for workflow-file changes and keep Actions permissions read-only
by default. Enable Dependabot alerts and secret scanning where the repository
plan supports them. Apply settings only after the initial refs are published;
this project does not change organization or repository settings itself.
