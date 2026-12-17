# Steps after the release is built: testing, release notes, the production
# API, the announcement and the docs. Most of these need a person.

__test_release() {
	wait_action --dryrun-skip 'release-test' \
		'Ask people to test the release now:' \
		"$GITHUB_URL_RELEASE/archive/$VERSION.zip"

	wait_action --dryrun-skip 'update-staging-docs-site' \
		'Test updating the test docs site to the new version of ClassicPress using the migration plugin' \
		"$GITHUB_URL_RELEASE/archive/$VERSION.zip"

	wait_action --dryrun-skip 'update-staging-docs' \
		'Test updating the staging docs site in a new shell:' \
		"ssh $CP_PUBLIC /var/www/public/staging-docs.classicpress.net/bin/update-docs.sh"
}

__publish_release_notes() {
	wait_action --dryrun-skip 'release-changelog-github' \
		'Edit release on GitHub:' \
		"$GITHUB_URL_RELEASE/releases/new?tag=$VERSION" \
		'Title:' \
		"  ClassicPress $VERSION" \
		'Body:' \
		"$(__github_release_body)"

	wait_action --dryrun-skip 'release-changelog-forums-publish' \
		'Publish the release changelog on the forums:' \
		"$FORUMS_RELEASE_POST_URL"
}

__github_release_body() {
	cat <<-EOF

	**ClassicPress \`$VERSION\`** is **available now** - use the "**Source code** (zip)" file below.

	Here are the highlights from this release:

	## Notable changes since ClassicPress \`$LAST_VERSION\`

	(COPY NOTABLE CHANGES FROM FORUM POST)

	## More information

	See the **[release announcement post]($FORUMS_RELEASE_POST_URL)** on our forums for more details, or have a look at the full changelog here on GitHub:

	$GITHUB_URL_CORE/compare/$LAST_VERSION+dev...$VERSION+dev
	EOF
}

__publish_release_to_production_api() {
	wait_cmd --dryrun-skip 'update-api-production' \
		ssh $CP_API \
		/var/www/html/ClassicPress-APIs/v1-upgrade-generator/update.sh
}

__announce_release() {
	wait_action --dryrun-skip 'release-announcement-zulip' \
		'Drop a note in the #announcements channel on Zulip:' \
		"ClassicPress version \`$VERSION\` is now available for automatic updates and new installations: $FORUMS_RELEASE_POST_URL"

	wait_action --dryrun-skip 'release-changelog-forums-update-previous' \
		"$FORUM_RELEASE_NOTES_URL" \
		'Edit the post for the previous release to include this box at the top:' \
		'**This is no longer the latest release of ClassicPress!**' \
		'You can find the latest release at the top of the [Release Notes subforum](https://forums.classicpress.net/c/announcements/release-notes).'

	wait_action --dryrun-skip 'release-changelog-github-verify' \
		'Double-check the GitHub post to make sure everything looks OK' \
		'(all links work, etc.)' \
		"$GITHUB_URL_RELEASE/releases/tag/$VERSION"
}

__update_docs() {
	wait_action --dryrun-skip 'update-docs-site' \
		'Update the docs site to the new version of ClassicPress using update process'

	wait_action --dryrun-skip 'update-docs' \
		'Update the main docs site in a new shell:' \
		"ssh $CP_PUBLIC /var/www/public/docs.classicpress.net/bin/update-docs.sh"
}
