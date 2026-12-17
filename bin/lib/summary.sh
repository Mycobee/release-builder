# Messages at the end of a run.

# Tell the person what the automated run skipped, and how to finish
__print_automated_summary() {
	finish_command="bin/build.sh $VERSION $LAST_VERSION"
	if [ "$RELEASE_TYPE" = hotfix ]; then
		finish_command="$finish_command --hotfix"
	fi
	if [ "$RUN_TYPE" = dryrun ]; then
		finish_command="$finish_command --dryrun"
	fi

	echo "AUTOMATED PART COMPLETE!"
	echo
	echo "These steps need a person:"
	if [ -f "$SKIPPED_FILE" ]; then
		cat "$SKIPPED_FILE"
	fi
	echo
	echo "Test the release first. Then run this command to do the steps above"
	echo "and the rest of the release:"
	echo "  $finish_command"
}

# A dry run makes local commits. Tell the person how to remove them.
__print_dryrun_cleanup() {
	if [ "$RUN_TYPE" != dryrun ]; then
		return
	fi
	echo
	echo "This was a DRY RUN. Nothing was pushed, but local commits were made."
	echo "To clean up, run:"
	echo "  cd \"$CP_CORE_PATH\" && git checkout develop && git reset --hard origin/develop"
	echo "  cd \"$CP_CORE_PATH\" && git checkout main && git reset --hard origin/main"
	echo
}
