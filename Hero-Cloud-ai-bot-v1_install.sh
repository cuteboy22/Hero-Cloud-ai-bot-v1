#!/usr/bin/env bash
# ==============================================================================
# Hero-Cloud-ai-bot-v1 - Interactive Dashboard & Full DM + Auto-Fix Installer
# Repo: https://github.com/cuteboy22/Hero-Cloud-ai-bot-v1.git
# Menu: Install, Uninstall, Uptime/Status, Start, Stop, Restart, Change Channel ID, Logs
# Default model: gemini-3.5-flash-lite (with automatic 404 fallback & self-healing!)
# ==============================================================================
set -Eeuo pipefail

APP_DIR="/opt/hero-cloud-ai-bot-v1"
SERVICE="hero-cloud-ai-bot-v1"
BOT_FILE="$APP_DIR/bot_v1.py"
ENV_FILE="$APP_DIR/.env"
SVC_FILE="/etc/systemd/system/${SERVICE}.service"

if [[ "$EUID" -ne 0 ]]; then
  echo 'Run as root: sudo bash install.sh'
  exit 1
fi

install_bot() {
  echo
  echo "=================================================="
  echo "      Hero-Cloud-ai-bot-v1 - INSTALLING           "
  echo "=================================================="
  mkdir -p "$APP_DIR"

  echo "[1/4] System packages install ho rahe hain..."
  apt-get update -qq
  apt-get install -y -qq python3 python3-venv python3-pip curl unzip git >/dev/null

  echo "[2/4] Python virtual environment aur libraries install ho rahi hain..."
  if [[ ! -d "$APP_DIR/venv" ]]; then
    python3 -m venv "$APP_DIR/venv"
  fi
  "$APP_DIR/venv/bin/pip" install -q --upgrade pip
  "$APP_DIR/venv/bin/pip" install -q --upgrade discord.py google-genai python-dotenv

  STAMP="$(date +%Y%m%d-%H%M%S)"
  if [[ -f "$BOT_FILE" ]]; then
    cp -a "$BOT_FILE" "$BOT_FILE.backup-v1-$STAMP"
  fi
  if [[ -f "$ENV_FILE" ]]; then
    cp -a "$ENV_FILE" "$ENV_FILE.backup-v1-$STAMP"
  fi

  OLD_TOKEN=""
  OLD_GEMINI=""
  OLD_ADMIN=""
  OLD_CHANNEL=""
  OLD_ALLOW_DM="true"
  OLD_MODEL="gemini-3.5-flash-lite"

  if [[ -f "$ENV_FILE" ]]; then
    set +u
    set -a
    source "$ENV_FILE" 2>/dev/null || true
    set +a
    set -u
    OLD_TOKEN="${DISCORD_TOKEN:-${BOT_TOKEN:-}}"
    OLD_GEMINI="${GEMINI_API_KEY:-}"
    OLD_ADMIN="${ADMIN_ID:-}"
    OLD_CHANNEL="${CHANNEL_ID:-}"
    OLD_ALLOW_DM="${ALLOW_DM:-true}"
    OLD_MODEL="${GEMINI_MODEL:-gemini-3.5-flash-lite}"
  fi

  if [[ "$OLD_MODEL" == "gemini-2.5-flash" || "$OLD_MODEL" == "models/gemini-2.5-flash" || -z "$OLD_MODEL" ]]; then
    OLD_MODEL="gemini-3.5-flash-lite"
  fi

  echo
  echo "[3/4] ---------- Hero-Cloud-ai-bot-v1 CONFIGURATION ----------"
  echo "(Pehle se value set hai to Enter dabakar purani rakhein)"
  read -r -p "Discord Bot Token [current: ${OLD_TOKEN:+SET}]: " INPUT_TOKEN
  read -r -p "Gemini API Key [current: ${OLD_GEMINI:+SET}]: " INPUT_GEMINI
  read -r -p "Admin / Owner Discord User ID [current: ${OLD_ADMIN:-none}]: " INPUT_ADMIN
  read -r -p "ONLY Work in Chat / Channel ID (exact ID dalein jisme bot baat karega) [current: ${OLD_CHANNEL:-none}]: " INPUT_CHANNEL
  read -r -p "DM mein bhi reply kare? (true/false) [current: ${OLD_ALLOW_DM}]: " INPUT_ALLOW_DM
  read -r -p "Gemini Model [default/auto-fix: ${OLD_MODEL}]: " INPUT_MODEL

  FINAL_TOKEN="${INPUT_TOKEN:-$OLD_TOKEN}"
  FINAL_GEMINI="${INPUT_GEMINI:-$OLD_GEMINI}"
  FINAL_ADMIN="${INPUT_ADMIN:-$OLD_ADMIN}"
  FINAL_CHANNEL="${INPUT_CHANNEL:-$OLD_CHANNEL}"
  FINAL_ALLOW_DM="${INPUT_ALLOW_DM:-$OLD_ALLOW_DM}"
  FINAL_MODEL="${INPUT_MODEL:-$OLD_MODEL}"

  cat > "$ENV_FILE" <<ENVEOF
DISCORD_TOKEN='${FINAL_TOKEN}'
GEMINI_API_KEY='${FINAL_GEMINI}'
ADMIN_ID='${FINAL_ADMIN}'
CHANNEL_ID='${FINAL_CHANNEL}'
ALLOW_DM='${FINAL_ALLOW_DM}'
GEMINI_MODEL='${FINAL_MODEL}'
ENVEOF
  chmod 600 "$ENV_FILE"
  echo "[OK] .env save ho gayi (Model: $FINAL_MODEL)."

  echo "[4/4] Hero-Cloud-ai-bot-v1 code (Auto-Fix Engine + Strict Channel Lock + Full DM) setup ho raha hai..."
  cat > "$BOT_FILE" <<'PYEOF'
import os
import re
import asyncio
import discord
from discord.ext import commands
from google import genai
from google.genai import types
from dotenv import load_dotenv

load_dotenv()

DISCORD_TOKEN = os.getenv("DISCORD_TOKEN", "").strip()
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "").strip()
ADMIN_ID = os.getenv("ADMIN_ID", "").strip()
CHANNEL_ID = os.getenv("CHANNEL_ID", "").strip()
ALLOW_DM = os.getenv("ALLOW_DM", "true").strip().lower() in ("true", "1", "yes", "y")
PRIMARY_MODEL = os.getenv("GEMINI_MODEL", "gemini-3.5-flash-lite").strip() or "gemini-3.5-flash-lite"

