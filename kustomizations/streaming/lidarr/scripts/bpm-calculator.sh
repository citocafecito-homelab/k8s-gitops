#!/bin/bash

LOG="/config/logs/bpm-processor.log"

# Crear el directorio de logs si no existe.
if ! mkdir -p "$(dirname "$LOG")"; then
    echo "Error: no se pudo crear el directorio de logs: $LOG" >&2
    exit 1
fi

# Enviar stdout y stderr al log.
if ! exec >> "$LOG" 2>&1; then
    echo "Error: no se puede escribir en el log: $LOG" >&2
    exit 1
fi

log() {
    printf '%s  %s\n' "$(date '+%Y-%m-%d %H:%M:%S%z')" "$*"
}

procesar_archivo() {
    local archivo="$1"
    local bpm salida

    log "Procesando archivo: $archivo"

    if [ ! -f "$archivo" ]; then
        log "ERROR: el archivo no existe o no es accesible."
        return 1
    fi

    case "${archivo,,}" in
        *.flac)
            if ! command -v metaflac >/dev/null 2>&1; then
                log "ERROR: metaflac no está instalado o no está en PATH."
                return 1
            fi
            ;;
        *.mp3)
            if ! command -v mid3v2 >/dev/null 2>&1; then
                log "ERROR: mid3v2 no está instalado o no está en PATH."
                return 1
            fi
            ;;
        *.m4a)
            if ! command -v AtomicParsley >/dev/null 2>&1; then
                log "ERROR: AtomicParsley no está instalado o no está en PATH."
                return 1
            fi
            ;;
        *)
            log "Formato no compatible. Archivo omitido."
            return 0
            ;;
    esac

    if ! command -v aubio >/dev/null 2>&1; then
        log "ERROR: aubio no está instalado o no está en PATH."
        return 1
    fi

    log "Calculando BPM con aubio."

    # Los errores de aubio se escriben directamente en el log.
    if ! salida=$(aubio tempo "$archivo"); then
        log "ERROR: aubio no pudo analizar el archivo."
        return 1
    fi

    log "Salida de aubio: ${salida:-<vacía>}"

    bpm=$(printf '%s\n' "$salida" | awk '
        $1 ~ /^[0-9]+([.][0-9]+)?$/ && $1 + 0 > 0 {
            printf "%d", $1 + 0.5
            exit
        }
    ')

    if [ -z "$bpm" ] || [ "$bpm" -eq 0 ]; then
        log "ERROR: no se pudo obtener un BPM válido."
        return 1
    fi

    log "BPM detectado: $bpm. Escribiendo etiqueta."

    case "${archivo,,}" in
        *.flac)
            if ! metaflac --remove-tag=BPM --set-tag="BPM=$bpm" "$archivo"; then
                log "ERROR: metaflac no pudo escribir el BPM."
                return 1
            fi
            ;;
        *.mp3)
            if ! mid3v2 --TBPM "$bpm" "$archivo"; then
                log "ERROR: mid3v2 no pudo escribir el BPM."
                return 1
            fi
            ;;
        *.m4a)
            if ! AtomicParsley "$archivo" --bpm "$bpm" --overWrite; then
                log "ERROR: AtomicParsley no pudo escribir el BPM."
                return 1
            fi
            ;;
    esac

    log "OK: BPM $bpm guardado en: $archivo"
    return 0
}

evento="${lidarr_eventtype:-}"
errores=0
procesados=0

printf '\n%s\n' '------------------------------------------------------------'
log "Inicio del script. Evento: ${evento:-<no recibido>}"
log "Usuario: $(id)"
log "Directorio de trabajo: $(pwd)"
log "PATH: $PATH"

# Registrar las variables que Lidarr entrega al script.
log "Variables de entorno de Lidarr:"
env | grep '^lidarr_' | sort

case "$evento" in
    Test)
        log "OK: Lidarr pudo ejecutar el script."
        log "La prueba no analiza archivos ni comprueba las dependencias."
        ;;

    TrackRetag)
        if [ -z "${lidarr_trackfile_path:-}" ]; then
            log "ERROR: Lidarr no envió lidarr_trackfile_path."
            errores=1
        else
            procesados=1
            procesar_archivo "$lidarr_trackfile_path" || errores=1
        fi
        ;;

    AlbumDownload)
        if [ -z "${lidarr_addedtrackpaths:-}" ]; then
            log "ERROR: Lidarr no envió lidarr_addedtrackpaths."
            errores=1
        else
            IFS='|' read -r -a archivos <<< "$lidarr_addedtrackpaths"
            log "Archivos recibidos: ${#archivos[@]}"

            for archivo in "${archivos[@]}"; do
                [ -n "$archivo" ] || continue
                procesados=$((procesados + 1))
                procesar_archivo "$archivo" || errores=1
            done
        fi
        ;;

    *)
        log "Evento no configurado para procesar: ${evento:-<vacío>}"
        ;;
esac

log "Fin del script. Archivos procesados: $procesados. Código de salida: $errores"
exit "$errores"