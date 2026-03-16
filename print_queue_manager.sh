#!/bin/bash
# =============================================================================
#  print_queue_manager.sh
#  Part of : epson-l6270-toolkit — github.com/yingtze/epson-l6270-toolkit
#  Version : 1.0.0
#  Released: 2026-03-16
#  License : MIT
#
#  Kelola print queue: lihat, cancel, pause, resume, hold, prioritas job.
#  Usage: ./print_queue_manager.sh [command] [options]
#
#  Changelog: lihat CHANGELOG.md
# =============================================================================

PRINTER="EPSON_L6270_Series"
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

header() { echo -e "\n${BOLD}${CYAN}$1${RESET}"; echo "$(printf '─%.0s' {1..50})"; }

usage() {
    echo -e "Usage: ${BOLD}./print_queue_manager.sh${RESET} ${CYAN}<command>${RESET}"
    echo ""
    echo "Commands:"
    echo "  list                  Lihat semua job di queue"
    echo "  cancel <job-id>       Cancel job tertentu"
    echo "  cancel-all            Cancel semua job"
    echo "  pause                 Pause printer"
    echo "  resume                Resume printer"
    echo "  hold <job-id>         Tahan job (tidak dicetak sampai di-release)"
    echo "  release <job-id>      Release job yang ditahan"
    echo "  priority <job-id> <n> Set prioritas job (1-100, default 50)"
    echo "  move <job-id>         Pindah job ke printer lain"
    echo "  watch                 Monitor queue secara real-time"
    exit 0
}

list_queue() {
    header "🖨  Print Queue — $PRINTER"
    local jobs
    jobs=$(lpstat -o "$PRINTER" 2>/dev/null)
    if [[ -z "$jobs" ]]; then
        echo -e "  ${GREEN}Antrian kosong.${RESET}"
    else
        printf "  %-20s %-15s %-10s %s\n" "Job ID" "User" "Size" "File"
        echo "  $(printf '─%.0s' {1..55})"
        echo "$jobs" | while read -r line; do
            job_id=$(echo "$line" | awk '{print $1}')
            user=$(echo "$line"   | awk '{print $2}')
            size=$(echo "$line"   | awk '{print $3, $4}')
            printf "  %-20s %-15s %-10s\n" "$job_id" "$user" "$size"
        done
    fi

    # Printer state
    echo ""
    local state
    state=$(lpstat -p "$PRINTER" 2>/dev/null | head -1)
    if echo "$state" | grep -q "idle"; then
        echo -e "  Printer: ${GREEN}● Idle${RESET}"
    elif echo "$state" | grep -q "processing"; then
        echo -e "  Printer: ${YELLOW}● Mencetak...${RESET}"
    elif echo "$state" | grep -q "stopped"; then
        echo -e "  Printer: ${RED}● Paused / Stopped${RESET}"
    fi
    echo ""
}

case "${1:-list}" in
    list)
        list_queue ;;

    cancel)
        [[ -z "$2" ]] && { echo -e "${RED}Tentukan job ID.${RESET}"; exit 1; }
        cancel "$2" && echo -e "${GREEN}✓ Job $2 dibatalkan.${RESET}" \
                    || echo -e "${RED}✗ Gagal cancel job $2.${RESET}" ;;

    cancel-all)
        echo -e "${YELLOW}Cancel semua job di $PRINTER...${RESET}"
        cancel -a "$PRINTER" && echo -e "${GREEN}✓ Semua job dibatalkan.${RESET}" \
                             || echo -e "${RED}✗ Gagal.${RESET}" ;;

    pause)
        cupsdisable "$PRINTER" && echo -e "${GREEN}✓ Printer dijeda.${RESET}" \
                               || echo -e "${RED}✗ Gagal pause (mungkin perlu sudo).${RESET}" ;;

    resume)
        cupsenable "$PRINTER" && echo -e "${GREEN}✓ Printer dilanjutkan.${RESET}" \
                              || echo -e "${RED}✗ Gagal resume (mungkin perlu sudo).${RESET}" ;;

    hold)
        [[ -z "$2" ]] && { echo -e "${RED}Tentukan job ID.${RESET}"; exit 1; }
        lp -i "$2" -H hold && echo -e "${GREEN}✓ Job $2 ditahan.${RESET}" \
                           || echo -e "${RED}✗ Gagal hold job $2.${RESET}" ;;

    release)
        [[ -z "$2" ]] && { echo -e "${RED}Tentukan job ID.${RESET}"; exit 1; }
        lp -i "$2" -H resume && echo -e "${GREEN}✓ Job $2 dirilis.${RESET}" \
                             || echo -e "${RED}✗ Gagal release job $2.${RESET}" ;;

    priority)
        [[ -z "$2" || -z "$3" ]] && { echo -e "${RED}Tentukan job ID dan nilai prioritas (1-100).${RESET}"; exit 1; }
        lp -i "$2" -p "$3" && echo -e "${GREEN}✓ Prioritas job $2 diset ke $3.${RESET}" \
                           || echo -e "${RED}✗ Gagal set prioritas.${RESET}" ;;

    move)
        [[ -z "$2" ]] && { echo -e "${RED}Tentukan job ID.${RESET}"; exit 1; }
        echo -e "Printer tersedia:"
        lpstat -p 2>/dev/null | awk '{print "  " $2}'
        echo -e "\nPindah job $2 ke printer: \c"
        read -r target_printer
        lpmove "$2" "$target_printer" && echo -e "${GREEN}✓ Job dipindah ke $target_printer.${RESET}" \
                                      || echo -e "${RED}✗ Gagal memindah job.${RESET}" ;;

    watch)
        echo "Monitoring queue (Ctrl+C untuk keluar)..."
        while true; do
            clear
            list_queue
            sleep 3
        done ;;

    *)
        usage ;;
esac
