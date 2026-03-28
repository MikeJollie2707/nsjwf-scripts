#!/bin/bash

# Restore a backup that lives on an rclone remote.
# See ./lib/*.sh for implementation details and parameters.

set -euo pipefail

WHERE_I_AM=$(dirname "$0")

cd "$WHERE_I_AM" && cd lib

./download.sh && ./extract.sh && ./import.sh
./cleanup.sh
