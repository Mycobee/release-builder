# Arguments, config and checks before the release starts.

VERSION_PATTERN='^[0-9]+\.[0-9]+\.[0-9]+$'
USAGE="Usage : bin/build.sh NEW_VERSION LAST_VERSION [--hotfix] [--dryrun] [--automated]"
REQUIRED_CONFIG="CP_CORE_PATH CP_RELEASE_PATH CP_PUBLIC GPG_KEY_ID CP_API CP_API_TEST DRAFT_SUBFORUM_URL"
REQUIRED_PROGRAMS="git nvm magick php"

__set_sed_command() {
	if [[ "$OSTYPE" == "linux-gnu"* ]]; then
		SED_COMMAND="sed"
	elif [[ "$OSTYPE" == "darwin"* ]]; then
		SED_COMMAND="gsed"
	else
		echo "Sorry, this script hasn't been tested on your OS platform"
		exit 1
	fi
}

__go_to_repository_root() {
	cd "$(dirname "$0")/.."
}

__load_config() {
	. ~/.nvm/nvm.sh --no-use
	. config.sh
}

__read_arguments() {
	VERSION="$1"
	LAST_VERSION="$2"
	RELEASE_TYPE="release"
	RUN_TYPE=""
	AUTOMATED=0

	# The optional arguments come after the two version numbers
	for arg in "${@:3}"; do
		if [ "$arg" = --hotfix ]; then
			RELEASE_TYPE="hotfix"
		elif [ "$arg" = --dryrun ]; then
			RUN_TYPE="dryrun"
		elif [ "$arg" = --automated ]; then
			AUTOMATED=1
		else
			echo "Unknown argument '$arg'. Allowed: --hotfix, --dryrun, --automated" >&2
			exit 1
		fi
	done
}

__check_config() {
	for name in $REQUIRED_CONFIG; do
		if [ -z "${!name}" ]; then
			echo "$name variable not set!" >&2
			exit 1
		fi
		if [[ "$name" = *PATH ]] && [ ! -d "${!name}" ]; then
			echo "$name config directory does not exist!" >&2
			exit 1
		fi
	done
}

# Versions must look like 1.2.3
__check_versions() {
	if ! [[ "$VERSION" =~ $VERSION_PATTERN ]]; then
		echo "NEW_VERSION '$VERSION' must look like 1.2.3" >&2
		__print_usage
		exit 1
	fi
	if ! [[ "$LAST_VERSION" =~ $VERSION_PATTERN ]]; then
		echo "LAST_VERSION '$LAST_VERSION' must look like 1.2.3" >&2
		__print_usage
		exit 1
	fi
}

__print_usage() {
	echo "$USAGE" >&2
	echo "See   : $GITHUB_URL_RELEASE/releases" >&2
}

__check_programs() {
	for program in $REQUIRED_PROGRAMS $SED_COMMAND; do
		if ! type -t "$program" > /dev/null; then
			echo "Program/function \`$program\` not found, make sure it is installed!" >&2
			exit 1
		fi
	done

	if ! ( git flow 2>&1 | grep -q 'git-flow-next' ); then
		echo '`git-flow-next` not found, make sure it is installed!' >&2
		exit 1
	fi
}

__check_gpg_key() {
	if ! gpg --list-keys "$GPG_KEY_ID" > /dev/null; then
		echo "GPG key ID '$GPG_KEY_ID' is not valid!" >&2
		exit 1
	fi
}

# The progress file lists the steps that are done. An automated run also
# writes the skipped file: the steps that a person must do later.
__set_up_progress_files() {
	file_prefix="$PWD/$VERSION"
	if [ "$RUN_TYPE" = dryrun ]; then
		file_prefix="$file_prefix.dryrun"
	fi
	PROGRESS_FILE="$file_prefix.progress"
	SKIPPED_FILE="$file_prefix.skipped"

	if [ "$AUTOMATED" = 1 ]; then
		rm -f "$SKIPPED_FILE"
	fi
}
