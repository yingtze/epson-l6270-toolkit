#!/bin/bash
# =============================================================================
#  printer_status.sh
#  Part of : epson-l6270-toolkit — github.com/yingtze/epson-l6270-toolkit
#  Version : 1.0.0
#  Released: 2026-03-16
#  License : MIT
#
#  Monitor status printer, queue, dan info CUPS secara real-time.
#  Usage: ./printer_status.sh [--watch]
#
#  Changelog: lihat CHANGELOG.md
# =============================================================================

PRINTER="EPSON_L6270_Series"
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

header() { echo -e "\n${BOLD}${CYAN}$1${RESET}"; echo "$(printf '─%.0s' {1..50})"; }

show_status() {
    clear
    echo -e "${BOLD}🖨  Printer Monitor — $(date '+%H:%M:%S')${RESET}"

    # ── Printer state ─────────────────────────────────────────────────
    header "Status"
    local state
    state=$(lpstat -p "$PRINTER" 2>/dev/null)
    if [[ -z "$state" ]]; then
        echo -e "  ${RED}✗ Printer '$PRINTER' tidak ditemukan${RESET}"
        return
    fi

    if echo "$state" | grep -q "idle"; then
        echo -e "  ${GREEN}● Idle — siap cetak${RESET}"
    elif echo "$state" | grep -q "processing"; then
        echo -e "  ${YELLOW}● Sedang mencetak...${RESET}"
    elif echo "$state" | grep -q "stopped"; then
        echo -e "  ${RED}● Stopped / Error${RESET}"
    else
        echo -e "  ${YELLOW}● $state${RESET}"
    fi

    # ── Default printer ───────────────────────────────────────────────
    local default_printer
    default_printer=$(lpstat -d 2>/dev/null | awk '{print $NF}')
    echo -e "  Default printer: ${CYAN}${default_printer:-tidak diset}${RESET}"

    # ── Print queue ───────────────────────────────────────────────────
    header "Print Queue"
    local queue
    queue=$(lpq -P "$PRINTER" 2>/dev/null)
    if echo "$queue" | grep -q "no entries"; then
        echo -e "  ${GREEN}Antrian kosong${RESET}"
    else
        echo "$queue" | tail -n +2 | while read -r line; do
            echo "  $line"
        done
    fi

    # ── Active jobs ───────────────────────────────────────────────────
    header "Active Jobs"
    local jobs
    jobs=$(lpstat -o "$PRINTER" 2>/dev/null)
    if [[ -z "$jobs" ]]; then
        echo -e "  Tidak ada job aktif"
    else
        echo "$jobs" | while read -r line; do
            echo "  $line"
        done
    fi

    # ── CUPS info ─────────────────────────────────────────────────────
    header "Info"
    lpstat -l -p "$PRINTER" 2>/dev/null | grep -E "Description|Location|Interface" \
        | sed 's/^/  /'

    echo ""
}

# Watch mode
if [[ "$1" == "--watch" ]]; then
    echo "Watching printer status (Ctrl+C untuk keluar)..."
    while true; do
        show_status
        sleep 5
    done
else
    show_status
fi
