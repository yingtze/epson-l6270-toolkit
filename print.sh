#!/bin/bash
# =============================================================================
#  print.sh
#  Part of : epson-l6270-toolkit — github.com/yingtze/epson-l6270-toolkit
#  Version : 1.0.0
#  Released: 2026-03-16
#  License : MIT
#
#  Print file ke printer Epson L6270 via CUPS dengan berbagai opsi.
#  Usage: ./print.sh <file> [options]
#
#  Changelog: lihat CHANGELOG.md
# =============================================================================

PRINTER="EPSON_L6270_-_SD_Parang"   # nama printer dari `lpstat -p`

# Colors
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

usage() {
    echo -e "Usage: ${BOLD}./print.sh${RESET} ${CYAN}<file>${RESET} [options]"
    echo ""
    echo "Options:"
    echo "  -c  <n>      Jumlah copies (default: 1)"
    echo "  -p  <range>  Halaman, e.g. 1-3 atau 1,3,5"
    echo "  -s           Simplex / single-sided (default)"
    echo "  -d           Duplex / double-sided"
    echo "  -o           Orientasi landscape"
    echo "  -m  <size>   Ukuran kertas: A4, Letter, Legal (default: A4)"
    echo "  -q           Kualitas: draft, normal, high (default: normal)"
    echo "  -t  <title>  Judul job di print queue"
    echo "  -l           List semua printer yang tersedia"
    echo "  -x  <name>   Pakai printer lain (override default)"
    echo "  -h           Tampilkan help ini"
    echo ""
    echo "Contoh:"
    echo "  ./print.sh dokumen.pdf"
    echo "  ./print.sh dokumen.pdf -c 2 -d -m A4"
    echo "  ./print.sh foto.jpg -q high -o"
    echo "  ./print.sh laporan.pdf -p 1-5 -c 3 -t 'Laporan Q1'"
    exit 0
}

list_printers() {
    echo -e "\n${BOLD}Printer tersedia:${RESET}"
    lpstat -p 2>/dev/null | while read -r line; do
        if echo "$line" | grep -q "enabled"; then
            echo -e "  ${GREEN}✓${RESET} $(echo "$line" | awk '{print $2}')"
        else
            echo -e "  ${RED}✗${RESET} $(echo "$line" | awk '{print $2}') (offline)"
        fi
    done
    echo ""
    exit 0
}

check_printer() {
    if ! lpstat -p "$PRINTER" 2>/dev/null | grep -q "enabled"; then
        echo -e "${RED}Error:${RESET} Printer '$PRINTER' offline atau tidak ditemukan."
        echo -e "Jalankan ${CYAN}./print.sh -l${RESET} untuk melihat printer yang tersedia."
        exit 1
    fi
}

# ── Parse args ────────────────────────────────────────────────────────────────
[[ $# -eq 0 ]] && usage

FILE=""
COPIES=1
PAGES=""
DUPLEX=false
LANDSCAPE=false
PAPER="A4"
QUALITY="normal"
TITLE=""
PRINTER_OVERRIDE=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h) usage ;;
        -l) list_printers ;;
        -c) COPIES="$2"; shift 2 ;;
        -p) PAGES="$2"; shift 2 ;;
        -d) DUPLEX=true; shift ;;
        -s) DUPLEX=false; shift ;;
        -o) LANDSCAPE=true; shift ;;
        -m) PAPER="$2"; shift 2 ;;
        -q) QUALITY="$2"; shift 2 ;;
        -t) TITLE="$2"; shift 2 ;;
        -x) PRINTER_OVERRIDE="$2"; shift 2 ;;
        -*) echo -e "${RED}Unknown option:${RESET} $1"; usage ;;
        *)  FILE="$1"; shift ;;
    esac
done

# ── Validasi ──────────────────────────────────────────────────────────────────
[[ -z "$FILE" ]] && { echo -e "${RED}Error:${RESET} Tidak ada file yang ditentukan."; exit 1; }
[[ ! -f "$FILE" ]] && { echo -e "${RED}Error:${RESET} File tidak ditemukan: $FILE"; exit 1; }

[[ -n "$PRINTER_OVERRIDE" ]] && PRINTER="$PRINTER_OVERRIDE"

check_printer

# ── Build lp options ──────────────────────────────────────────────────────────
LP_OPTS=()
LP_OPTS+=("-d" "$PRINTER")
LP_OPTS+=("-n" "$COPIES")
[[ -n "$TITLE" ]] && LP_OPTS+=("-t" "$TITLE")
[[ -n "$PAGES" ]] && LP_OPTS+=("-P" "$PAGES")

# CUPS -o options
LP_OPTS+=("-o" "media=$PAPER")
$DUPLEX   && LP_OPTS+=("-o" "sides=two-sided-long-edge") \
          || LP_OPTS+=("-o" "sides=one-sided")
$LANDSCAPE && LP_OPTS+=("-o" "landscape")

case "$QUALITY" in
    draft)  LP_OPTS+=("-o" "print-quality=3") ;;
    normal) LP_OPTS+=("-o" "print-quality=4") ;;
    high)   LP_OPTS+=("-o" "print-quality=5") ;;
esac

# ── Print ─────────────────────────────────────────────────────────────────────
echo -e "\n${BOLD}Mengirim ke printer...${RESET}"
echo -e "  File    : ${CYAN}$FILE${RESET}"
echo -e "  Printer : $PRINTER"
echo -e "  Copies  : $COPIES"
echo -e "  Paper   : $PAPER"
echo -e "  Duplex  : $($DUPLEX && echo 'Ya' || echo 'Tidak')"
echo -e "  Quality : $QUALITY"
[[ -n "$PAGES" ]]  && echo -e "  Pages   : $PAGES"
[[ -n "$TITLE" ]]  && echo -e "  Title   : $TITLE"
echo ""

JOB_ID=$(lp "${LP_OPTS[@]}" "$FILE" 2>&1)

if [[ $? -eq 0 ]]; then
    echo -e "${GREEN}✓ Print job terkirim!${RESET}"
    echo -e "  $JOB_ID"
    echo -e "\n  Cek queue: ${CYAN}lpq -P $PRINTER${RESET}"
else
    echo -e "${RED}✗ Gagal mengirim print job:${RESET}"
    echo -e "  $JOB_ID"
    exit 1
fi
