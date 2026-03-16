#!/bin/bash
# =============================================================================
#  batch_print.sh
#  Part of : epson-l6270-toolkit — github.com/yingtze/epson-l6270-toolkit
#  Version : 1.0.0
#  Released: 2026-03-16
#  License : MIT
#
#  Batch print banyak file sekaligus dengan opsi global atau per-file.
#  Usage: ./batch_print.sh <file1> <file2> ... [options]
#         ./batch_print.sh --from-list filelist.txt
#
#  Changelog: lihat CHANGELOG.md
# =============================================================================

PRINTER="EPSON_L6270_Series"
RED='\033[0;31m'; YELLOW='\033[1;33m'; GREEN='\033[0;32m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

COPIES=1; PAPER="A4"; DUPLEX=false; QUALITY="normal"
DELAY=2   # detik jeda antar job
DRY_RUN=false
FROM_LIST=""
FILES=()

usage() {
    echo -e "Usage: ${BOLD}./batch_print.sh${RESET} ${CYAN}<file1> <file2> ...${RESET} [options]"
    echo ""
    echo "Options:"
    echo "  --from-list <file>   Print semua file yang terdaftar di txt (1 path per baris)"
    echo "  -c <n>               Copies (default: 1)"
    echo "  -m <size>            Ukuran kertas: A4, Letter, Legal (default: A4)"
    echo "  -d                   Duplex"
    echo "  -q <level>           Kualitas: draft, normal, high"
    echo "  --delay <n>          Jeda antar job dalam detik (default: 2)"
    echo "  --dry-run            Simulasi tanpa benar-benar print"
    echo "  -h                   Help"
    echo ""
    echo "Contoh:"
    echo "  ./batch_print.sh *.pdf -c 2 -d"
    echo "  ./batch_print.sh --from-list daftar.txt -q high"
    exit 0
}

[[ $# -eq 0 ]] && usage

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help)        usage ;;
        --from-list)      FROM_LIST="$2"; shift 2 ;;
        -c)               COPIES="$2"; shift 2 ;;
        -m)               PAPER="$2"; shift 2 ;;
        -d)               DUPLEX=true; shift ;;
        -q)               QUALITY="$2"; shift 2 ;;
        --delay)          DELAY="$2"; shift 2 ;;
        --dry-run)        DRY_RUN=true; shift ;;
        -*)               echo -e "${RED}Unknown option:${RESET} $1"; exit 1 ;;
        *)                FILES+=("$1"); shift ;;
    esac
done

# Load dari file list
if [[ -n "$FROM_LIST" ]]; then
    [[ ! -f "$FROM_LIST" ]] && { echo -e "${RED}File list tidak ditemukan:${RESET} $FROM_LIST"; exit 1; }
    while IFS= read -r line; do
        [[ -n "$line" && ! "$line" =~ ^# ]] && FILES+=("$line")
    done < "$FROM_LIST"
fi

[[ ${#FILES[@]} -eq 0 ]] && { echo -e "${RED}Tidak ada file untuk dicetak.${RESET}"; exit 1; }

# Build CUPS options
LP_OPTS=("-d" "$PRINTER" "-n" "$COPIES" "-o" "media=$PAPER")
$DUPLEX && LP_OPTS+=("-o" "sides=two-sided-long-edge") || LP_OPTS+=("-o" "sides=one-sided")
case "$QUALITY" in
    draft)  LP_OPTS+=("-o" "print-quality=3") ;;
    normal) LP_OPTS+=("-o" "print-quality=4") ;;
    high)   LP_OPTS+=("-o" "print-quality=5") ;;
esac

# Summary
echo -e "\n${BOLD}📄 Batch Print — ${#FILES[@]} file${RESET}"
echo -e "  Printer : $PRINTER"
echo -e "  Copies  : $COPIES | Paper: $PAPER | Duplex: $($DUPLEX && echo Ya || echo Tidak) | Quality: $QUALITY"
$DRY_RUN && echo -e "  ${YELLOW}[DRY RUN — tidak ada yang dikirim ke printer]${RESET}"
echo ""

success=0; failed=0; skipped=0

for file in "${FILES[@]}"; do
    if [[ ! -f "$file" ]]; then
        echo -e "  ${YELLOW}–${RESET} Skipped (tidak ditemukan): $file"
        ((skipped++))
        continue
    fi

    filetype=$(file -b "$file" | cut -d, -f1)
    echo -e "  ${CYAN}▶${RESET} $(basename "$file") ${YELLOW}($filetype)${RESET}"

    if $DRY_RUN; then
        echo -e "     ${YELLOW}[dry-run] lp ${LP_OPTS[*]} \"$file\"${RESET}"
        ((success++))
    else
        result=$(lp "${LP_OPTS[@]}" "$file" 2>&1)
        if [[ $? -eq 0 ]]; then
            echo -e "     ${GREEN}✓ Job terkirim — $result${RESET}"
            ((success++))
        else
            echo -e "     ${RED}✗ Gagal — $result${RESET}"
            ((failed++))
        fi
        sleep "$DELAY"
    fi
done

echo ""
echo -e "${BOLD}Selesai:${RESET} ${GREEN}${success} berhasil${RESET} | ${RED}${failed} gagal${RESET} | ${YELLOW}${skipped} dilewati${RESET}"
