#!/usr/bin/env bash
#
# Build a ClassicPress release, one step at a time.
#
# Usage: bin/build.sh NEW_VERSION LAST_VERSION [--hotfix] [--dryrun] [--automated]
#
# Each step has a name, for example 'dev-fetch-origin'. When a step is done,
# its name goes into the progress file, for example 2.8.2.progress. If the
# script stops, run it again with the same arguments. It continues after the
# last step that is done.
#
# The steps are in bin/lib:
#   setup.sh            arguments, config and checks before the release
#   step-runner.sh      wait_cmd, wait_action, wait_input and the progress file
#   checks.sh           checks that stop a bad release
#   steps-prepare.sh    release banner and forum draft
#   steps-source.sh     source release in the ClassicPress repository
#   steps-release.sh    build and release in the ClassicPress-release repository
#   steps-publish.sh    testing, release notes, production and docs
#   summary.sh          messages at the end of a run

set -e

GITHUB_URL_CORE="https://github.com/ClassicPress/ClassicPress"
GITHUB_URL_RELEASE="https://github.com/ClassicPress/ClassicPress-release"
FORUM_RELEASE_NOTES_URL="https://forums.classicpress.net/c/announcements/release-notes"
LIB_DIR="$(dirname "$0")/lib"

. "$LIB_DIR/setup.sh"
. "$LIB_DIR/step-runner.sh"
. "$LIB_DIR/checks.sh"
. "$LIB_DIR/steps-prepare.sh"
. "$LIB_DIR/steps-source.sh"
. "$LIB_DIR/steps-release.sh"
. "$LIB_DIR/steps-publish.sh"
. "$LIB_DIR/summary.sh"

__main() {
	__set_sed_command
	__go_to_repository_root
	__load_config
	__read_arguments "$@"
	__check_config
	__check_versions
	__check_programs
	__check_gpg_key
	__set_up_progress_files

	__make_release_banner
	__draft_forum_post

	__start_source_release
	__bump_source_version
	__finish_source_release
	__publish_source_release

	__build_release
	__commit_release
	__check_release
	__finish_release
	__publish_release_to_test_api

	# An automated run stops here. Testing and production need a person.
	if [ "$AUTOMATED" = 1 ]; then
		__print_automated_summary
		__print_dryrun_cleanup
		return
	fi

	__test_release
	__publish_release_notes
	__publish_release_to_production_api
	__announce_release
	__update_docs

	__print_dryrun_cleanup
	echo "RELEASE COMPLETE!"
}

__main "$@"
