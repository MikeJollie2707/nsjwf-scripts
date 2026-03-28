#!/bin/bash

# Cleanup restore artifacts.
#
# This will cleanup the backup directory and the encrypted file .age.
# Due to how it is written, this should be executed in a safe directory.

set -euo pipefail

WHERE_I_AM=""
CWD=$(pwd)

if [[ "$WHERE_I_AM" != "$CWD" ]]; then
	echo "This script must be executed at working dir '$WHERE_I_AM'. Current working dir: '$CWD'"
	exit 1
fi

rm -r ./backup*
