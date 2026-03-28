#!/bin/bash
#
# Clear off disk space occupied by outdated attachments.
# Require a 'targets.txt' file to exist detailing where the attachments to be deleted are.
#
# Configurable options:
# - VOLUME_SCANS: The Docker volume that store the attachments.
# - WORKDIR: Absolute path to where this script (yes, the run.sh) is located.
#
# See also: detach.py

set -e

WORKDIR=""
VOLUME_SCANS=""

cd "$WORKDIR"
docker run --rm --name cleanup \
	--workdir /usr/src/app \
	--mount type=bind,src=.,dst=/usr/src/app/ \
	--mount type=volume,src="$VOLUME_SCANS",dst=/uploads/ \
	python:3.12-slim \
	python3 cleanup.py
