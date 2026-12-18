#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="234"
SKILL_SLUG="aut-pdf-merge-split-watermark-batch"
REPO_URL="https://github.com/vbc-official/aut-pdf-merge-split-watermark-batch.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Source PDFs & Ordering Rule" "Input directory or manifest CSV, sort order (natural filename, date, or explicit list), and password handling if encrypted."
  printf '  - %s: %s\n' "Operation Type" "Merge, split (ranges/chunks), compress (target DPI/size), watermark (text/opacity/angle), or metadata scrub."
  printf '  - %s: %s\n' "Preferred Toolchain" "CLI tools (`qpdf`, `pdftk`, `gs`/Ghostscript) or Python (`pypdf`, `pymupdf`/`fitz`, `reportlab`)."
  printf '  - %s: %s\n' "Quality & Compliance Constraints" "Target max file size, minimum image DPI (e.g., 150 DPI for screen, 300 DPI for print), and PDF/A or encryption needs."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Batch script supporting `--dry-run`, natural sorting, and separate output directory."
  printf '%s\n' "2. [ ] Integrity check (`qpdf --check`) and page-count invariant assertion per output PDF."
  printf '%s\n' "3. [ ] Non-destructive watermark/compression settings preserving selectable vector text."
  printf '%s\n' "4. [ ] Summary report logging input/output sizes, page counts, and any skipped/encrypted files."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --playbook)
    printf 'Workflow Playbook for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. Preflight Inputs and Check Integrity"
  printf '   - %s\n' "Scan input PDFs with `qpdf --check` or `pypdf` to detect corrupt streams, encrypted files, or zero-page documents."
  printf '   - %s\n' "Sort input paths using natural sorting or an explicit manifest before any merge operation."
  printf '%s\n' "2. Execute Merge or Split Pipeline"
  printf '   - %s\n' "For merging, combine pages with `qpdf --empty --pages ... -- out.pdf` or `pypdf.PdfWriter`, preserving or generating bookmarks."
  printf '   - %s\n' "For splitting, extract explicit page ranges (`qpdf in.pdf --pages . 1-5 -- part1.pdf`) into a dedicated output folder."
  printf '%s\n' "3. Apply Watermarks or Metadata Scrubbing"
  printf '   - %s\n' "Generate a transparent vector watermark PDF (e.g. via `reportlab`) and overlay/underlay it using `qpdf --overlay` or `pypdf` `merge_page`."
  printf '   - %s\n' "Strip sensitive XMP/Info metadata (`exiftool -all:all=` + `qpdf --linearize`) when preparing external deliverables."
  printf '%s\n' "4. Compress with Controlled Downsampling"
  printf '   - %s\n' "Run Ghostscript (`-dPDFSETTINGS=/ebook` for 150 DPI or `/printer` for 300 DPI) with `-dEmbedAllFonts=true` to shrink embedded rasters without rasterizing text."
  printf '   - %s\n' "Compare original vs. compressed size and skip saving the compressed copy if size did not decrease."
  printf '%s\n' "5. Verify Page Counts and Visual Output"
  printf '   - %s\n' "Assert `sum(input_pages) == merged_pages` for merges and `sum(split_pages) == original_pages` for splits."
  printf '   - %s\n' "Spot-check rendered pages (page 1, middle, last) to confirm watermark opacity, orientation, and font rendering."
    printf '\nRules & Guardrails:\n'
  printf '  * %s\n' "Ghostscript presets: `/screen` (72 DPI), `/ebook` (150 DPI), `/printer` (300 DPI), `/prepress` (300 DPI color-preserving)."
  printf '  * %s\n' "Page count invariant: every merge/split batch must log `expected_pages` vs `actual_pages` and fail if they diverge."
  printf '  * %s\n' "Rotation handling: normalize or respect `/Rotate` page attributes before overlaying watermarks so text does not appear sideways."
  printf '  * %s\n' "Compression guard: if `compressed_bytes >= original_bytes * 0.95`, retain the original crisp file."
    ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
