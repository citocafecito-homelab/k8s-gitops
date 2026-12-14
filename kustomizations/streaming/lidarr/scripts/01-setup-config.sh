#!/bin/sh
set -e
source /scripts/common.sh


echo "--- Detectado Alpine: Instalando con apk ---"
apk add --no-cache flac aubio yt-dlp ffmpeg

yt-dlp --version

echo "--- Instalación finalizada ---"
send_ntfy "Lidarr - Init" \
          "Configuración de inicio realizada con éxito" \
          "music,lock" \
          "low"