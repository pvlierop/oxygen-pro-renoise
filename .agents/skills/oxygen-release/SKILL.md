---
name: oxygen-release
description: >
  Make a new release of the Oxygen Pro for Renoise tool: bump the version, update the changelog,
  merge through a pull request, then tag v<version> so GitHub builds the .xrnx and creates the
  release. Use when the user asks to release, publish or tag a version.
---

# Releasing Oxygen Pro for Renoise

A release is a tag `v<version>` on `main`. `.github/workflows/release.yml` then builds the `.xrnx`
and creates the GitHub release, with the matching `CHANGELOG.md` section as the notes. The tag must
equal `<Version>` in `manifest.xml` (`v0.82` needs `<Version>0.82</Version>`), or the workflow stops.

## Steps

1. Work on a branch. Make sure `main` has everything that should be in the release.
2. In the branch: set `<Version>` in `manifest.xml` (a number such as `0.82`, **not** `0.8.2`) and
   add a `## 0.82` section at the top of `CHANGELOG.md`. The notes of the release are exactly this
   section, so list everything that changed since the last release there, also changes from earlier
   unreleased versions.
3. `tests/run.sh` must pass. Open a pull request, wait for the `checks` job, squash merge.
4. Sync local `main`: `git switch main && git pull`.
5. Tag and push: `git tag -a v0.82 -m "Oxygen Pro for Renoise 0.82" && git push origin v0.82`.
6. Check: `gh run list --limit 3` (the `release` run), then
   `gh release view v0.82 --json assets` shows `com.pvlierop.OxygenPro_V0.82.xrnx`.

## Undo

- Delete the tag: `git push origin :refs/tags/v0.82` and `git tag -d v0.82`.
- Delete the release: `gh release delete v0.82`.
- Then fix the cause and tag again.

## Notes

- Never tag a commit that is not on `main`.
- The owner decides when to release. Ask before tagging.
- Do not change git config. Commits use the GitHub no-reply email.
