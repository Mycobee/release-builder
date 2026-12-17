# Steps in the ClassicPress repository (CP_CORE_PATH): tag the source
# release as <version>+dev and publish it.

__start_source_release() {
	wait_cmd '' \
		cd "$CP_CORE_PATH"

	wait_cmd 'dev-fetch-origin' \
		git fetch origin
	wait_cmd 'dev-update-main' \
		git checkout origin/main -B main
	wait_cmd 'dev-update-develop' \
		git checkout origin/develop -B develop

	wait_cmd 'dev-release-start' \
		git flow $RELEASE_TYPE start $VERSION+dev

	# An automated run needs the fixes on the branch before it starts
	wait_action --not-needed-if-automated 'dev-apply-fixes' \
		'if there are any security fixes or bugfixes (for a hotfix release not' \
		'based on the `develop` branch), backport them now (in a new shell)' \
		'e.g. `git cherry-pick abcde` or `bin/backport-wp-commit.sh -c 12345`'
}

__bump_source_version() {
	wait_cmd 'dev-version-bump-package-json' \
		$SED_COMMAND -ri \
		"s#^(\s+\"version\": )\"[^\"]+\",\$#\\1\"$VERSION+dev\",#" \
		package.json

	wait_cmd 'dev-version-bump-package-lock-json' \
		$SED_COMMAND -ri \
		"s#^(\s+\"version\": )\"[^\"]+(\+dev\"),\$#\\1\"$VERSION\2\,#" \
		package-lock.json

	wait_cmd 'dev-version-bump-version-php' \
		$SED_COMMAND -ri \
		"s#^(\\\$cp_version = )'[^\']+';\$#\\1'$VERSION+dev';#" \
		src/wp-includes/version.php

	wait_cmd 'dev-version-check' \
		check_version_bump

	git diff

	# An automated run trusts check_version_bump
	wait_action --not-needed-if-automated 'dev-version-inspect' \
		"inspect above output:" \
		"verify version updated to '$VERSION+dev' in package.json, package-lock.json and version.php" \
		"with no other changes"

	wait_cmd 'dev-version-git-add' \
		git add package.json package-lock.json src/wp-includes/version.php

	wait_cmd 'dev-version-git-commit' \
		git commit -m "Bump source version to $VERSION+dev"
}

__finish_source_release() {
	wait_cmd 'dev-release-finish' \
		git_as_release_bot flow $RELEASE_TYPE finish -u "$GPG_KEY_ID" \
		$VERSION+dev -m 'Source code for release'
}

__publish_source_release() {
	wait_cmd --dryrun-skip 'dev-release-push' \
		git push origin develop main $VERSION+dev

	wait_action --dryrun-skip 'dev-release-inspect-changelog' \
		'Inspect the dev release changelog and diff:' \
		"$GITHUB_URL_CORE/compare/$LAST_VERSION+dev...$VERSION+dev"

	wait_action --dryrun-skip 'dev-release-edit' \
		'Edit source release on GitHub:' \
		"$GITHUB_URL_CORE/releases/new?tag=$VERSION%2Bdev" \
		'Use the "Auto-generate release notes" button, but only COPY the resulting text' \
		'and do not leave it there since this is the DEV repository! Edit as follows:' \
		'' \
		'Title:' \
		"  This is not the $VERSION release!" \
		'Body:' \
		"  Go here instead: $GITHUB_URL_RELEASE/releases/tag/$VERSION"
}
