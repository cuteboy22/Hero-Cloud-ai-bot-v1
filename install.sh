#!/usr/bin/env bash
# ==============================================================================
# HERO CLOUD - Interactive Terminal Dashboard (Animated ANSI CLI Edition)
# Repo: https://github.com/cuteboy22/Hero-Cloud-ai-bot-v1.git
# Developer & Owner: Cute Boy
# Default Model: gemini-3.5-flash-lite (with auto-fix & fallback)
# ==============================================================================
set -Eeuo pipefail

APP_DIR="/opt/hero-cloud-ai-bot-v1"
SERVICE="hero-cloud-ai-bot-v1"
BOT_FILE="$APP_DIR/bot_v1.py"
ENV_FILE="$APP_DIR/.env"
SVC_FILE="/etc/systemd/system/${SERVICE}.service"

# ANSI Colors (Neon Cyan, Purple, Yellow, Green, Red)
CYAN='\033[1;36m'
BLUE='\033[1;34m'
PURPLE='\033[1;35m'
YELLOW='\033[1;33m'
GREEN='\033[1;32m'
RED='\033[1;31m'
WHITE='\033[1;37m'
DIM='\033[2m'
RESET='\033[0m'
BG_RED='\033[41;97m'
BG_CYAN='\033[46;30m'
BG_PURPLE='\033[45;97m'
BG_GREEN='\033[42;30m'
BG_BLUE='\033[44;97m'

if [[ "$EUID" -ne 0 ]]; then
  echo -e "${RED}Run as root: sudo bash install.sh${RESET}"
  exit 1
fi

animate_action() {
  local label="$1"
  local spin='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
  echo
  for ((i=0; i<16; i++)); do
    local ch="${spin:i%10:1}"
    printf "\r  ${CYAN}%s${RESET} ${WHITE}%s${RESET} ${PURPLE}[%s]${RESET}" "$ch" "$label" "$(printf '#%.0s' $(seq 1 $((i+1))))"
    sleep 0.04
  done
  printf "\r  ${GREEN}✔${RESET} ${WHITE}%s${RESET} ${GREEN}[DONE]${RESET}                \n" "$label"
  sleep 0.15
}

get_cpu_usage() {
  awk '/^cpu /{u=$2+$4; t=$2+$4+$5; if (t>0) printf "%.0f%%", (u*100)/t; else print "0%"}' /proc/stat 2>/dev/null || echo "0%"
}

get_ram_usage() {
  free -m 2>/dev/null | awk '/Mem:/{if ($2>0) printf "%.0f%%", ($3*100)/$2; else print "0%"}' || echo "0%"
}

get_uptime_short() {
  uptime -p 2>/dev/null | sed 's/^up //' || echo "N/A"
}

get_bot_status() {
  if systemctl is-active --quiet "$SERVICE" 2>/dev/null; then
    echo -e "${GREEN}● ONLINE${RESET}"
  else
    echo -e "${RED}● OFFLINE${RESET}"
  fi
}

