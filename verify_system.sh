#!/bin/bash
# verify_system.sh - Verifierar hela systemet

ok()   { echo "  ✅ $1"; }
fail() { echo "  ❌ $1"; }

echo "======================================"
echo "   DEVOPS G-NIVÅ VERIFICATION"
echo "======================================"
echo "Server IP: $(curl -s --max-time 5 ifconfig.me)"
echo "Hostname:  $(hostname)"
echo "Uptime:    $(uptime -p)"
echo ""

API=$(curl -s --max-time 5 http://localhost:8000/status | jq -r .message 2>/dev/null)
[ "$API" = "OK" ] && ok "API Status: $API" || fail "API Status: ${API:-svarar inte}"

SUP=$(sudo supervisorctl status fastapi | awk '{print $2}')
[ "$SUP" = "RUNNING" ] && ok "Supervisor: $SUP" || fail "Supervisor: $SUP"

TABLES=$(sudo -u postgres psql moviedb -tAc "SELECT count(*) FROM information_schema.tables WHERE table_schema='public'")
[ "$TABLES" -ge 5 ] 2>/dev/null && ok "Databas: $TABLES tabeller" || fail "Databas: ${TABLES:-0} tabeller"

MOVIES=$(sudo -u postgres psql moviedb -tAc "SELECT count(*) FROM movies" 2>/dev/null)
[ "${MOVIES:-0}" -gt 0 ] && ok "Filmer i databasen: $MOVIES" || fail "Inga filmer i databasen"

DBB=$(ls ~/backups/moviedb_backup_*.sql.gz 2>/dev/null | wc -l)
LOGB=$(ls ~/backups/logs_backup_*.tar.gz 2>/dev/null | wc -l)
[ "$DBB" -gt 0 ] && [ "$LOGB" -gt 0 ] && ok "Backups: $DBB databas, $LOGB logg" || fail "Backups: $DBB databas, $LOGB logg"

CRON=$(crontab -l 2>/dev/null | grep -cE "backup_database|monitor_system")
[ "$CRON" -ge 3 ] && ok "CRON: $CRON jobb" || fail "CRON: $CRON jobb"

systemctl is-active --quiet cron && ok "Cron-tjänst: active" || fail "Cron-tjänst: inte igång"

[ -s ~/.discord_webhook ] && ok "Discord-webhook: konfigurerad" || fail "Discord-webhook saknas"

sudo ufw status | grep -q "Status: active" && ok "Brandvägg (UFW): active" || fail "Brandvägg (UFW): inaktiv"

echo ""
echo "======================================"
