# Batch Merging, Splitting, Compressing, and Watermarking PDFs (Gộp, tách, nén và đóng dấu Watermark PDF hàng loạt tự động)

> **Category / Danh mục:** Workflow Automation & Scripting | **Repository:** `vbc-official/aut-pdf-merge-split-watermark-batch` | **License:** MIT

- **EN:** Automates bulk PDF operations including deterministic merging, page-range splitting, lossless/lossy compression, metadata scrubbing, and diagonal watermarking using qpdf, pypdf, and Ghostscript.
- **VI:** **Gộp, tách, nén và đóng dấu Watermark PDF hàng loạt tự động** - Tự động hóa xử lý PDF số lượng lớn gồm gộp file tất định, tách theo trang, nén giảm dung lượng, xóa metadata nhạy cảm và đóng watermark chéo bằng qpdf, pypdf và Ghostscript.

---

## 1. Overview & Core Capabilities / Tổng quan & Chức năng

This bilingual SEO skill equips AI agents and practitioners with a complete, repeatable execution workflow for **Batch Merging, Splitting, Compressing, and Watermarking PDFs** (**Gộp, tách, nén và đóng dấu Watermark PDF hàng loạt tự động**):
1. **Input Schema Enforcement / Kiểm tra đầu vào:** Validates 4 required input fields before execution begins.
2. **Structured 5-Step Workflow / Quy trình 5 bước chuẩn:** Guides execution from discovery and standards checks through final deliverable generation.
3. **Guardrails & Quality Gate / Kiểm soát chất lượng:** Enforces domain rules, highlights common failure modes, and provides a 4-item verification checklist.

## 2. When to Use & Sample Prompts / Khi nào sử dụng & Câu lệnh mẫu

- Merging hundreds of invoices, reports, or scanned chapters into ordered PDF packets with bookmarks.
- Splitting multi-page PDFs by page range, fixed chunk size, or blank-page/barcode boundaries.
- Compressing oversized PDFs for email or web upload while preserving text selectability and vector graphics.
- Applying diagonal text or logo watermarks and stripping sensitive author/software metadata before external sharing.

**Sample Prompts (EN / VI):**
- *"Use `aut-pdf-merge-split-watermark-batch` to execute Batch Merging, Splitting, Compressing, and Watermarking PDFs for my current project."*
- *"Áp dụng skill `aut-pdf-merge-split-watermark-batch` (Gộp, tách, nén và đóng dấu Watermark PDF hàng loạt tự động) cho dự án hiện tại và xuất checklist nghiệm thu."*
- *"Generate the required input template and verification checklist for Batch Merging, Splitting, Compressing, and Watermarking PDFs."*

## 3. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn

- Keep text selectable and vector graphics intact: avoid rasterizing PDF pages to images unless explicitly required.
- Operate on copies and write outputs to a separate directory so original source PDFs are never overwritten.
- Sort input files naturally (zero-padded or natural numeric sort) before merging so `page_10.pdf` follows `page_9.pdf`, not `page_1.pdf`.
- Verify page counts, file sizes, and PDF integrity (`qpdf --check`) after every batch run.

## 4. Required Inputs / Dữ liệu đầu vào

| Input Field | Requirement & Format |
| :--- | :--- |
| **Source PDFs & Ordering Rule** | Input directory or manifest CSV, sort order (natural filename, date, or explicit list), and password handling if encrypted. |
| **Operation Type** | Merge, split (ranges/chunks), compress (target DPI/size), watermark (text/opacity/angle), or metadata scrub. |
| **Preferred Toolchain** | CLI tools (`qpdf`, `pdftk`, `gs`/Ghostscript) or Python (`pypdf`, `pymupdf`/`fitz`, `reportlab`). |
| **Quality & Compliance Constraints** | Target max file size, minimum image DPI (e.g., 150 DPI for screen, 300 DPI for print), and PDF/A or encryption needs. |

**Sample JSON Payload (`input.json`):**
```json
{
  "Source PDFs & Ordering Rule": "<Input directory or manifest CSV, sort order (nat>",
  "Operation Type": "<Merge, split (ranges/chunks), compress (target D>",
  "Preferred Toolchain": "<CLI tools (`qpdf`, `pdftk`, `gs`/Ghostscript) or>",
  "Quality & Compliance Constraints": "<Target max file size, minimum image DPI (e.g., 1>"
}
```

## 5. Step-by-Step Workflow / Quy trình thực hiện từng bước