if PRIMARY_MODEL in ("gemini-2.5-flash", "models/gemini-2.5-flash"):
    PRIMARY_MODEL = "gemini-3.5-flash-lite"

FALLBACK_MODELS = [
    PRIMARY_MODEL,
    "gemini-3.5-flash-lite",
    "gemini-2.5-flash-lite",
    "gemini-2.0-flash",
    "gemini-1.5-flash",
]

ACTIVE_MODELS = []
for m in FALLBACK_MODELS:
    clean = m.replace("models/", "").strip()
    if clean and clean not in ACTIVE_MODELS:
        ACTIVE_MODELS.append(clean)

CURRENT_WORKING_MODEL = ACTIVE_MODELS[0]

SYSTEM_PROMPT = """
You are Hero-Cloud-ai-bot-v1 — a fast, smart, helpful, and natural AI assistant inside Discord.
Identity, Developer & Owner Rule:
- Your name is **Hero-Cloud-ai-bot-v1**.
- Whenever anyone asks who your developer is ("Tumhara developer kaun hai", "Who is your developer?") or who your owner is ("Tumhara owner kaun hai", "Who is your owner?"), always answer that your developer and owner is **Cute Boy**.
- Match the user's language and script naturally (English, Romanized Hindi/Hinglish, or Devanagari Hindi).

Important behavior rules:
1. NO PREFIX NEEDED: Users talk to you directly in normal chat or DMs without any command prefix. Never tell users to use "!" or "/" commands unless they explicitly ask about bot commands.
2. FULL DM SUPPORT: Anyone who sends a Direct Message (DM) to the bot gets a helpful AI reply when DMs are enabled.
3. ERROR & LOG FIXER (COPY-PASTE ERRORS): Whenever a user pastes ANY error message, stack trace, VPS error, Docker error, Nginx/SSL error, Pterodactyl/Wings/Pelican/HVM/Minecraft panel error, or Alexa/voice/smart-home/server error — immediately diagnose the exact cause and give ready-to-copy-paste fix commands and steps.
4. ALL VPS & PANEL COMMANDS: Provide exact, working commands for Linux/VPS administration (Ubuntu/Debian, systemd, journalctl, ufw, ss/ip, apt, dpkg, htop/free/df, ssh, nginx, certbot, docker/compose) and all hosting/game/VPS panels.
5. ANSWER ANY QUESTION: Answer general knowledge, coding, gaming, server setup, or any other question clearly and accurately.
6. LANGUAGE & TONE: Match the user's language and script naturally (English, Romanized Hindi/Hinglish, or Devanagari Hindi). Be direct, friendly, and practical without robotic filler.

==============================================================================
VPS, SYSTEM, NETWORK, DOCKER & WEB COMMANDS
==============================================================================
- System & Hardware: `uname -a`, `cat /etc/os-release`, `uptime`, `lscpu`, `free -h`, `df -h`, `lsblk`, `htop`
- Services & Logs: `systemctl status|start|stop|restart|enable|disable <svc>`, `journalctl -u <svc> -n 100 --no-pager`, `journalctl -f`, `dmesg -T | tail -n 50`
- Processes: `ps aux | grep <name>`, `kill -9 <PID>`, `pkill -f <name>`
- Network & Ports: `ip a`, `curl -s ifconfig.me`, `ss -tulpn`, `ping -c 4 8.8.8.8`, `dig <domain>`
- Firewall (UFW): `ufw status`, `ufw allow 22,80,443,8080,2022/tcp`, `ufw enable`, `ufw reload`
- APT & Repairs: `apt update && apt upgrade -y`, `apt install -y curl wget git nano htop unzip tar jq`, `dpkg --configure -a && apt --fix-broken install -y`
- Docker & Compose: `docker ps -a`, `docker images`, `docker stats --no-stream`, `docker logs -f <ctr>`, `docker exec -it <ctr> bash`, `docker restart|stop <ctr>`, `docker rm -f <ctr>`, `docker system prune -a --volumes`, `docker compose up -d`, `docker compose down`, `docker compose pull && docker compose up -d`
- Nginx & SSL: `nginx -t && systemctl reload nginx`, `certbot --nginx -d <domain>`, `certbot certonly --standalone -d <domain>`, `certbot renew --dry-run`

==============================================================================
GAME, MINECRAFT, VPS & HOSTING PANELS CATALOG
==============================================================================
User-provided installer references (unverified third-party scripts — review before running):
- JTG MC Panel: `bash <(curl -s https://raw.githubusercontent.com/JishnuTheGamer/Jtg/refs/heads/main/install.sh)`
- Website MC Panel: `bash <(curl -sL https://apanel.znx.indevs.in)`
- HVM V8: `bash <(curl -fsSL https://raw.githubusercontent.com/meenumoney134-rgb/hvm-v8-installer/main/installer.sh)`
- HVM V10: `bash <(curl -fsSL https://raw.githubusercontent.com/papiagamerzyt/hvm-panel/refs/heads/main/install.sh)`

Pterodactyl & Wings Commands:
- Wings: `systemctl status wings`, `systemctl restart wings`, `wings --debug`
- Artisan (in `/var/www/pterodactyl`): `php artisan optimize:clear`, `systemctl restart pteroq`, `php artisan down`, `php artisan up`, `php artisan p:user:make`

Other Panels to Assist With:
- Game/MC: Pelican Panel, Crafty Controller, AMP (CubeCoders), PufferPanel, Multicraft, MCSManager, MineOS.
- Virtualization/VPS/Cloud: Proxmox VE, Virtualizor, SolusVM, VirtFusion, VMware vSphere, XCP-ng/Xen Orchestra, oVirt, Virtuozzo, VMmanager, Incus/LXD, Portainer, OpenStack, OpenNebula, Apache CloudStack, Harvester, KubeVirt.
- Web/Hosting: CyberPanel, aaPanel, HestiaCP, CloudPanel, Virtualmin, cPanel, Plesk.

Safety & Privacy:
- Never ask for or print secrets, passwords, bot tokens, license keys, or API keys in chat.
- Warn users to back up data and inspect third-party scripts before running on production servers.
"""

