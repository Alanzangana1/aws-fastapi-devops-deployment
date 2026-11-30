# AWS FastAPI DevOps Deployment

Ett DevOps-projekt där jag sätter upp en Linux-server på AWS från grunden och driftsätter ett FastAPI-API med PostgreSQL, automatisk omstart, schemalagda backups och övervakning med Discord-larm.

Projektet gjordes i kursen MLOps Linux. Servern är nedstängd efteråt, så repot visar uppsättningen och scripten.

## Tekniker
- **Moln:** AWS EC2 (Ubuntu), security groups, Elastic IP
- **Server:** Bash, UFW-brandvägg, SSH med nyckel, SCP
- **API:** Python, FastAPI, Uvicorn, venv
- **Databas:** PostgreSQL med egen databasanvändare
- **Drift:** Supervisor (håller API:t igång och startar om det vid krasch)
- **Automation:** CRON (backups och hälsokontroller)
- **Övervakning:** Discord-webhook för larm och dagliga rapporter

## Arkitektur
```
Internet ──► AWS Security Group (22 bara egen IP, 80, 443, 8000)
                    │
              EC2 (Ubuntu) + UFW
                    │
   Supervisor ──► Uvicorn/FastAPI :8000 ──► PostgreSQL (endast localhost)
                    │
   CRON ──► backup_database.sh  (databas + loggar, varje natt)
        └─► monitor_system.sh   (var 5:e minut, larm till Discord)
```

## Uppsättning steg för steg
1. **Server på AWS:** EC2-instans, security group (SSH bara från min IP) och Elastic IP.
2. **Konfiguration:** `setup_server.sh` skrivs lokalt, skickas med `scp` och körs med `sudo`. Det installerar paket, PostgreSQL och Supervisor, sätter upp UFW, alias och projektmappar.
3. **API:** koden klonas till hemmappen, en virtuell miljö skapas och paketen installeras.
4. **Databas:** egen användare i stället för admin. Lösenordet sätts med `\password` så att det aldrig syns, och läses av appen från en `.env`-fil.
5. **Supervisor:** kör API:t i bakgrunden med `autostart` och `autorestart` (testat genom att döda processen).
6. **Backups och övervakning:** scripten i `scripts/` schemaläggs med CRON.
7. **Verifiering:** `verify_system.sh` kontrollerar hela systemet på en gång.

## Filer
| Fil | Vad den gör |
|---|---|
| `setup_server.sh` | Konfigurerar en ny Ubuntu-server (paket, PostgreSQL, Supervisor, UFW, alias, mappar) |
| `scripts/backup_database.sh` | Backup av databasen (`pg_dump`) och loggarna, sparar 7 dagar |
| `scripts/monitor_system.sh` | Kollar API, Supervisor, PostgreSQL, disk och minne. Larmar till Discord vid fel, `report` skickar statusrapport |
| `scripts/crontab.txt` | Schemat: backup 02:00, hälsokoll var 5:e minut, rapport 08:00 |
| `verify_system.sh` | Kontrollerar att allt är på plats och fungerar |

## Säkerhet
- SSH bara med nyckel, port 22 öppen enbart för min egen IP
- Brandvägg både i AWS (security group) och på servern (UFW)
- PostgreSQL lyssnar bara på localhost
- API:t använder en egen databasanvändare, inte admin
- Hemligheter ligger i `.env` och `~/.discord_webhook` på servern (`chmod 600`) och finns **aldrig** i koden eller i Git

## Vad jag lärde mig
- Skillnaden mellan att lyssna på `0.0.0.0` och att nå servern via dess publika IP
- Hur Supervisor gör en tjänst självläkande
- Att automatisera drift med CRON och få larm först när något faktiskt är fel
