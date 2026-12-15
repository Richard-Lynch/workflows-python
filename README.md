# ci

Reusable GitHub Actions workflows for repos generated from
template-python-app. Callers pin an exact tag (`@vX.Y.Z`).

| ID | Workflow | What |
| --- | --- | --- |
| W1 | `python.yml` | `make <target>` (default `check`) in the caller's devcontainer; optional interpreter matrix (`make test-on`); optional prod-image smoke test |
| W2 | `build.yml` | `make build` in the devcontainer; uploads artifact `dist` |
| W3 | `drift.yml` | `make drift` (copier check-update) in the devcontainer |

Every gate step runs inside the caller's committed `.devcontainer/devcontainer.json` via
`devcontainers/ci`, the same build path the editor uses (RULE-0077). `UV_LOCKED=1` makes any
stale `uv.lock` fail rather than be rewritten.

## Inputs

`python.yml` takes `target` (default `check`): the make target the gate job runs, via `make "$TARGET"`
(passed through env, not interpolated into the script). The job is named `make <target> (devcontainer)`,
so the required-check name changes with it: with the default, `make check (devcontainer)`; callers that
set another target must update their ruleset's required check. Other inputs: `python-versions`, `smoke`,
`fetch-depth`, `audit` and `image`.

## One caller per stack (v3.2)

template-core repos call `python.yml` once per stack (template-core#35), each with its own target:
the core's `core.yml` runs `make check-core` with `fetch-depth: 0` (its gitleaks scan reads the whole
history) and `audit: ''` (no locked dependencies, no audit job), and owns the image cache; each stack's
caller runs `make <stack>-check` and `make <stack>-audit` with `image: false`, so the devcontainer image
is pushed once per merge. `audit` names the audit job's make target like `target` names the gate's (the
job is `make <audit> (devcontainer)`); the defaults (`audit`, `image: true`) leave v3.1 callers
unchanged (minor).

Compose-based devcontainers (`dockerComposeFile`) are supported: `devcontainer-run` passes `imageName`
and `push` to `devcontainers/ci` and never `cacheTo`, which breaks compose configs.

## The gate reads its pull request (v4)

The `gate` job holds `pull-requests: read` besides `contents: read, packages: read`: devkit-core's
`dk release check-fragments` (template-core#117, in a library's `make check-core`) runs in the
devcontainer with no `GITHUB_EVENT_PATH`, so it asks `gh api repos/<repo>/commits/<sha>/pulls` for
the PR whose merge commit it is checking, and a private repo's token answers that only with this
permission. A reusable workflow's job cannot hold more than its caller grants, and GitHub refuses
to start the run otherwise, so **every caller of `python.yml` must add `pull-requests: read` to its
`permissions`** (template-core's `core.yml` and `<stack>.yml` callers do from the release that
takes this one). That makes it a major: a caller granting only `contents: read, packages: write`
fails to start.

## Library layouts (v3.1)

`devcontainer-run` runs `python3 tools/dev.py env` first when that file exists, so compose devcontainers
can use strict `${VAR:?}` guards. `build.yml` detects the layout: v2 (`dk python release status|notes`
in the dev image, artifact `python/dist/`) or, when `tools/release.py` exists at the root, the v1
layout (`dist/`). Release status and notes are written to files inside the devcontainer and read back
on the runner. v3.1.0 is additive (minor); v1-layout callers keep working.

## Versioning

Callers pin EXACT tags (`@vX.Y.Z`); Renovate bumps them. There are no floating major tags. v3.0.0 is
breaking: floating majors are retired and the gate job name is now `make <target> (devcontainer)`.

## Releasing

`make release VERSION=vX.Y.Z [ARGS=--dry-run]` on the host (the `release` skill drives it; devkit-core's
`dk release tag` at the Makefile's `DEVKIT_CORE_REF`), after
the change is squash-merged and main is green. The workflows pin this repo's own action by commit,
so it takes two passes: the first opens a PR pointing every self-pin at the feature commit; once
that is squash-merged, the second tags the merge commit (annotated) and pushes it. It refuses
unless main is clean, at origin and green, the version is newer than the last tag, and a reusable
workflow or the action changed (`.github/release-rules.json`; never this repo's own `lint.yml`): a template
update merged here never releases it (no update cycles).

## Visibility

Public: generic workflow config, no secrets. Callers' online zizmor audits (run with their own read-only
token) must be able to resolve the pinned tag here.

## Pins

Third-party actions are SHA-pinned (version in a comment); `zizmor.yml` allows ref-pins only for
`code-is-magic/*`. Check: `zizmor --offline .github/workflows` and `actionlint`.

## Owner

The GitHub owner is named in one place, `OWNER` in `tools/owner.py`, and spelt out only in the files
its `FILES` list holds (the workflows' pins of this repo's own action, the Makefile's devkit-core pin,
the Renovate preset, the zizmor policy, this README). `make lint` fails on an owner literal anywhere
else. Actions does not follow repo redirects for `uses:`, so moving the repo to another owner is
`python3 tools/owner.py set <new-owner>` in a PR merged right after the transfer, then a release.

## Owner

The GitHub owner is named in one place, `OWNER` in `tools/owner.py`, and spelt out only in the files
its `FILES` list holds (the workflows' pins of this repo's own action, the Makefile's devkit-core pin,
the Renovate preset, the zizmor policy, this README). `make lint` fails on an owner literal anywhere
else. Actions does not follow repo redirects for `uses:`, so moving the repo to another owner is
`python3 tools/owner.py set <new-owner>` in a PR merged right after the transfer, then a release.

## Working here

`make` lists the targets. `make lint` is exactly what CI runs; `make repo-check` / `make repo-apply`
diff and apply the rulesets and settings in `.github/` (the same `tools/repo.py` every repo carries).