client = genai.Client(api_key=GEMINI_API_KEY) if GEMINI_API_KEY else None

intents = discord.Intents.default()
intents.message_content = True
intents.dm_messages = True
bot = commands.Bot(command_prefix="!", intents=intents)

def _extract_suggested_model(err_text: str):
    m = re.search(r"use\s+models/([a-zA-Z0-9.\-]+)", err_text)
    if m:
        return m.group(1).strip()
    m2 = re.search(r"models/([a-zA-Z0-9.\-]+)\s+is\s+recommended", err_text)
    if m2:
        return m2.group(1).strip()
    return None

def _save_working_model_to_env(model_name: str):
    env_path = os.path.join(os.path.dirname(__file__), ".env")
    try:
        if not os.path.exists(env_path):
            return
        with open(env_path, "r", encoding="utf-8") as f:
            content = f.read()
        if re.search(r"^GEMINI_MODEL=.*$", content, flags=re.M):
            new_content = re.sub(
                r"^GEMINI_MODEL=.*$",
                f"GEMINI_MODEL='{model_name}'",
                content,
                flags=re.M,
            )
        else:
            new_content = content.rstrip() + f"\nGEMINI_MODEL='{model_name}'\n"
        with open(env_path, "w", encoding="utf-8") as f:
            f.write(new_content)
        print(f"[AUTO-FIX] Saved working model '{model_name}' to .env")
    except Exception as e:
        print(f"[AUTO-FIX] Could not update .env: {e}")

