#!/bin/bash
# =============================================================================
#  print_log.sh
#  Part of : epson-l6270-toolkit — github.com/yingtze/epson-l6270-toolkit
#  Version : 1.0.0
#  Released: 2026-03-16
#  License : MIT
#
#  Lihat riwayat print job dari CUPS log, filter, statistik, export CSV.
#  Usage: ./print_log.sh [options]
#
#  Changelog: lihat CHANGELOG.md
# =============================================================================

PRINTER="EPSON_L6270_Series"
CUPS_LOG="/var/log/cups/page_log"
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

LINES=20; FILTER_DATE=""; FILTER_USER=""; EXPORT_FILE=""

usage() {
    echo -e "Usage: ${BOLD}./print_log.sh${RESET} [options]"
    echo ""
    echo "  -n  <n>        Tampilkan N job terakhir (default: 20)"
    echo "  --date <date>  Filter by tanggal, e.g. 'Mar 15'"
    echo "  --user <name>  Filter by username"
    echo "  --export <f>   Export log ke file CSV"
    echo "  --clear        Hapus log CUPS (butuh sudo)"
    echo "  --stats        Tampilkan statistik print"
    exit 0
}

show_stats() {
    echo -e "\n${BOLD}📊 Statistik Print — $PRINTER${RESET}"
    echo "$(printf '─%.0s' {1..50})"

    if [[ ! -f "$CUPS_LOG" ]]; then
        echo -e "  ${YELLOW}Log tidak ditemukan: $CUPS_LOG${RESET}"
        echo -e "  Coba: ${CYAN}sudo ./print_log.sh --stats${RESET}"
        exit 1
    fi

    local total pages_total
    total=$(grep "$PRINTER" "$CUPS_LOG" 2>/dev/null | wc -l | tr -d ' ')
    pages_total=$(grep "$PRINTER" "$CUPS_LOG" 2>/dev/null | awk '{sum += $7} END {print sum+0}')

    echo -e "  Total jobs   : ${BOLD}$total${RESET}"
    echo -e "  Total halaman: ${BOLD}$pages_total${RESET}"
    echo ""
    echo -e "  ${BOLD}Top files:${RESET}"
    grep "$PRINTER" "$CUPS_LOG" 2>/dev/null \
        | awk '{print $4}' | sort | uniq -c | sort -rn | head -5 \
        | while read -r count name; do
            echo -e "    ${CYAN}$count×${RESET} $name"
        done
    echo ""
    exit 0
}

[[ $# -eq 0 ]] || while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)    usage ;;
        --stats)      show_stats ;;
        -n)           LINES="$2"; shift 2 ;;
        --date)       FILTER_DATE="$2"; shift 2 ;;
        --user)       FILTER_USER="$2"; shift 2 ;;
        --export)     EXPORT_FILE="$2"; shift 2 ;;
        --clear)      sudo sh -c '> /var/log/cups/page_log' && echo -e "${GREEN}✓ Log dihapus.${RESET}"; exit 0 ;;
        *)            shift ;;
    esac
done

if [[ ! -f "$CUPS_LOG" ]]; then
    echo -e "${YELLOW}Log tidak dapat dibaca. Coba jalankan dengan sudo.${RESET}"
    exit 1
fi

# Filter dan tampilkan
echo -e "\n${BOLD}📋 Print History — $PRINTER${RESET}"
echo -e "  $(printf '%-20s %-15s %-6s %-6s %s' 'Waktu' 'User' 'Copies' 'Pages' 'File')"
echo "$(printf '─%.0s' {1..70})"

grep "$PRINTER" "$CUPS_LOG" 2>/dev/null \
    | [[ -n "$FILTER_DATE" ]] && grep "$FILTER_DATE" || cat \
    | [[ -n "$FILTER_USER" ]] && grep "$FILTER_USER" || cat \
    | tail -n "$LINES" \
    | while read -r line; do
        user=$(echo "$line" | awk '{print $2}')
        job=$(echo "$line"  | awk '{print $4}')
        date=$(echo "$line" | awk '{print $5, $6}')
        copies=$(echo "$line" | awk '{print $8}')
        pages=$(echo "$line"  | awk '{print $7}')
        echo -e "  $(printf '%-20s %-15s %-6s %-6s %s' "$date" "$user" "$copies" "$pages" "$job")"

        # Export to CSV
        if [[ -n "$EXPORT_FILE" ]]; then
            echo "$date,$user,$copies,$pages,$job" >> "$EXPORT_FILE"
        fi
    done

echo ""
[[ -n "$EXPORT_FILE" ]] && echo -e "${GREEN}✓ Exported ke: $EXPORT_FILE${RESET}"
