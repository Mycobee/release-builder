# `--automated` notes

Open concerns for the `--automated` flag. Resolve or delete this file
before the branch goes upstream.

## Not tested yet
- No full release run. Only the step flow (in a test harness) is tested.
- Do one full `--automated --dryrun` run on a maintainer machine first.

## Design questions
- Flag name: `--automated` (from the plan). `--automatic` is the other
  option.
- `--automated` works for any release. The code does not check the
  release type. The README should suggest it for patch releases only.
- The forum draft URL (`release-changelog-forums-draft`) is skipped in an
  automated run. The GitHub release text needs it later, so the finish
  run asks for it first.
- The finish run walks all steps again from the top. It asks the skipped
  steps in script order, not in the order a person does them.
- `--automated` needs the fixes on the branch before the run. A hotfix
  that needs a cherry-pick during the run uses interactive mode.

## Dependencies
- This branch includes #14, #15, #16, #17 and #18 as merges. Rebuild it
  on `main` after those PRs are merged.
- The nvm resume fix (commit "Run nvm install and nvm use again when a
  release resumes") is a bug in upstream too. Send it as its own PR.

## Local setup
- `build.sh` needs nvm (`~/.nvm/nvm.sh`). Maintainers who use mise or
  another Node manager must install nvm. `bin/docker-build.sh` avoids this.
- git-flow-next needs `git flow init` one time in each repository. The
  README does not say this.
- The Docker container has no server access, so the `ssh` steps fail in a
  real (not dry) run.
- The container installs Node from `.nvmrc` on each run, because nothing
  is cached between runs.

## Not done
- README section for `--automated`.
- Translation packs (Phase 3) are not part of the automated run yet.
