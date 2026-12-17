# Steps that build the release and commit it in the ClassicPress-release
# repository (CP_RELEASE_PATH), then send it to the test API.

__build_release() {
	wait_cmd 'dev-checkout' \
		git checkout $VERSION+dev
	wait_cmd 'dev-rm-build' \
		rm -rf node_modules/ build/
	wait_cmd 'dev-nvm-install' \
		nvm install
	wait_cmd 'dev-nvm-use' \
		nvm use
	wait_cmd 'dev-npm-install' \
		npm install
	wait_cmd 'dev-npm-install-grunt' \
		npm list grunt-cli || npm install -g grunt-cli
	wait_cmd 'release-build' \
		CLASSICPRESS_RELEASE=true grunt build
}

# Put the build into a copy of the release repository and commit it
__commit_release() {
	wait_cmd '' \
		cd "$CP_RELEASE_PATH"
	wait_cmd 'release-fetch-origin' \
		git fetch origin
	wait_cmd 'release-update-main' \
		git checkout origin/main -B main
	wait_cmd 'release-update-develop' \
		git checkout origin/develop -B develop

	wait_cmd '' \
		cd "$CP_CORE_PATH/build"
	wait_cmd 'release-cp-gitdir' \
		cp -vaR "$CP_RELEASE_PATH/.git" ./
	wait_cmd 'release-git-status' \
		git status
	wait_cmd 'release-git-stash' \
		git stash
	wait_cmd 'release-start' \
		git flow $RELEASE_TYPE start $VERSION
	wait_cmd 'release-git-stash-pop' \
		git stash pop
	wait_cmd 'release-git-add' \
		git add .
	wait_cmd 'release-git-commit' \
		git commit -m "Release $VERSION"
}

__check_release() {
	wait_cmd 'release-check-files' \
		../bin/check-release-files.pl
	wait_cmd 'release-check-php-syntax' \
		check_php_syntax
	wait_cmd 'release-check-version' \
		check_build_version
}

__finish_release() {
	wait_cmd 'release-finish' \
		git_as_release_bot flow $RELEASE_TYPE finish -u "$GPG_KEY_ID" \
		"$VERSION" -m 'Release'

	wait_cmd --dryrun-skip 'release-push' \
		git push origin develop main "$VERSION"

	wait_action --dryrun-skip 'release-inspect-changelog' \
		'Inspect the final release changelog and diff:' \
		"$GITHUB_URL_RELEASE/compare/$LAST_VERSION...$VERSION"
}

__publish_release_to_test_api() {
	wait_cmd --dryrun-skip 'update-api-test' \
		ssh $CP_API_TEST \
		/var/www/html/ClassicPress-APIs-Test/v1-upgrade-generator/update.sh
}
