#!/bin/bash
# =============================================================================
#  print_scheduler.sh
#  Part of : epson-l6270-toolkit — github.com/yingtze/epson-l6270-toolkit
#  Version : 1.0.0
#  Released: 2026-03-16
#  License : MIT
#
#  Jadwalkan print job pada waktu tertentu atau setelah X menit.
#  Usage: ./print_scheduler.sh <file> --at "HH:MM" [options]
#         ./print_scheduler.sh <file> --in <menit> [options]
#
#  Changelog: lihat CHANGELOG.md
# =============================================================================

PRINTER="EPSON_L6270_Series"
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

FILE=""; SCHEDULE_AT=""; SCHEDULE_IN=""
COPIES=1; PAPER="A4"; DUPLEX=false; QUALITY="normal"
BACKGROUND=false

usage() {
    echo -e "Usage: ${BOLD}./print_scheduler.sh${RESET} ${CYAN}<file>${RESET} [options]"
    echo ""
    echo "Waktu:"
    echo "  --at  <HH:MM>    Print pada jam tertentu hari ini, e.g. --at 08:30"
    echo "  --in  <menit>    Print N menit dari sekarang, e.g. --in 30"
    echo ""
    echo "Options:"
    echo "  -c  <n>          Copies (default: 1)"
    echo "  -m  <size>       Ukuran kertas (default: A4)"
    echo "  -d               Duplex"
    echo "  -q  <level>      Kualitas: draft, normal, high"
    echo "  --bg             Jalankan di background (tidak block terminal)"
    echo "  --list           Lihat semua scheduled jobs"
    echo "  --cancel <id>    Cancel job berdasarkan PID"
    echo ""
    echo "Contoh:"
    echo "  ./print_scheduler.sh laporan.pdf --at 09:00"
    echo "  ./print_scheduler.sh foto.jpg --in 15 -q high --bg"
    exit 0
}

list_jobs() {
    local log="$HOME/.print_scheduler.log"
    if [[ ! -f "$log" ]]; then
        echo -e "  Tidak ada scheduled jobs."
        exit 0
    fi
    echo -e "\n${BOLD}Scheduled Print Jobs:${RESET}"
    echo "$(printf '─%.0s' {1..50})"
    while IFS='|' read -r pid file sched_time; do
        if kill -0 "$pid" 2>/dev/null; then
            echo -e "  ${GREEN}●${RESET} PID $pid — $(basename "$file") — ${CYAN}$sched_time${RESET}"
        else
            echo -e "  ${RED}✗${RESET} PID $pid — $(basename "$file") — selesai/dibatalkan"
        fi
    done < "$log"
    echo ""
    exit 0
}

cancel_job() {
    local pid="$1"
    if kill "$pid" 2>/dev/null; then
        echo -e "${GREEN}✓ Job PID $pid dibatalkan.${RESET}"
    else
        echo -e "${RED}Job PID $pid tidak ditemukan atau sudah selesai.${RESET}"
    fi
    exit 0
}

[[ $# -eq 0 ]] && usage

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)    usage ;;
        --list)       list_jobs ;;
        --cancel)     cancel_job "$2" ;;
        --at)         SCHEDULE_AT="$2"; shift 2 ;;
        --in)         SCHEDULE_IN="$2"; shift 2 ;;
        -c)           COPIES="$2"; shift 2 ;;
        -m)           PAPER="$2"; shift 2 ;;
        -d)           DUPLEX=true; shift ;;
        -q)           QUALITY="$2"; shift 2 ;;
        --bg)         BACKGROUND=true; shift ;;
        -*)           echo -e "${RED}Unknown option:${RESET} $1"; exit 1 ;;
        *)            FILE="$1"; shift ;;
    esac
done

[[ -z "$FILE" ]]           && { echo -e "${RED}Error:${RESET} Tidak ada file."; exit 1; }
[[ ! -f "$FILE" ]]         && { echo -e "${RED}Error:${RESET} File tidak ditemukan: $FILE"; exit 1; }
[[ -z "$SCHEDULE_AT" && -z "$SCHEDULE_IN" ]] \
                           && { echo -e "${RED}Error:${RESET} Tentukan --at atau --in."; exit 1; }

# Hitung delay dalam detik
now_epoch=$(date +%s)
if [[ -n "$SCHEDULE_AT" ]]; then
    target_epoch=$(date -j -f "%H:%M" "$SCHEDULE_AT" +%s 2>/dev/null)
    [[ -z "$target_epoch" ]] && { echo -e "${RED}Format waktu salah. Gunakan HH:MM${RESET}"; exit 1; }
    delay=$(( target_epoch - now_epoch ))
    [[ $delay -lt 0 ]] && delay=$(( delay + 86400 ))  # besok kalau sudah lewat
    label="pukul $SCHEDULE_AT"
elif [[ -n "$SCHEDULE_IN" ]]; then
    delay=$(( SCHEDULE_IN * 60 ))
    label="dalam ${SCHEDULE_IN} menit ($(date -v +${SCHEDULE_IN}M '+%H:%M'))"
fi

# Build LP command
LP_OPTS=("-d" "$PRINTER" "-n" "$COPIES" "-o" "media=$PAPER")
$DUPLEX && LP_OPTS+=("-o" "sides=two-sided-long-edge") || LP_OPTS+=("-o" "sides=one-sided")
case "$QUALITY" in
    draft)  LP_OPTS+=("-o" "print-quality=3") ;;
    normal) LP_OPTS+=("-o" "print-quality=4") ;;
    high)   LP_OPTS+=("-o" "print-quality=5") ;;
esac

# The actual print function (runs after delay)
do_print() {
    sleep "$delay"
    result=$(lp "${LP_OPTS[@]}" "$FILE" 2>&1)
    if [[ $? -eq 0 ]]; then
        osascript -e "display notification \"$(basename "$FILE") berhasil dicetak.\" with title \"Print Scheduler\" sound name \"Glass\"" 2>/dev/null
        echo "[$(date '+%H:%M:%S')] ✓ Printed: $FILE — $result" >> "$HOME/.print_scheduler.log"
    else
        osascript -e "display notification \"Gagal mencetak $(basename "$FILE")\" with title \"Print Scheduler\" sound name \"Basso\"" 2>/dev/null
        echo "[$(date '+%H:%M:%S')] ✗ Failed: $FILE — $result" >> "$HOME/.print_scheduler.log"
    fi
}

echo -e "\n${BOLD}🕐 Print Terjadwal${RESET}"
echo -e "  File    : ${CYAN}$(basename "$FILE")${RESET}"
echo -e "  Waktu   : $label"
echo -e "  Printer : $PRINTER"
echo -e "  Delay   : ${delay}s"
echo ""

if $BACKGROUND; then
    export -f do_print
    export FILE PRINTER COPIES PAPER QUALITY DUPLEX delay LP_OPTS
    bash -c 'do_print' &
    BG_PID=$!
    echo "$BG_PID|$FILE|$label" >> "$HOME/.print_scheduler.log"
    echo -e "${GREEN}✓ Job dijadwalkan di background.${RESET}"
    echo -e "  PID: ${CYAN}$BG_PID${RESET} — cancel dengan: ${BOLD}./print_scheduler.sh --cancel $BG_PID${RESET}"
else
    echo -e "${YELLOW}Menunggu... (Ctrl+C untuk batal)${RESET}"
    do_print
    echo -e "${GREEN}✓ Selesai.${RESET}"
fi
