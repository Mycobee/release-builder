#!/usr/bin/env bash
#
# Run bin/build.sh in a Docker container, with all the programs it needs.
#
# Usage: bin/docker-build.sh NEW_VERSION LAST_VERSION [--hotfix] [--dryrun] [--automated]
#
# The container gets only the folders it needs:
#   - this repository
#   - CP_CORE_PATH and CP_RELEASE_PATH from config.sh
#   - your GPG folder (GNUPGHOME, or ~/.gnupg), to sign the release tags
#
# Server steps (ssh) do not work in the container yet. Use a dry run. A real
# run, also with --automated, fails at the update-api-test step.

set -e

IMAGE_NAME="classicpress-release-builder"
CONTAINER_HOME="/home/builder"

__main() {
	__go_to_repository_root
	__load_config
	__find_gpg_folder
	__find_git_identity
	__build_image
	__run_build "$@"
}

__go_to_repository_root() {
	cd "$(dirname "$0")/.."
	REPOSITORY_PATH="$PWD"
}

# Read the repository paths from config.sh, to mount them
__load_config() {
	if [ ! -f config.sh ]; then
		echo "config.sh not found. Copy sample-config.sh to config.sh first." >&2
		exit 1
	fi
	. ./config.sh
}

__find_gpg_folder() {
	GPG_FOLDER="${GNUPGHOME:-$HOME/.gnupg}"
	if [ ! -d "$GPG_FOLDER" ]; then
		echo "GPG folder '$GPG_FOLDER' not found. Set GNUPGHOME." >&2
		exit 1
	fi
}

# The commits that are not made by the release bot use your git name
__find_git_identity() {
	GIT_NAME="$(git config user.name)"
	GIT_EMAIL="$(git config user.email)"
}

__build_image() {
	echo "Building the $IMAGE_NAME image. The first build takes some minutes."
	docker build --progress=plain --tag "$IMAGE_NAME" .
}

__run_build() {
	docker run --rm --interactive --tty \
		--user "$(id -u):$(id -g)" \
		--env GIT_AUTHOR_NAME="$GIT_NAME" \
		--env GIT_AUTHOR_EMAIL="$GIT_EMAIL" \
		--env GIT_COMMITTER_NAME="$GIT_NAME" \
		--env GIT_COMMITTER_EMAIL="$GIT_EMAIL" \
		--volume "$REPOSITORY_PATH:$REPOSITORY_PATH" \
		--volume "$CP_CORE_PATH:$CP_CORE_PATH" \
		--volume "$CP_RELEASE_PATH:$CP_RELEASE_PATH" \
		--volume "$GPG_FOLDER:$CONTAINER_HOME/.gnupg" \
		--workdir "$REPOSITORY_PATH" \
		"$IMAGE_NAME" \
		bin/build.sh "$@"
}

__main "$@"
