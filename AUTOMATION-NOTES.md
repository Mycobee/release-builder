# `--automated` notes

Open concerns for the `--automated` flag. Resolve or delete this file
before the branch goes upstream.

## Not tested yet
- No full release run. Only the patch guard (against real upstream tags)
  and the step flow (in a test harness) are tested.
- Do one full `--automated --dryrun` run on a maintainer machine first.

## Design questions
- Flag name: `--automated` (from the plan). `--automatic` is the other
  option.
- The tag check runs `git ls-remote` on `origin` in `CP_CORE_PATH`. It
  needs `origin` to be upstream. A checkout with a fork as `origin` fails
  the check.
- The forum draft URL (`release-changelog-forums-draft`) is skipped in an
  automated run. The GitHub release text needs it later, so the finish
  run asks for it first.
- The finish run walks all steps again from the top. It asks the skipped
  steps in script order, not in the order a person does them.
- `--automated` needs the fixes on the branch before the run. A hotfix
  that needs a cherry-pick during the run uses interactive mode.

## Dependencies
- This branch includes #15, #16, #17 and #18 as merges. Rebuild it on
  `main` after those PRs are merged.
- #14 (local grunt) is not included. Check for conflicts after it merges.

## Not done
- README section for `--automated`.
- Translation packs (Phase 3) are not part of the automated run yet.
