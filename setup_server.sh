#!/bin/bash
# setup_server.sh - Automatisk serverkonfiguration för G-nivå
# Baserad på en steg-för-steg-guide, rättad och anpassad av Alan
# Datum: 2025-11
#
# Körs på servern:  chmod +x setup_server.sh && sudo ./setup_server.sh

set -e # Stoppa om något går fel

echo "🚀 ===== STARTAR SERVERKONFIGURATION ====="
echo "Denna process tar ca 5-10 minuter..."
echo ""

# Kontrollera att vi kör som root
if [ "$EUID" -ne 0 ]; then
  echo "❌ Måste köras med sudo!"
  echo "Kör: sudo ./setup_server.sh"
  exit 1
fi

# STEG 1: Systemuppdatering
# Varför: Få senaste säkerhetsuppdateringar och buggfixar
echo "📦 Steg 1/6: Uppdaterar systemet..."
apt-get update -y
apt-get upgrade -y

# STEG 2: Installera grundläggande paket
# Varför: Vi behöver dessa för att köra Python-applikationer
#   python3 / python3-pip / python3-venv = Python, pakethanterare, virtuella miljöer
#   git = klona kod, curl/wget = HTTP och nedladdning, vim = texteditor
#   htop = systemmonitor, tree = mappstruktur, net-tools = netstat
#   ufw = brandvägg, jq = läsa JSON (används av verify_system.sh)
echo "📥 Steg 2/6: Installerar grundläggande verktyg..."
apt-get install -y \
  python3 \
  python3-pip \
  python3-venv \
  git \
  curl \
  wget \
  vim \
  htop \
  tree \
  net-tools \
  ufw \
  jq

echo "✅ Grundläggande verktyg installerade"

# STEG 3: Installera PostgreSQL
# Varför: Vår databas där all data lagras
echo "🗄️ Steg 3/6: Installerar PostgreSQL..."
apt-get install -y postgresql postgresql-contrib

# Starta och aktivera PostgreSQL
systemctl start postgresql
systemctl enable postgresql # Startar automatiskt vid server-reboot

echo "✅ PostgreSQL installerad och igång"

# STEG 4: Installera Supervisor
# Varför: Håller API:n igång och startar om den automatiskt
echo "👷 Steg 4/6: Installerar Supervisor..."
apt-get install -y supervisor

# Starta supervisor
systemctl start supervisor
systemctl enable supervisor

echo "✅ Supervisor installerad"

# STEG 5: Konfigurera brandväggen (UFW)
# Varför: Säkerhet - bara tillåt nödvändig trafik
echo "🔒 Steg 5/6: Konfigurerar brandvägg..."
ufw allow 22/tcp   # SSH (så vi kan logga in)
ufw allow 80/tcp   # HTTP
ufw allow 443/tcp  # HTTPS
ufw allow 8000/tcp # FastAPI direkt

# Aktivera brandväggen
echo "y" | ufw enable

echo "✅ Brandvägg aktiverad"

# STEG 6: Skapa användbara alias och funktioner
# Varför: Gör vardagen enklare med snabba kommandon
echo "⚙️ Steg 6/6: Sätter upp alias..."

cat >> /home/ubuntu/.bashrc << 'EOF'

# ============ CUSTOM ALIAS ============
# Skapade av setup_server.sh

# Bättre ls
alias ll='ls -lah' # Lista allt med detaljer
alias la='ls -A'   # Lista allt inkl. dolda filer

# System shortcuts
alias update='sudo apt-get update && sudo apt-get upgrade -y'
alias ports='sudo netstat -tulpn' # Visa öppna portar
alias disk='df -h'                # Diskutrymme

# API-relaterade kommandon
alias logs='sudo tail -f /var/log/supervisor/fastapi.log'
alias api-status='sudo supervisorctl status fastapi'
alias api-restart='sudo supervisorctl restart fastapi'
alias api-stop='sudo supervisorctl stop fastapi'
alias api-start='sudo supervisorctl start fastapi'

# Databas shortcuts
alias db='sudo -u postgres psql moviedb'
alias dbstatus='sudo systemctl status postgresql'

# Git shortcuts
alias gs='git status'
alias gp='git pull'
alias gl='git log --oneline -10'

# Funktion för att visa server-info
serverinfo() {
  echo "🖥️ SERVER INFO"
  echo "=============="
  echo "CPU: $(grep 'model name' /proc/cpuinfo | head -1 | cut -d':' -f2)"
  echo "Minne: $(free -h | awk '/^Mem:/ {print $3 "/" $2}')"
  echo "Disk: $(df -h / | tail -1 | awk '{print $3 "/" $2 " (" $5 " använt)"}')"
  echo "Uptime: $(uptime -p)"
  echo "API Status: $(sudo supervisorctl status fastapi | awk '{print $2}')"
}

# Välkomstmeddelande
echo "🚀 DevOps Server - Redo för action!"
echo "Tips: Kör 'serverinfo' för att se server-status"

EOF

# Lägg till samma alias för root-användaren
cp /home/ubuntu/.bashrc /root/.bashrc

echo "✅ Alias konfigurerade"

# STEG 7: Skapa användbara mappar
echo "📁 Skapar projektmappar..."
mkdir -p /home/ubuntu/backups
mkdir -p /home/ubuntu/scripts
mkdir -p /home/ubuntu/logs

chown -R ubuntu:ubuntu /home/ubuntu/backups
chown -R ubuntu:ubuntu /home/ubuntu/scripts
chown -R ubuntu:ubuntu /home/ubuntu/logs

echo ""
echo "✅ ===== SERVERKONFIGURATION KLAR! ====="
echo ""
echo "📋 NÄSTA STEG:"
echo "1. Logga ut och in igen för att aktivera alias"
echo "2. Klona ert API-repository"
echo "3. Konfigurera PostgreSQL-databasen"
echo "4. Sätt upp Supervisor för API:n"
echo ""
echo "🎉 Lycka till!"
