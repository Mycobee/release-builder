# Run the release steps and save the progress.
#
# There are three kinds of steps:
#   wait_cmd    [FLAGS] NAME COMMAND...   show a command, then run it
#   wait_action [FLAGS] NAME MESSAGE...   ask a person to do something
#   wait_input  [FLAGS] NAME MESSAGE...   ask a person for a value
#
# FLAGS, in this order:
#   --dryrun-skip              skip this step in a dry run
#   --not-needed-if-automated  an automated run marks this step as done
#   "[[message]]"              show this message when the step is done
#
# A step with an empty NAME, for example `wait_cmd '' cd ...`, always runs
# and is not saved in the progress file.

wait_cmd() {
	run_step cmd "$@"
}

wait_action() {
	run_step action "$@"
}

wait_input() {
	run_step input "$@"
}

run_step() {
	STEP_TYPE="$1"
	shift
	read_step_flags "$@"

	if [ "$RUN_TYPE" = dryrun ] && [ "$STEP_SKIP_IN_DRYRUN" = 1 ]; then
		echo "[[$STEP_NAME: skipped (dry run)]]" >&2
		echo >&2
		return
	fi

	if [ -n "$STEP_NAME" ]; then
		echo "[[$STEP_NAME]]" >&2
	fi

	if step_is_done; then
		echo "[[$STEP_NAME: already done!]]" >&2
		print_step_done_message
		echo >&2
		if [ "$STEP_TYPE" = input ]; then
			print_saved_input
		fi
		return
	fi

	if [ "$AUTOMATED" = 1 ] && [ "$STEP_TYPE" != cmd ]; then
		skip_step_for_automated_run
		return
	fi

	if [ "$STEP_TYPE" = cmd ]; then
		run_command_step
	elif [ "$STEP_TYPE" = action ]; then
		run_action_step
	else
		run_input_step
	fi

	print_step_done_message
	echo >&2
	save_step_progress
}

# Read the flags and the name. STEP_ARGS gets the command or the messages.
read_step_flags() {
	STEP_SKIP_IN_DRYRUN=0
	STEP_NOT_NEEDED_IF_AUTOMATED=0
	STEP_DONE_MESSAGE=""

	if [ "$1" = --dryrun-skip ]; then
		STEP_SKIP_IN_DRYRUN=1
		shift
	fi
	if [ "$1" = --not-needed-if-automated ]; then
		STEP_NOT_NEEDED_IF_AUTOMATED=1
		shift
	fi
	if [[ "$1" = "[["* ]]; then
		STEP_DONE_MESSAGE="$1"
		shift
	fi

	STEP_NAME="$1"
	shift
	STEP_ARGS=("$@")
}

step_is_done() {
	if [ -z "$STEP_NAME" ] || [ ! -f "$PROGRESS_FILE" ]; then
		return 1
	fi
	grep -Eq "^$STEP_NAME(\$|=)" "$PROGRESS_FILE"
}

# An input step saves NAME=VALUE. Print the VALUE again.
print_saved_input() {
	grep -E "^$STEP_NAME=" "$PROGRESS_FILE" | cut -d= -f2-
}

# An automated run does not stop for a person. It marks the step as done,
# or it saves the step in the skipped file for a person to do later.
skip_step_for_automated_run() {
	if [ "$STEP_NOT_NEEDED_IF_AUTOMATED" = 1 ]; then
		echo "[[$STEP_NAME: not needed (automated)]]" >&2
		echo "$STEP_NAME" >> "$PROGRESS_FILE"
	else
		echo "[[$STEP_NAME: skipped (automated), do it later]]" >&2
		echo "$STEP_NAME" >> "$SKIPPED_FILE"
	fi
	echo >&2
}

# Show the command. Wait for Enter, unless the run is automated. Then run it.
run_command_step() {
	command_text="$(quote_command "${STEP_ARGS[@]}")"
	echo -n "\$ $command_text" >&2
	if [ "$AUTOMATED" = 1 ]; then
		echo >&2
	else
		read
	fi
	eval "$command_text"
}

run_action_step() {
	print_step_messages
	echo -n '> ' >&2
	read
}

# The value goes to stdout, so the caller can save it in a variable
run_input_step() {
	print_step_messages
	echo -n '= ' >&2
	read STEP_INPUT
	echo "$STEP_INPUT"
}

print_step_messages() {
	for message in "${STEP_ARGS[@]}"; do
		echo "> $message" >&2
	done
}

print_step_done_message() {
	if [ -n "$STEP_DONE_MESSAGE" ]; then
		echo "$STEP_DONE_MESSAGE" >&2
	fi
}

save_step_progress() {
	if [ -z "$STEP_NAME" ]; then
		return
	fi
	if [ "$STEP_TYPE" = input ]; then
		echo "$STEP_NAME=$STEP_INPUT" >> "$PROGRESS_FILE"
	else
		echo "$STEP_NAME" >> "$PROGRESS_FILE"
	fi
}

# Quote each word, so that eval runs the command exactly as given
# https://stackoverflow.com/a/52565509
quote_command() {
	local quoted=()
	for word in "$@"; do
		quoted+=( "$(printf '%q' "$word")" )
	done
	printf '%s\n' "${quoted[*]}"
}
