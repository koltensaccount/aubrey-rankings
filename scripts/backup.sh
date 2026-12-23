#!/usr/bin/env bash
set -euo pipefail
umask 077

BACKUP_DIR="${BACKUP_DIR:-/home/koltensaccount/backups/aubrey-rankings}"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
mkdir -p "$BACKUP_DIR"

echo "=== [Aubrey Rankings] Starting Backup at ${TIMESTAMP} ==="

# 1. PostgreSQL Database Dump (using -i without pseudo-tty to prevent stream corruption)
echo "-> Dumping PostgreSQL database..."
docker exec -i aubrey-db pg_dump -U aubrey --clean --if-exists aubrey_rankings | gzip > "${BACKUP_DIR}/aubrey_db_${TIMESTAMP}.sql.gz"

# Validate DB dump gzip integrity
gzip -t "${BACKUP_DIR}/aubrey_db_${TIMESTAMP}.sql.gz"

# 2. Uploaded Artwork Volume Backup
echo "-> Backing up uploaded artwork volume..."
# Stream to a host-owned file, rather than letting container root create it.
docker run --rm -v aubrey_uploads:/volume:ro alpine tar -czf - -C /volume . > "${BACKUP_DIR}/aubrey_uploads_${TIMESTAMP}.tar.gz"

# Validate artwork tarball gzip integrity
gzip -t "${BACKUP_DIR}/aubrey_uploads_${TIMESTAMP}.tar.gz"

# Restrict permissions to owner only
chmod 600 "${BACKUP_DIR}/aubrey_db_${TIMESTAMP}.sql.gz" "${BACKUP_DIR}/aubrey_uploads_${TIMESTAMP}.tar.gz"

# 3. Retain last 14 days of backups
echo "-> Cleaning backups older than 14 days..."
find "$BACKUP_DIR" -type f -name "aubrey_*" -mtime +14 -delete

# 4. Optional Off-Server Sync via rclone
# The verified local snapshot is mandatory. An off-server failure is reported but does not change the
# exit status, and the time limit keeps a stalled remote from holding up a release. The nightly cron job
# sets a longer OFFSITE_TIMEOUT. Files missed by an earlier run are picked up by the next one.
OFFSITE_TIMEOUT="${OFFSITE_TIMEOUT:-60s}"
OFFSITE_MARKER="${BACKUP_DIR}/.last-offsite-success"
offsite="not configured"
if command -v rclone &>/dev/null && rclone listremotes | grep -q "^gdrive:"; then
  echo "-> Copying backups off-server to Google Drive (gdrive:Backups/aubrey-rankings, limit ${OFFSITE_TIMEOUT})..."
  # rclone's default low-level retries back off on Drive rate limits; do not lower them.
  if timeout -k 10s "$OFFSITE_TIMEOUT" rclone copy "$BACKUP_DIR" gdrive:Backups/aubrey-rankings \
    --include 'aubrey_*' --retries 3 --retries-sleep 10s --contimeout 10s --timeout 30s; then
    offsite="ok"
    date -u +%Y-%m-%dT%H:%M:%SZ > "$OFFSITE_MARKER"
  else
    offsite="FAILED"
  fi
fi

if [ "$offsite" = "ok" ]; then
  echo "=== Backup completed successfully! Local: ${BACKUP_DIR}; off-server copy: ok ==="
else
  message="Local backup ${TIMESTAMP} verified, but off-server copy: ${offsite} (last success: $(cat "$OFFSITE_MARKER" 2>/dev/null || echo never recorded))"
  echo "=== WARNING: ${message} ===" >&2
  logger -t aubrey-backup -p user.err -- "$message" || :
fi
