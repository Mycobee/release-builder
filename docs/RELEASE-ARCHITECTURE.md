# Release architecture: GitHub Actions proposal

Status: draft for discussion. Nothing here is built.

This document shows how ClassicPress releases could run in GitHub Actions
(GHA) instead of in `bin/build.sh` on a maintainer's computer. The idea:
`develop` merges into `main`, a tag starts the release, CI builds and
checks it, and people approve the steps that go public.

## 1. How a release works today

A maintainer runs `bin/build.sh` on their own computer. The script uses
two repositories:

- `ClassicPress` (the source code, tagged `X.Y.Z+dev`)
- `ClassicPress-release` (the built code, tagged `X.Y.Z`)

```mermaid
flowchart TD
    A[Maintainer runs bin/build.sh] --> B[git flow release start in ClassicPress]
    B --> C[Bump version in 3 files]
    C --> D[git flow release finish<br/>signed tag X.Y.Z+dev]
    D --> E[Push ClassicPress]
    E --> F[npm install + grunt build]
    F --> G[Copy build into ClassicPress-release]
    G --> H[git flow release finish<br/>signed tag X.Y.Z]
    H --> I[Push ClassicPress-release]
    I --> J[ssh: update test API]
    J --> K[People test]
    K --> L[Release notes on GitHub and forums]
    L --> M[ssh: update production API]
    M --> N[Zulip, forums, docs sites]
```

Problems:

- The maintainer's computer needs nvm, git-flow-next, ImageMagick, PHP,
  composer, GPG and `ssh` access to the servers.
- The build uses whatever is on that computer, for example an old
  `vendor/` folder. A dry run found a build with a broken
  `ca-bundle.crt` because `vendor/` was missing.
- About 60 steps, most of them prompts.
- Language packs are a separate manual job.

## 2. Proposed branch flow

`develop` stays the place where work goes. A release is a pull request
from `develop` to `main`. When it merges, `main` gets a tag, and the tag
starts the release. `main` then merges back into `develop`, so the
version bump is on both branches.

```mermaid
gitGraph
    commit id: "2.8.0"
    branch develop
    checkout develop
    commit id: "fix A"
    commit id: "fix B"
    commit id: "bump 2.8.1+dev"
    checkout main
    merge develop id: "release 2.8.1" tag: "2.8.1+dev"
    checkout develop
    merge main id: "back-merge 2.8.1"
    commit id: "fix C"
    commit id: "bump 2.8.2+dev"
    checkout main
    merge develop id: "release 2.8.2" tag: "2.8.2+dev"
```

A hotfix starts from `main`, not from `develop`, so it ships only the fix:

```mermaid
gitGraph
    commit id: "2.8.1" tag: "2.8.1+dev"
    branch develop
    checkout develop
    commit id: "new feature"
    checkout main
    branch hotfix/2.8.2
    checkout hotfix/2.8.2
    commit id: "security fix"
    commit id: "bump 2.8.2+dev"
    checkout main
    merge hotfix/2.8.2 id: "hotfix PR" tag: "2.8.2+dev"
    checkout develop
    merge main id: "back-merge"
```

This is the same git flow model as today. CI does the merges and tags
with plain git, so CI does not need the git-flow tool.

## 3. Proposed pipeline

```mermaid
flowchart TD
    subgraph source["ClassicPress repository"]
        A[Release PR: develop to main<br/>version bump in the PR] --> B{Checks pass?<br/>tests, version files}
        B -- no --> A
        B -- yes --> C[Maintainer merges the PR]
        C --> D[Tag X.Y.Z+dev on main]
    end

    subgraph build["Job: build (on the tag)"]
        D --> E[composer install<br/>npm ci<br/>grunt build]
        E --> F[Smoke tests<br/>php -l, version, source unchanged,<br/>check-release-files.pl]
    end

    subgraph release["Job: release"]
        F --> G[Commit build to ClassicPress-release<br/>tag X.Y.Z]
        G --> H[Draft GitHub release<br/>with generated notes]
        G --> T[Build language packs]
    end

    subgraph test["Environment: test"]
        H --> I[Update test API]
        I --> J[People test the release]
    end

    J --> K{{Approval: production<br/>required reviewers}}

    subgraph production["Environment: production"]
        K --> L[Publish GitHub release]
        L --> M[Update production API]
        T --> M
        M --> N[Back-merge main into develop]
    end

    N --> O[People: forum post, Zulip, docs sites]
```

