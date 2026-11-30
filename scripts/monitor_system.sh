#!/bin/bash
# monitor_system.sh - Hälsoövervakning som skickar notiser till Discord
#
# Användning:
#   monitor_system.sh          -> kollar servern, skickar notis BARA om något är fel
#   monitor_system.sh report   -> skickar alltid en statusrapport (används kl 08:00)
#
# Webhook-URL:en ligger i ~/.discord_webhook (inte i scriptet, så den inte läcker).

WEBHOOK=$(cat /home/ubuntu/.discord_webhook 2>/dev/null)
if [ -z "$WEBHOOK" ]; then
  echo "$(date): ❌ Ingen webhook i ~/.discord_webhook"
  exit 1
fi

# ---------- Samla in status ----------
HOST=$(hostname)
API_CODE=$(curl -s -o /dev/null -w "%{http_code}" --max-time 5 http://localhost:8000/status) # 200 = OK
SUPERVISOR=$(sudo supervisorctl status fastapi | awk '{print $2}')                          # RUNNING = OK
DATABASE=$(systemctl is-active postgresql)                                                  # active = OK
DISK=$(df / | awk 'NR==2 {gsub("%",""); print $5}')                                         # % använt
MEMORY=$(free | awk '/^Mem:/ {printf "%d", $3/$2*100}')                                     # % använt
LOAD=$(cut -d' ' -f1 /proc/loadavg)                                                         # CPU-last
LAST_BACKUP=$(ls -t /home/ubuntu/backups/*.sql.gz 2>/dev/null | head -1 | xargs -r basename)

# ---------- Leta efter problem ----------
PROBLEMS=""
[ "$API_CODE" != "200" ]       && PROBLEMS+="• API svarar inte (HTTP $API_CODE)"$'\n'
[ "$SUPERVISOR" != "RUNNING" ] && PROBLEMS+="• Supervisor: fastapi är $SUPERVISOR"$'\n'
[ "$DATABASE" != "active" ]    && PROBLEMS+="• PostgreSQL är $DATABASE"$'\n'
[ "$DISK" -gt 80 ]             && PROBLEMS+="• Disken är $DISK% full"$'\n'
[ "$MEMORY" -gt 90 ]           && PROBLEMS+="• Minnet är $MEMORY% använt"$'\n'

STATUS="**API:** HTTP $API_CODE | **Supervisor:** $SUPERVISOR | **PostgreSQL:** $DATABASE
**Disk:** $DISK% | **Minne:** $MEMORY% | **Load:** $LOAD
**Senaste backup:** ${LAST_BACKUP:-ingen}"

# ---------- Bestäm vad som ska skickas ----------
if [ -n "$PROBLEMS" ]; then
  MESSAGE="🚨 **LARM från $HOST**
$PROBLEMS
$STATUS"
elif [ "$1" = "report" ]; then
  MESSAGE="✅ **Daglig statusrapport – $HOST**
$STATUS"
else
  echo "$(date): OK (API $API_CODE, disk $DISK%, minne $MEMORY%)"
  exit 0
fi

# ---------- Skicka till Discord ----------
# jq bygger korrekt JSON (hanterar radbrytningar och citattecken)
PAYLOAD=$(jq -n --arg content "$MESSAGE" '{content: $content}')
curl -s -H "Content-Type: application/json" -d "$PAYLOAD" "$WEBHOOK"
echo "$(date): Notis skickad till Discord"
