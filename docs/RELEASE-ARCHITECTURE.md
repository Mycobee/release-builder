# Releases in GitHub Actions

Draft for discussion. Nothing is built.

Today a maintainer runs `bin/build.sh` on their own computer. It has
about 60 steps and needs many programs. This proposal moves the release
into GitHub Actions.

## The idea

1. Merge `develop` into `main` with a release PR.
2. The merge tags the release.
3. CI builds and checks it.
4. A maintainer approves it.
5. CI publishes it.

## Branches

```mermaid
gitGraph
    commit id: "2.8.0"
    branch develop
    commit id: "fix A"
    commit id: "fix B"
    checkout main
    merge develop id: "release PR" tag: "2.8.1"
    checkout develop
    commit id: "fix C"
    checkout main
    merge develop id: "next release PR" tag: "2.8.2"
```

## Pipeline

```mermaid
flowchart LR
    A[Release PR<br/>develop to main] --> B[Tag]
    B --> C[Build and check]
    C --> D[Test release]
    D --> E{Approve?}
    E -- yes --> F[Publish]
```

## Open questions

1. **Signing.** Today the tags are signed with a key on a maintainer's
   computer. Does the key go into GitHub, or does a maintainer still sign
   the tag?
2. **Servers.** Today the script logs in to the API servers. Can CI
   update them, for example with a pull request to `ClassicPress-APIs`?
3. **Version number.** Does it come from the release PR, or from a
   button in GitHub Actions?
