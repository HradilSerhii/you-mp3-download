#!/data/data/com.termux/files/usr/bin/bash
# YouTube Two-Click MP3 Downloader for Termux
# Original idea: MKZ. Improved version.
#
# Usage: share a YouTube link to Termux -> MP3 lands in Music.

set -eu

export DEBIAN_FRONTEND=noninteractive

MUSIC_DIR="$HOME/storage/shared/Music"
CONF_DIR="$HOME/.config/yt-dlp"
BIN_DIR="$HOME/bin"

log()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ -n "${PREFIX:-}" ] && [ -d "$PREFIX" ] || die "Этот скрипт нужно запускать в Termux."

log "Установка началась!"

# 1. Доступ к хранилищу
if [ ! -d "$HOME/storage/shared" ]; then
    log "Запрашиваю доступ к хранилищу — подтвердите запрос на экране."
    termux-setup-storage
    for _ in $(seq 1 30); do
        [ -d "$HOME/storage/shared" ] && break
        sleep 1
    done
    [ -d "$HOME/storage/shared" ] || die "Доступ к хранилищу не выдан. Запустите скрипт ещё раз и разрешите доступ."
fi

# 2. Пакеты
log "Обновляю пакеты..."
pkg update -y -o Dpkg::Options::="--force-confold"
pkg upgrade -y -o Dpkg::Options::="--force-confold"

log "Ставлю python, ffmpeg и зависимости..."
pkg install -y python ffmpeg termux-api

log "Ставлю/обновляю yt-dlp..."
pip install --upgrade --no-cache-dir yt-dlp

command -v yt-dlp >/dev/null 2>&1 || die "yt-dlp не установился."

# 3. Папки
mkdir -p "$MUSIC_DIR" "$CONF_DIR" "$BIN_DIR"

# 4. Конфиг yt-dlp (старый сохраняем в бэкап)
if [ -f "$CONF_DIR/config" ]; then
    cp "$CONF_DIR/config" "$CONF_DIR/config.bak"
    warn "Старый конфиг сохранён: $CONF_DIR/config.bak"
fi

cat > "$CONF_DIR/config" <<EOF
--no-mtime
--no-playlist
--ignore-errors
--restrict-filenames
--embed-metadata
--embed-thumbnail
--convert-thumbnails jpg
-o $MUSIC_DIR/%(title)s.%(ext)s
-x
--audio-format mp3
--audio-quality 320K
EOF

# 5. Обработчик ссылок из меню «Поделиться»
cat > "$BIN_DIR/termux-url-opener" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
url="${1:-}"

if [ -z "$url" ]; then
    echo "Ссылка не получена."
    sleep 3
    exit 1
fi

if yt-dlp -- "$url"; then
    command -v termux-media-scan >/dev/null 2>&1 \
        && termux-media-scan "$HOME/storage/shared/Music" >/dev/null 2>&1
    command -v termux-notification >/dev/null 2>&1 \
        && termux-notification --title "MP3 Downloader" --content "Загрузка завершена"
    echo "Готово! Файл в папке Music."
else
    command -v termux-notification >/dev/null 2>&1 \
        && termux-notification --title "MP3 Downloader" --content "Ошибка загрузки"
    echo "Ошибка загрузки. Обновите yt-dlp: pip install -U yt-dlp"
    sleep 5
    exit 1
fi
sleep 2
EOF
chmod +x "$BIN_DIR/termux-url-opener"

echo
log "YouTube Two-Click MP3 Downloader успешно установлен!"
echo "Папка загрузки: Music"
echo "Обновление yt-dlp: pip install -U yt-dlp"
echo "..:: Coded By MKZ ::.."