draw_dashboard() {
  clear
  local HOST_TAG
  HOST_TAG="$(hostname -s 2>/dev/null || echo 'hero-cloud')"
  local UP_STR
  UP_STR="$(get_uptime_short)"
  local CPU_STR
  CPU_STR="$(get_cpu_usage)"
  local RAM_STR
  RAM_STR="$(get_ram_usage)"
  local BOT_ST
  BOT_ST="$(get_bot_status)"

  echo -e " ${BG_BLUE} ▣ ${HOST_TAG} ${RESET}  ${BG_PURPLE} ⏱ ${UP_STR} ${RESET}  ${BG_GREEN} ▣ CPU ${CPU_STR} ${RESET}  ${BG_CYAN} ▤ RAM ${RAM_STR} ${RESET}"
  echo
  echo -e "${CYAN}  ██╗  ██╗███████╗██████╗  ██████╗      ██████╗██╗      ██████╗ ██╗   ██╗██████╗ ${RESET}"
  echo -e "${PURPLE}  ██║  ██║██╔════╝██╔══██╗██╔═══██╗    ██╔════╝██║     ██╔═══██╗██║   ██║██╔══██╗${RESET}"
  echo -e "${PURPLE}  ███████║█████╗  ██████╔╝██║   ██║    ██║     ██║     ██║   ██║██║   ██║██║  ██║${RESET}"
  echo -e "${YELLOW}  ██╔══██║██╔══╝  ██╔══██╗██║   ██║    ██║     ██║     ██║   ██║██║   ██║██║  ██║${RESET}"
  echo -e "${YELLOW}  ██║  ██║███████╗██║  ██║╚██████╔╝    ╚██████╗███████╗╚██████╔╝╚██████╔╝██████╔╝${RESET}"
  echo -e "${DIM}  ╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝ ╚═════╝      ╚═════╝╚══════╝ ╚═════╝  ╚═════╝ ╚═════╝ ${RESET}"
  echo -e "${DIM}                  NOBITA EDITION  —  HERO CLOUD AI BOT v1${RESET}"
  echo -e "${DIM}────────────────────────────────────────────────────────────────────────────────${RESET}"
  echo -e "  ${WHITE}● SYSTEM STATUS${RESET}"
  echo -e "    CPU Usage: ${CYAN}${CPU_STR}${RESET}     RAM Usage: ${PURPLE}${RAM_STR}${RESET}     Bot: ${BOT_ST}     Network: ${GREEN}● CONNECTED${RESET}"
  echo
  echo -e "  ${CYAN}▶ DEPLOYMENT & SERVICES${RESET}"
  echo -e "    ├─ ${CYAN}[1]${RESET} ${WHITE}Install / Reinstall Bot${RESET}    ├─ ${PURPLE}[5]${RESET} ${WHITE}Stop Bot${RESET}"
  echo -e "    ├─ ${CYAN}[2]${RESET} ${WHITE}Uninstall Bot${RESET}              ├─ ${PURPLE}[6]${RESET} ${WHITE}Restart Bot${RESET}"
  echo -e "    ├─ ${CYAN}[3]${RESET} ${WHITE}Uptime, Status & Channel${RESET}   ├─ ${PURPLE}[7]${RESET} ${WHITE}Change Chat / Channel ID${RESET}"
  echo -e "    └─ ${GREEN}[8]${RESET} ${GREEN}Live Logs (Ctrl+C exit)${RESET}"
  echo
  echo -e "  ${PURPLE}⚙ MAINTENANCE & TOOLS${RESET}"
  echo -e "    ├─ ${CYAN}[4]${RESET} ${WHITE}Start Bot${RESET}                  └─ ${BG_RED} [0] SHUTDOWN / EXIT ${RESET}"
  echo -e "${DIM}────────────────────────────────────────────────────────────────────────────────${RESET}"
}

install_bot() {
  animate_action "Preparing Hero Cloud Installer"
  mkdir -p "$APP_DIR"

  echo -e "${CYAN}[1/4]${RESET} System packages install ho rahe hain..."
  apt-get update -qq
  apt-get install -y -qq python3 python3-venv python3-pip curl unzip git >/dev/null

  echo -e "${CYAN}[2/4]${RESET} Python virtual environment aur libraries install ho rahi hain..."
  if [[ ! -d "$APP_DIR/venv" ]]; then
    python3 -m venv "$APP_DIR/venv"
  fi
  "$APP_DIR/venv/bin/pip" install -q --upgrade pip
  "$APP_DIR/venv/bin/pip" install -q --upgrade discord.py google-genai python-dotenv

  STAMP="$(date +%Y%m%d-%H%M%S)"
  [[ -f "$BOT_FILE" ]] && cp -a "$BOT_FILE" "$BOT_FILE.backup-v1-$STAMP"
  [[ -f "$ENV_FILE" ]] && cp -a "$ENV_FILE" "$ENV_FILE.backup-v1-$STAMP"

  OLD_TOKEN=""
  OLD_GEMINI=""
  OLD_ADMIN=""
  OLD_CHANNEL=""
  OLD_ALLOW_DM="true"
  OLD_MODEL="gemini-3.5-flash-lite"

  if [[ -f "$ENV_FILE" ]]; then
    set +u; set -a
    source "$ENV_FILE" 2>/dev/null || true
    set +a; set -u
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
  echo -e "${PURPLE}[3/4] ---------- HERO CLOUD CONFIGURATION ----------${RESET}"
  echo -e "${DIM}(Pehle se value set hai to Enter dabakar purani rakhein)${RESET}"
  read -r -p "Discord Bot Token [current: ${OLD_TOKEN:+SET}]: " INPUT_TOKEN
  read -r -p "Gemini API Key [current: ${OLD_GEMINI:+SET}]: " INPUT_GEMINI
  read -r -p "Admin / Owner Discord User ID [current: ${OLD_ADMIN:-none}]: " INPUT_ADMIN
  read -r -p "ONLY Work in Chat / Channel ID [current: ${OLD_CHANNEL:-none}]: " INPUT_CHANNEL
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

  echo -e "${CYAN}[4/4]${RESET} Hero Cloud Bot code setup ho raha hai..."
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
You are Hero Cloud (Hero-Cloud-ai-bot-v1) — a fast, smart, helpful, and natural AI assistant inside Discord.
Identity, Developer & Owner Rule:
- Your name is **Hero Cloud**.
- Whenever anyone asks who your developer is or who your owner is, always answer that your developer and owner is **Cute Boy**.
- Match the user's language and script naturally (English, Romanized Hindi/Hinglish, or Devanagari Hindi).

Important behavior rules:
1. NO PREFIX NEEDED: Users talk to you directly in normal chat or DMs without any command prefix.
2. FULL DM SUPPORT: Anyone who sends a DM gets an AI reply when DMs are enabled.
3. ERROR & LOG FIXER: Diagnose pasted errors and give ready-to-copy-paste fix commands.
4. ALL VPS & PANEL COMMANDS: Help with Ubuntu/Debian, systemd, journalctl, ufw, docker, nginx, certbot, Pterodactyl/Wings, and hosting panels.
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
            new_content = re.sub(r"^GEMINI_MODEL=.*$", f"GEMINI_MODEL='{model_name}'", content, flags=re.M)
        else:
            new_content = content.rstrip() + f"\nGEMINI_MODEL='{model_name}'\n"
        with open(env_path, "w", encoding="utf-8") as f:
            f.write(new_content)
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
                CURRENT_WORKING_MODEL = model_name
                _save_working_model_to_env(model_name)
            return text or "Koi jawab nahi aa paya, dobara try karein."
        except Exception as e:
            err_str = str(e)
            last_error = err_str
            suggested = _extract_suggested_model(err_str)
            if suggested and suggested not in tried and suggested not in candidates:
                candidates.insert(idx, suggested)
            if any(k in err_str.upper() for k in ("404", "NOT_FOUND", "NO LONGER AVAILABLE", "DEPRECATED", "INVALID ARGUMENT", "503", "UNAVAILABLE", "OVERLOADED")):
                continue
            break

    return f"AI temporarily unavailable.\n(`{last_error[:300]}`)"

@bot.event
async def on_ready():
    print(f"Hero Cloud ready as {bot.user} | Model: {CURRENT_WORKING_MODEL} | Channel: {CHANNEL_ID or 'ALL'} | DM: {ALLOW_DM}")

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
Description=Hero Cloud AI Bot v1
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
  animate_action "Starting Hero Cloud AI Bot"
  systemctl --no-pager --full status "$SERVICE" || true
  read -r -p "Enter dabakar Dashboard par wapas jayein..." _
}

