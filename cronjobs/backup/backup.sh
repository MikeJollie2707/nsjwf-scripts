#!/bin/bash

# A script to produce a PostgreSQL dump AND a copy of the attachment directory.
# Together, they are tar, compress, encrypt, then upload to a pre-configured S3 remote via rclone.
# This script relies on both the db and the app container to be running for simplicity. An offline version will be considered.
#
# Dependencies: docker, zstd, rclone, age
#
# Configurable options:
# - REMOTE_PATH: Your rclone remote.
# - DB_NAME: Application's database name.
# - DB_ROLE: Application's database user.
# - DB_CONTAINER_NAME: The container that runs the database.
# - APP_CONTAINER_NAME: The container that runs the app.
# - AGE_WHITELIST_LOCATION: Path to a file listing recipients' public keys.

set -eu

REMOTE_PATH=""
DB_NAME=""
DB_ROLE=""
DB_CONTAINER_NAME=""
APP_CONTAINER_NAME=""
AGE_WHITELIST_LOCATION=""


# Script start
#
NOW="$(date -u +%Y-%m-%dT%H-%M-%S%Z)"
echo "=======Taking backup on: $NOW======="

if [[ "$(whoami)" != "$DB_ROLE" ]]; then
	echo "This script is run by $(whoami), which is not the intended user. Aborting..."
	exit 1
fi

cd "/home/$(whoami)"

# 0. Check if containers are running.
db_running="$(docker ps -q -f name="$DB_CONTAINER_NAME")"
app_running="$(docker ps -q -f name="$APP_CONTAINER_NAME")"
if [[ -z "$db_running" || -z "$app_running" ]]; then
	echo "Backup failed due to one or more containers not running. DB container: $db_running. App container: $app_running."
	exit 1
fi

# 1. Dump to a directory then tar it.
BACKUP_NAME="backup_$NOW"
mkdir "$BACKUP_NAME" && cd "$BACKUP_NAME"
mkdir "db" && cd "db"
# Dump to current dir
docker exec -i pg16 pg_dump "$DB_NAME" -h localhost -U "$DB_ROLE" -Fc -Z 0 > "$BACKUP_NAME.dump"

cd .. # Back to BACKUP_NAME dir.
docker cp node_backend:/usr/local/app/uploads ./
cd ..
tar cf "$BACKUP_NAME.tar" --directory "$BACKUP_NAME" .
STATUS=$(echo $?)
if [[ $STATUS -ne 0 ]]; then
	echo "Failed to backup directory"
	rm -r "$BACKUP_NAME"
	exit 1
fi

# 2. Compress & encrypt
zstd -9 -q --rm "$BACKUP_NAME.tar"
#gpg --quiet --batch --passphrase-file .gpg_passphrase --symmetric "$BACKUP_NAME.tar.zst"
age -o "$BACKUP_NAME.tar.zst.age" -R "$AGE_WHITELIST_LOCATION" "$BACKUP_NAME.tar.zst"
STATUS=$(echo $?)
if [[ $STATUS -ne 0 ]]; then
	echo "Failed to encrypt tar"
	rm -r "$BACKUP_NAME"
	rm "$BACKUP_NAME.tar.zst"
	exit 1
fi

# Result: backup dir, backup.tar.zst, and backup.tar.zst.age

rclone copy "$BACKUP_NAME.tar.zst.age" "$REMOTE_PATH"
STATUS=$(echo $?)
if [[ $STATUS -ne 0 ]]; then
	echo "Failed to upload to Cloud"
	rm -r "$BACKUP_NAME"
	rm "$BACKUP_NAME.tar.zst"
	rm "$BACKUP_NAME.tar.zst.age"
	exit 1
fi

rm -r "$BACKUP_NAME"
rm "$BACKUP_NAME.tar.zst"
rm "$BACKUP_NAME.tar.zst.age"

echo "+++++++++++++Finish backup at: $(date -u +%Y-%m-%dT%H-%M-%S%Z)++++++++++++"