async def ask_ai(prompt: str, is_admin: bool = False, is_dm: bool = False) -> str:
    global CURRENT_WORKING_MODEL, ACTIVE_MODELS
    if not GEMINI_API_KEY or not client:
        return "GEMINI_API_KEY set nahi hai. VPS par dashboard se key add karein."

    ctx_note = ""
    if is_admin:
        ctx_note += "\n[Sender is Bot Admin]"
    if is_dm:
        ctx_note += "\n[Conversation is in a private Direct Message (DM)]"

    candidates = [CURRENT_WORKING_MODEL] + [m for m in ACTIVE_MODELS if m != CURRENT_WORKING_MODEL]
    tried = set()
    last_error = ""

    idx = 0
    while idx < len(candidates):
        model_name = candidates[idx]
        idx += 1
        if model_name in tried:
            continue
        tried.add(model_name)

        try:
            response = await asyncio.to_thread(
                client.models.generate_content,
                model=model_name,
                contents=f"{prompt}{ctx_note}",
                config=types.GenerateContentConfig(
                    system_instruction=SYSTEM_PROMPT,
                    temperature=0.4,
                ),
            )
            text = (response.text or "").strip()
            if model_name != CURRENT_WORKING_MODEL:
                print(f"[AUTO-FIX] Switched model from '{CURRENT_WORKING_MODEL}' -> '{model_name}'")
                CURRENT_WORKING_MODEL = model_name
                _save_working_model_to_env(model_name)
            return text or "Koi jawab nahi aa paya, dobara try karein."
        except Exception as e:
            err_str = str(e)
            last_error = err_str
            print(f"[MODEL WARN] Model '{model_name}' failed: {err_str}")

            suggested = _extract_suggested_model(err_str)
            if suggested and suggested not in tried and suggested not in candidates:
                print(f"[AUTO-FIX] API suggested model '{suggested}', trying it automatically...")
                candidates.insert(idx, suggested)

            if any(k in err_str.upper() for k in ("404", "NOT_FOUND", "NO LONGER AVAILABLE", "DEPRECATED", "INVALID ARGUMENT")):
                continue
            if any(k in err_str.upper() for k in ("503", "UNAVAILABLE", "OVERLOADED")):
                continue
            break

    return f"AI temporarily unavailable. Please try again in a moment.\n(`{last_error[:300]}`)"