change_channel_id() {
  if [[ ! -f "$ENV_FILE" ]]; then
    echo -e "${RED}[ERROR] .env file nahi mili. Pehle [1] Install karein.${RESET}"
    sleep 1.5
    return
  fi
  echo
  read -r -p "Naya Chat / Channel ID dalein: " NEW_CH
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
  animate_action "Updating Channel Lock ($NEW_CH)"
  sleep 1
}

uninstall_bot() {
  echo
  read -r -p "Kya aap sach mein Hero Cloud Bot ko UNINSTALL karna chahte hain? (y/N): " confirm
  if [[ "$confirm" =~ ^[Yy]$ ]]; then
    animate_action "Uninstalling Hero Cloud Bot"
    systemctl stop "$SERVICE" 2>/dev/null || true
    systemctl disable "$SERVICE" 2>/dev/null || true
    rm -f "$SVC_FILE"
    systemctl daemon-reload
    rm -rf "$APP_DIR"
    echo -e "${GREEN}[OK] Uninstall ho gaya.${RESET}"
    sleep 1.5
  fi
}

show_uptime() {
  animate_action "Checking System & Bot Status"
  echo -n "VPS Uptime: "; uptime -p || uptime
  echo
  if [[ -f "$ENV_FILE" ]]; then
    grep -E "^(CHANNEL_ID|ALLOW_DM|GEMINI_MODEL)=" "$ENV_FILE" || true
  fi
  echo
  systemctl --no-pager --full status "$SERVICE" || true
  echo
  read -r -p "Enter dabakar Dashboard par wapas jayein..." _
}

while true; do
  draw_dashboard
  echo -ne "  ${CYAN}↪ Enter Option (0-8):${RESET} "
  read -r CHOICE
  case "$CHOICE" in
    1) install_bot ;;
    2) uninstall_bot ;;
    3) show_uptime ;;
    4)
      systemctl start "$SERVICE" 2>/dev/null || true
      animate_action "Starting Bot Service"
      ;;
    5)
      systemctl stop "$SERVICE" 2>/dev/null || true
      animate_action "Stopping Bot Service"
      ;;
    6)
      systemctl restart "$SERVICE" 2>/dev/null || true
      animate_action "Restarting Bot Service"
      ;;
    7) change_channel_id ;;
    8)
      animate_action "Opening Live Logs (Ctrl+C to exit)"
      journalctl -u "$SERVICE" -f || true
      ;;
    0)
      animate_action "Shutting Down Hero Cloud Dashboard"
      exit 0
      ;;
    *)
      echo -e "  ${RED}Galat option! 0 se 8 ke beech number dalein.${RESET}"
      sleep 1
      ;;
  esac
done
