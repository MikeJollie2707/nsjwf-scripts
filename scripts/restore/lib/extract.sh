#!/bin/bash
#

# Extract the latest backup file into a directory. This includes decrypting, decompressing, and extracting.
# The script is somewhat resistant to multiple backups; it will attempt to only process the latest backup.
# However, it is NOT a well-tested behavior.
#
# The result is a directory with a short name "backup".
#
# Configurable options:
# - BACKUP_EXTENSIONS: The extension of files to be considered as a backup. The more detail, the better.
# - AGE_PRIVATE_KEY: Location of the allowed recipient private keys.
#
# See also: import.sh

set -euo pipefail

BACKUP_EXTENSIONS=".tar.zst.age"
AGE_PRIVATE_KEY=""

# Detect if there's a file with a valid extension
mapfile -t files < <(ls | grep "$BACKUP_EXTENSIONS")
if [[ -z "$files" ]]; then
	echo "File extension $BACKUP_EXTENSIONS not found. Aborted."
	exit 1
fi
# Last file since they usually have a larger timestamp
latest_backup=${files[-1]}
echo "Extracting $latest_backup..."

# Decrypt & extract
age -i "$AGE_PRIVATE_KEY" -o backup.tar.zst -d "$latest_backup" &&
	zstd -d --rm backup.tar.zst &&
	mkdir backup &&
	tar -xf backup.tar --directory=backup &&
	rm backup.tar

