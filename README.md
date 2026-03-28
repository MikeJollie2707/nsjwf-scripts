# nsjwf-scripts

Utility scripts used to manage the backend server.

## cronjobs

Scripts that are intended to be used in cron.

- `backup`: Backup both the database and user files to an S3-compatible bucket.
- `detach`: Run through the database and schedule outdated user files to be deleted by `cleanup`.
- `cleanup`: Delete outdated user files.

## scripts

Scripts that are intended to be used manually.

- `restore`: Restore a backup (both database and user files).