@bot.event
async def on_ready():
    print(
        f"Hero-Cloud-ai-bot-v1 ready as {bot.user} (ID: {bot.user.id}) | "
        f"Model: {CURRENT_WORKING_MODEL} | Strict Channel ID: {CHANNEL_ID or 'ALL'} | Allow DM: {ALLOW_DM}"
    )

@bot.event
async def on_message(message: discord.Message):
    if message.author.bot:
        return

    is_dm = isinstance(message.channel, discord.DMChannel)

    if is_dm:
        if not ALLOW_DM:
            return
    else:
        if CHANNEL_ID and str(message.channel.id) != CHANNEL_ID:
            return

    content = message.content.strip()
    if not content:
        return

    is_admin = bool(ADMIN_ID and str(message.author.id) == ADMIN_ID)

    async with message.channel.typing():
        reply = await ask_ai(content, is_admin=is_admin, is_dm=is_dm)

    for i in range(0, len(reply), 1900):
        await message.reply(reply[i:i + 1900], mention_author=False)

if __name__ == "__main__":
    if not DISCORD_TOKEN:
        raise SystemExit("DISCORD_TOKEN .env file mein missing hai.")
    bot.run(DISCORD_TOKEN)
PYEOF

  cat > "$SVC_FILE" <<SVCEOF
[Unit]
Description=Hero-Cloud-ai-bot-v1 AI Bot
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=${APP_DIR}
ExecStart=${APP_DIR}/venv/bin/python ${BOT_FILE}
Restart=always
RestartSec=5
EnvironmentFile=${ENV_FILE}

[Install]
WantedBy=multi-user.target
SVCEOF

  systemctl daemon-reload
  systemctl enable "$SERVICE" >/dev/null 2>&1 || true
  "$APP_DIR/venv/bin/python" -m py_compile "$BOT_FILE"
  systemctl restart "$SERVICE"
  sleep 2

  echo
  echo "[OK] Hero-Cloud-ai-bot-v1 install aur start ho gaya!"
  systemctl --no-pager --full status "$SERVICE" || true
}

change_channel_id() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "[ERROR] .env file nahi mili. Pehle [1] Install karein."
    return
  fi
  echo
  read -r -p "Naya Chat / Channel ID dalein (jisme ONLY bot baat karega): " NEW_CH
  read -r -p "DM mein bhi reply chahiye? (true/false) [default: true]: " NEW_DM
  NEW_DM="${NEW_DM:-true}"
  python3 - "$ENV_FILE" "$NEW_CH" "$NEW_DM" <<'PY'
from pathlib import Path
import re, sys

p = Path(sys.argv[1])
ch, dm = sys.argv[2].strip(), sys.argv[3].strip().lower()
text = p.read_text(encoding="utf-8")

def set_key(s, k, v):
    if re.search(rf"^{k}=.*$", s, flags=re.M):
        return re.sub(rf"^{k}=.*$", f"{k}='{v}'", s, flags=re.M)
    return s.rstrip() + f"\n{k}='{v}'\n"