### Step 1: Preflight Inputs and Check Integrity
  - Scan input PDFs with `qpdf --check` or `pypdf` to detect corrupt streams, encrypted files, or zero-page documents.
  - Sort input paths using natural sorting or an explicit manifest before any merge operation.

### Step 2: Execute Merge or Split Pipeline
  - For merging, combine pages with `qpdf --empty --pages ... -- out.pdf` or `pypdf.PdfWriter`, preserving or generating bookmarks.
  - For splitting, extract explicit page ranges (`qpdf in.pdf --pages . 1-5 -- part1.pdf`) into a dedicated output folder.

### Step 3: Apply Watermarks or Metadata Scrubbing
  - Generate a transparent vector watermark PDF (e.g. via `reportlab`) and overlay/underlay it using `qpdf --overlay` or `pypdf` `merge_page`.
  - Strip sensitive XMP/Info metadata (`exiftool -all:all=` + `qpdf --linearize`) when preparing external deliverables.

### Step 4: Compress with Controlled Downsampling
  - Run Ghostscript (`-dPDFSETTINGS=/ebook` for 150 DPI or `/printer` for 300 DPI) with `-dEmbedAllFonts=true` to shrink embedded rasters without rasterizing text.
  - Compare original vs. compressed size and skip saving the compressed copy if size did not decrease.

### Step 5: Verify Page Counts and Visual Output
  - Assert `sum(input_pages) == merged_pages` for merges and `sum(split_pages) == original_pages` for splits.
  - Spot-check rendered pages (page 1, middle, last) to confirm watermark opacity, orientation, and font rendering.

## 6. Rules, Formulas & Guardrails / Quy tắc & Định mức kiểm soát

- Ghostscript presets: `/screen` (72 DPI), `/ebook` (150 DPI), `/printer` (300 DPI), `/prepress` (300 DPI color-preserving).
- Page count invariant: every merge/split batch must log `expected_pages` vs `actual_pages` and fail if they diverge.
- Rotation handling: normalize or respect `/Rotate` page attributes before overlaying watermarks so text does not appear sideways.
- Compression guard: if `compressed_bytes >= original_bytes * 0.95`, retain the original crisp file.

## 7. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu

### Common Pitfalls to Avoid
- [!] Lexicographical sorting (`1.pdf`, `10.pdf`, `2.pdf`) scrambling merged document page order.
- [!] Overlaying watermarks without checking page `/MediaBox` vs `/CropBox` or `/Rotate`, clipping or misaligning the stamp.
- [!] Running `gs` `/screen` preset on technical CAD or legal scans, making fine text illegible.

### Verification Checklist
- [ ] Batch script supporting `--dry-run`, natural sorting, and separate output directory.
- [ ] Integrity check (`qpdf --check`) and page-count invariant assertion per output PDF.
- [ ] Non-destructive watermark/compression settings preserving selectable vector text.
- [ ] Summary report logging input/output sizes, page counts, and any skipped/encrypted files.

## 8. Installation & Repository Layout / Hướng dẫn Cài đặt & Cấu trúc Kho

### Quick Install / Cài đặt nhanh
```bash
git clone https://github.com/vbc-official/aut-pdf-merge-split-watermark-batch.git
```

- **Antigravity Plugin:** Copy this repository into `%USERPROFILE%\.gemini\config\plugins\aut-pdf-merge-split-watermark-batch` (Windows) or `~/.gemini/config/plugins/aut-pdf-merge-split-watermark-batch` (macOS/Linux).
- **Standalone Skill (Antigravity / Claude Code / Codex / Cursor / Gemini CLI):** Copy `skills/aut-pdf-merge-split-watermark-batch/` into `.agents/skills/aut-pdf-merge-split-watermark-batch` or `.claude/skills/aut-pdf-merge-split-watermark-batch`.

### Repository Layout / Cấu trúc tệp
```text
aut-pdf-merge-split-watermark-batch/
├── SKILL.md                              # Bilingual EN/VI agent instruction specification
├── skills/aut-pdf-merge-split-watermark-batch/SKILL.md         # Plugin-compatible skill path
├── plugin.json                           # Antigravity plugin manifest
├── README.md                             # Bilingual EN/VI user & SEO guide
└── assets/icon.svg
```

## License / Giấy phép

MIT License - Copyright (c) 2026 Vietnam Enterprise Community Development Co., Ltd. (VBC).
