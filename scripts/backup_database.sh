#!/bin/bash
# backup_database.sh - Backup av PostgreSQL-databasen OCH loggarna
# Körs av CRON varje natt kl 02:00.
#
# Varför backups?
#  - Skydda data mot fel eller dataförlust
#  - Kunna återställa till ett tidigare tillstånd

set -e # Stoppa om något går fel

# ---------- Konfiguration ----------
DB_NAME="moviedb"
DB_USER="apiuser"
BACKUP_DIR="/home/ubuntu/backups"
LOG_DIR="/home/ubuntu/logs"
ENV_FILE="/home/ubuntu/devops-api/api/.env"
DATE=$(date +%Y%m%d_%H%M%S)

mkdir -p "$BACKUP_DIR" "$LOG_DIR"

# ---------- 1. Databas-backup ----------
# Lösenordet läses från .env så att det inte står i klartext i scriptet
export PGPASSWORD=$(grep '^PASSWORD=' "$ENV_FILE" | cut -d= -f2-)

DB_FILE="$BACKUP_DIR/${DB_NAME}_backup_$DATE.sql"
pg_dump -U "$DB_USER" -h localhost "$DB_NAME" > "$DB_FILE" # Exportera hela databasen till SQL
gzip "$DB_FILE"                                            # Komprimera

unset PGPASSWORD

# ---------- 2. Logg-backup ----------
# API-loggarna (Supervisor) + våra egna script-loggar
LOG_ARCHIVE="$BACKUP_DIR/logs_backup_$DATE.tar.gz"
sudo tar -czf "$LOG_ARCHIVE" /var/log/supervisor "$LOG_DIR" 2>/dev/null || true
sudo chown ubuntu:ubuntu "$LOG_ARCHIVE"

# ---------- 3. Städa: behåll bara 7 dagar ----------
find "$BACKUP_DIR" -name "${DB_NAME}_backup_*.sql.gz" -mtime +7 -delete
find "$BACKUP_DIR" -name "logs_backup_*.tar.gz" -mtime +7 -delete

# ---------- 4. Logga ----------
echo "$(date): Backup klar: ${DB_FILE}.gz och $LOG_ARCHIVE" >> "$LOG_DIR/backup.log"
echo "✅ Backup klar"
