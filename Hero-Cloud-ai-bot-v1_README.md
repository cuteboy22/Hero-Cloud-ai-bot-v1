# Hero-Cloud-ai-bot-v1

A Discord AI assistant bot developed and owned by **Cute Boy**, featuring natural prefix-free replies, full DM support, automatic Gemini model fallback/self-healing, strict channel locking, and a complete VPS/panel command & error-fixing assistant.

**Repository:** `https://github.com/cuteboy22/Hero-Cloud-ai-bot-v1.git`

## Features

- **No Command Prefix Needed:** Users talk directly in server chat or DMs without typing `!` or `/`.
- **Full DM Support (`ALLOW_DM=true` by default):** Anyone who sends a Direct Message (DM) to the bot receives an automatic AI reply.
- **Strict Channel Lock:** Lock server chat replies to a single `CHANNEL_ID` and update it anytime from the dashboard menu (`[7]`).
- **Auto-Fix Gemini Model Engine:** Uses `gemini-3.5-flash-lite` by default with automatic fallback and `.env` updates if a model returns `404` / `NOT_FOUND`.
- **Developer & Owner Identity:** Answers questions about its developer or owner as **Cute Boy**.
- **VPS, Panel & Copy-Paste Error Fixer:** Helps with Linux/VPS commands, Docker, Nginx/SSL, Pterodactyl/Wings, HVM V8/V10, JTG MC Panel, Website MC Panel, and copy-paste error logs.
- **Interactive CLI Dashboard:** `[1] Install / Reinstall`, `[2] Uninstall`, `[3] Uptime & Status`, `[4] Start`, `[5] Stop`, `[6] Restart`, `[7] Change Chat / Channel ID`, `[8] Live Logs`, `[0] Exit`.

## Quick Install (Ubuntu / Debian VPS)

```bash
git clone https://github.com/cuteboy22/Hero-Cloud-ai-bot-v1.git
cd Hero-Cloud-ai-bot-v1
sudo bash install.sh
```

Choose **`[1] Install / Reinstall Bot`** from the menu. After Python packages are installed, enter:
1. **Discord Bot Token**
2. **Gemini API Key** (from [Google AI Studio](https://aistudio.google.com/))
3. **Admin / Owner Discord User ID**
4. **Chat / Channel ID** (for strict server channel lock)
5. **Allow DM** (`true` by default)
6. **Gemini Model** (`gemini-3.5-flash-lite` default)

## Security Note

Never commit `.env`, bot tokens, or API keys to GitHub. `.gitignore` is included to keep `.env` and `venv/` out of version control.