### Jobs

| Job | Starts on | Does | Needs |
|---|---|---|---|
| `release-pr-checks` | Pull request to `main` | Runs the tests. Checks that the version in `package.json`, `package-lock.json` and `version.php` is the same and is new. | Nothing new |
| `tag` | Merge to `main` | Tags `X.Y.Z+dev` | See "Signing" |
| `build` | Tag `X.Y.Z+dev` | `composer install`, `npm ci`, `grunt build`, smoke tests. Uploads the build as an artifact. | Nothing new |
| `release` | `build` passes | Commits the build to `ClassicPress-release`, tags `X.Y.Z`, drafts the GitHub release | A bot token with push access to `ClassicPress-release` |
| `translations` | `build` passes | Builds the language packs for `X.Y` | See [Open questions](#5-open-questions) |
| `test-api` | `release` passes | Updates the test API | Environment `test` |
| `production` | Approval | Publishes the release, updates the production API, back-merges `main` into `develop` | Environment `production` with required reviewers |

### Approval gates

GitHub Environments can stop a job until a named person approves it. We
use one gate, before production. More gates are possible, for example
before the push to `ClassicPress-release`.

```mermaid
sequenceDiagram
    actor M as Maintainer
    participant GH as GitHub (ClassicPress)
    participant CI as GitHub Actions
    participant R as ClassicPress-release
    participant API as ClassicPress APIs
    actor T as Testers

    M->>GH: Open release PR (develop to main)
    GH->>CI: Run checks
    CI-->>GH: Checks pass
    M->>GH: Merge release PR
    CI->>GH: Tag X.Y.Z+dev
    CI->>CI: Build and smoke test
    CI->>R: Commit build, tag X.Y.Z, draft release
    CI->>API: Update test API
    T->>R: Test the draft release
    CI-->>M: Wait for approval (production)
    M->>CI: Approve
    CI->>R: Publish release
    CI->>API: Update production API
    CI->>GH: Back-merge main into develop
    M->>M: Forum post, Zulip, docs sites
```

## 4. What changes for people

| Today | Proposed |
|---|---|
| Install 8 programs and configure `ssh` | Nothing to install |
| Run a 60-step script with prompts | Open and merge a release PR, then approve one step |
| Build on a personal computer | Build on a clean CI runner, the same each time |
| The script stops at the first problem; resume with the progress file | Re-run the failed job |
| Language packs by hand, later | Language packs in the same pipeline |
| Release notes, forum post, Zulip, docs by hand | The same, by hand. Some can come later (see below) |

`bin/build.sh` can stay for a while as a fallback.

## 5. Open questions

1. **Signing.** Today the tags are GPG-signed with a key on the
   maintainer's computer. Options:
   - Keep the key on the computer. The maintainer pushes a signed tag;
     CI starts on that tag. One local command, everything else in CI.
   - Put the key in a GitHub secret, in the `production` environment
     only.
   - Use Sigstore (`gitsign`) with GitHub's identity, with no long-lived
     key.
2. **Version number.** Where does `X.Y.Z` come from? Options: the version
   bump in the release PR (proposed above), a PR label (`patch`,
   `minor`, `major`), or a `workflow_dispatch` input.
3. **API updates.** Today the script runs `ssh` to the servers. Options:
   - A pull request to `ClassicPress-APIs`, like its existing nightly
     workflow. A merge deploys it.
   - The servers check GitHub for new releases on a schedule.
   - `ssh` from CI with a deploy key in the environment.
4. **Push to `ClassicPress-release`.** It needs a token. A GitHub App
   (for example ClassyBot) is better than a personal token.
5. **Language packs.** How do the zips get to the API server today? If
   they can live in `ClassicPress-APIs`, the `translations` job can open
   the same kind of pull request.
6. **Branch protection.** CI must push the tag and the back-merge to
   `main` and `develop`. The bot needs an exception, or the back-merge
   is a pull request.
7. **Later automation.** The forum draft (Discourse API), the Zulip
   message (Zulip API) and the docs sites could move into CI too.

## 6. Steps to get there

1. Agree on this document with the core team.
2. Add `release-pr-checks` and `build` first. They change nothing public
   and run next to `bin/build.sh`.
3. Add `release` with a draft GitHub release, behind an approval.
4. Move the API updates to pull requests.
5. Decide on signing, then let CI make the tags.
6. Add the language packs.
