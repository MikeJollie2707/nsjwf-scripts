#!/bin/bash
#

# Select and download a backup from an rclone remote.
# The result is an .age file located in the working directory.
#
# Configurable options:
# - REMOTE_PATH: The rclone remote to download the backup from.
#
# See also: extract.sh

set -euo pipefail

REMOTE_PATH=""

# Cleanup any old artifacts that were possibly missed.
./cleanup.sh || true

mapfile -t objects < <(rclone lsf "$REMOTE_PATH")

PS3="Enter a choice: "
select object in "${objects[@]}"; do
	if [[ -n "$object" ]]; then
		rclone copyto --progress "$REMOTE_PATH/$object" "./$object"
		break
	else
		echo "Invalid choice. Aborted."
		exit 1
	fi
done
