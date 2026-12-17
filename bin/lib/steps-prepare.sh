# Steps before the code changes: the release banner and the forum draft.

# Do this before any other `cd` commands
__make_release_banner() {
	wait_cmd --dryrun-skip \
		"[[release-banner: images/ClassicPress-release-banner-v$VERSION.png]]" \
		'release-banner' \
		magick images/ClassicPress-release-banner-template.png \
		-font images/source-sans-pro/SourceSansPro-Regular.otf \
		-pointsize 90 \
		-fill 'rgb(255,255,255)' \
		-gravity center \
		-annotate +0+264 "Version $VERSION available now!" \
		"images/ClassicPress-release-banner-v$VERSION.png"
}

__draft_forum_post() {
	FORUMS_RELEASE_POST_URL=$(
		wait_input --dryrun-skip 'release-changelog-forums-draft' \
			'Prepare the release changelog on the forums:' \
			"Previous releases   : $FORUM_RELEASE_NOTES_URL" \
			"Changelog URL       : $GITHUB_URL_CORE/compare/$LAST_VERSION+dev...$VERSION+dev" \
			"New draft goes here : $DRAFT_SUBFORUM_URL"
	)
}
