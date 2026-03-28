#!/bin/bash
#

# Load the backup into Docker volumes.
# 
# This script will shutdown the backend and the postgres containers.
# This script's resiliency is still being evaluated. It should function properly in ideal environment.
#
# This script will sometimes log to stdout. It doesn't significantly alter any files on host.
#
# Configurable options:
# - COMPOSE_LOCATION: The location of the Compose file. Needed to shutdown the containers.
# - VOLUME_SCANS: The Docker volume name that store files.
# - VOLUME_DB: The Docker volume name that store database.
# - DB_NAME: The application's database name.
# - DB_USER: The application's database owner.
#
# See also: extract.sh, cleanup.sh

set -euo pipefail

COMPOSE_LOCATION=""
VOLUME_SCANS=""
VOLUME_DB=""
DB_NAME=""
DB_USER=""

docker compose -f "$COMPOSE_LOCATION" down

# Use a temporary container to mount the scan volume.
busyboxes=$(docker images busybox --format "{{.ID}}")
if [[ -z "$busyboxes" ]]; then
	docker pull busybox:stable
	busyboxes=$(docker images busybox --format "{{.ID}}")
fi

mapfile -t images < <(printf "$busyboxes")
busybox_id=${images[-1]}

docker run --rm \
	--mount type=volume,src="$VOLUME_SCANS",dst=/mnt/"$VOLUME_SCANS" \
	--mount type=bind,src=./backup/uploads,dst=/mnt/uploads \
	"$busybox_id" sh -c '
		find /mnt/"$1" -mindepth 1 -depth -exec rm -r {} + &&
		cp -r /mnt/uploads/. /mnt/"$1" &&
		chown -R 1000:1000 /mnt/"$1"
		' _ "$VOLUME_SCANS"

# Use a temporary container to mount the db volume.

# You can combine all these docker commands into one shell command
# but it's a mess to debug.
db_container=$(docker run --rm -d \
	--mount type=volume,src="$VOLUME_DB",dst=/var/lib/postgresql/data \
	postgres:16)

docker exec "$db_container" sh -c '
	until pg_isready -h localhost -p 5432 -U postgres; do
		sleep 1
	done
	psql -v ON_ERROR_STOP=1 -U postgres <<-EOSQL
		DROP DATABASE "$1";
		CREATE DATABASE "$1" WITH OWNER "$2";
	EOSQL
	' _ "$DB_NAME" "$DB_USER"
docker exec -i "$db_container" pg_restore \
	-d "$DB_NAME" \
	-U "$DB_USER" < ./backup/db/backup_*.dump
result=$?
docker container stop "$db_container"
if [[ $result -eq 0 ]]; then
	echo "Success"
else
	echo "Failed with status $result"
fi