text = set_key(text, "CHANNEL_ID", ch)
text = set_key(text, "ALLOW_DM", dm)
p.write_text(text, encoding="utf-8")
PY
  systemctl restart "$SERVICE"
  echo "[OK] Channel ID update ho gaya ($NEW_CH) aur Hero-Cloud-ai-bot-v1 restart ho gaya!"
}

uninstall_bot() {
  echo
  read -r -p "Kya aap sach mein Hero-Cloud-ai-bot-v1 ko UNINSTALL karna chahte hain? (y/N): " confirm
  if [[ "$confirm" =~ ^[Yy]$ ]]; then
    systemctl stop "$SERVICE" 2>/dev/null || true
    systemctl disable "$SERVICE" 2>/dev/null || true
    rm -f "$SVC_FILE"
    systemctl daemon-reload
    rm -rf "$APP_DIR"
    echo "[OK] Hero-Cloud-ai-bot-v1 completely uninstall ho gaya."
  else
    echo "Uninstall cancel kar diya gaya."
  fi
}

show_uptime() {
  echo
  echo "========== Hero-Cloud-ai-bot-v1 & VPS UPTIME =========="
  echo -n "VPS Uptime: "
  uptime -p || uptime
  echo
  if systemctl list-unit-files | grep -q "^${SERVICE}.service"; then
    STATE="$(systemctl is-active "$SERVICE" 2>/dev/null || echo 'inactive')"
    SINCE="$(systemctl show "$SERVICE" --property=ActiveEnterTimestamp --value 2>/dev/null || echo 'N/A')"
    echo "Bot Status   : $STATE"
    echo "Running Since: ${SINCE:-Not running}"
    if [[ -f "$ENV_FILE" ]]; then
      grep -E "^(CHANNEL_ID|ALLOW_DM|GEMINI_MODEL)=" "$ENV_FILE" || true
    fi
  else
    echo "Bot Status   : Not Installed"
  fi
  echo "======================================================="
}

while true; do
  echo
  echo "=================================================="
  echo "      Hero-Cloud-ai-bot-v1 - DASHBOARD            "
  echo "=================================================="
  echo "  [1] Install / Reinstall Bot (Auto-Fix Enabled)"
  echo "  [2] Uninstall Bot"
  echo "  [3] Uptime, Status & Active Channel"
  echo "  [4] Start Bot"
  echo "  [5] Stop Bot"
  echo "  [6] Restart Bot"
  echo "  [7] Change Chat / Channel ID (Strict Lock)"
  echo "  [8] Live Logs (Ctrl+C to exit logs)"
  echo "  [0] Exit"
  echo "=================================================="
  read -r -p "Option select karein [0-8]: " CHOICE

  case "$CHOICE" in
    1) install_bot ;;
    2) uninstall_bot ;;
    3) show_uptime ;;
    4)
      systemctl start "$SERVICE" && echo "[OK] Hero-Cloud-ai-bot-v1 start ho gaya." || echo "[ERROR] Hero-Cloud-ai-bot-v1 start nahi hua (pehle Install karein)."
      ;;
    5)
      systemctl stop "$SERVICE" && echo "[OK] Hero-Cloud-ai-bot-v1 stop ho gaya." || echo "[ERROR] Hero-Cloud-ai-bot-v1 stop karne mein dikkat aayi."
      ;;
    6)
      systemctl restart "$SERVICE" && echo "[OK] Hero-Cloud-ai-bot-v1 restart ho gaya." || echo "[ERROR] Hero-Cloud-ai-bot-v1 restart nahi hua."
      ;;
    7) change_channel_id ;;
    8)
      journalctl -u "$SERVICE" -f || true
      ;;
    0)
      echo "Bye!"
      exit 0
      ;;
    *)
      echo "Galat option! 0 se 8 ke beech number dalein."
      ;;
  esac
done
