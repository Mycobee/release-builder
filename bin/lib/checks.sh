# Commands that the release steps run. Each check stops the release if it
# finds a problem.

# Stop if a version bump did not change a file
check_version_bump() {
	for file in package.json package-lock.json src/wp-includes/version.php; do
		if ! grep -qF "$VERSION+dev" "$file"; then
			echo "Version bump failed: '$VERSION+dev' not found in $file" >&2
			exit 1
		fi
	done
}

# Stop if a PHP file in the build has a syntax error
check_php_syntax() {
	for file in $(find . -name '*.php' -not -path './.git/*'); do
		if ! php -l "$file" > /dev/null; then
			echo "PHP syntax error in $file" >&2
			exit 1
		fi
	done
}

# Stop if the build does not have the release version
check_build_version() {
	if ! grep -qF "\$cp_version = '$VERSION';" wp-includes/version.php; then
		echo "wp-includes/version.php does not have version '$VERSION'" >&2
		exit 1
	fi
}

# Commit and tag as the release bot
git_as_release_bot() {
	GIT_COMMITTER_NAME='ClassyBot Releases' \
	GIT_COMMITTER_EMAIL='bots@classicpress.net' \
	GIT_AUTHOR_NAME='ClassyBot Releases' \
	GIT_AUTHOR_EMAIL='bots@classicpress.net' \
	git "$@"
}
