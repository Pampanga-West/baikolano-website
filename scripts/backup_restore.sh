#!/usr/bin/env bash
# ==============================================================================
# Baikolano Empire - Database Backup & Restore Automation (POSIX Shell)
# Task ID: S3-DBA-07 (Database backup and restore script and documentation)
# Author: Joe Andre Roja (DB Admin)
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${PROJECT_ROOT}/backups"

mkdir -p "$BACKUP_DIR"

command_help() {
  echo "Baikolano ERP - Database Backup & Restore Runner"
  echo ""
  echo "Usage:"
  echo "  $0 status                     Check live status and table counts"
  echo "  $0 backup [--format=sql|json] Backup database tables to backups/ directory"
  echo "  $0 verify <file>              Validate backup file structure"
  echo "  $0 restore <file> [--dry-run] Restore database from backup file"
  echo ""
}

CMD="${1:-help}"

case "$CMD" in
  status)
    node "${SCRIPT_DIR}/backup-restore.js" status
    ;;
  backup)
    FORMAT="${2:---format=sql}"
    node "${SCRIPT_DIR}/backup-restore.js" backup "$FORMAT" "--out=${BACKUP_DIR}"
    ;;
  verify)
    FILE="${2:-}"
    if [ -z "$FILE" ]; then
      echo "Error: Please specify the backup file to verify."
      exit 1
    fi
    node "${SCRIPT_DIR}/backup-restore.js" verify "$FILE"
    ;;
  restore)
    FILE="${2:-}"
    if [ -z "$FILE" ]; then
      echo "Error: Please specify the backup file to restore."
      exit 1
    fi
    DRY_RUN="${3:-}"
    node "${SCRIPT_DIR}/backup-restore.js" restore "$FILE" "$DRY_RUN"
    ;;
  *)
    command_help
    ;;
esac
