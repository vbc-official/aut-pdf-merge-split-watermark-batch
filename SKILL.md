---
name: aut-pdf-merge-split-watermark-batch
description: >-
  Use when: Merging hundreds of invoices, reports, or scanned chapters into ordered PDF packets with bookmarks. Automates bulk PDF operations including deterministic merging, page-range splitting, lossless/lossy compression, metadata scrubbing, and diagonal watermarking using qpdf, pypdf, and Ghostscript. Produces: Batch script supporting `--dry-run`, natural sorting, and separate output directory. | Kích hoạt khi cần: Gộp, tách, nén và đóng dấu Watermark PDF hàng loạt tự động - Tự động hóa xử lý PDF số lượng lớn gồm gộp file tất định, tách theo trang, nén giảm dung lượng, xóa metadata nhạy cảm và đóng watermark chéo bằng qpdf, pypdf và Ghostscript..
---

# Batch Merging, Splitting, Compressing, and Watermarking PDFs (Gộp, tách, nén và đóng dấu Watermark PDF hàng loạt tự động)

> **Language Rule / Quy tắc ngôn ngữ:** Respond in the user's language (English or Vietnamese) or bilingually when requested.
> **Category / Danh mục:** Workflow Automation & Scripting | **Repository:** `vbc-official/aut-pdf-merge-split-watermark-batch`
> **VI Summary:** Tự động hóa xử lý PDF số lượng lớn gồm gộp file tất định, tách theo trang, nén giảm dung lượng, xóa metadata nhạy cảm và đóng watermark chéo bằng qpdf, pypdf và Ghostscript.

## 1. When to Use / Khi nào kích hoạt
- Merging hundreds of invoices, reports, or scanned chapters into ordered PDF packets with bookmarks.
- Splitting multi-page PDFs by page range, fixed chunk size, or blank-page/barcode boundaries.
- Compressing oversized PDFs for email or web upload while preserving text selectability and vector graphics.
- Applying diagonal text or logo watermarks and stripping sensitive author/software metadata before external sharing.

## 2. Core Principles & Standards / Nguyên tắc & Tiêu chuẩn
- Keep text selectable and vector graphics intact: avoid rasterizing PDF pages to images unless explicitly required.
- Operate on copies and write outputs to a separate directory so original source PDFs are never overwritten.
- Sort input files naturally (zero-padded or natural numeric sort) before merging so `page_10.pdf` follows `page_9.pdf`, not `page_1.pdf`.
- Verify page counts, file sizes, and PDF integrity (`qpdf --check`) after every batch run.

## 3. Required Inputs / Dữ liệu đầu vào
| Input Field | Requirement & Format |
| :--- | :--- |
| **Source PDFs & Ordering Rule** | Input directory or manifest CSV, sort order (natural filename, date, or explicit list), and password handling if encrypted. |
| **Operation Type** | Merge, split (ranges/chunks), compress (target DPI/size), watermark (text/opacity/angle), or metadata scrub. |
| **Preferred Toolchain** | CLI tools (`qpdf`, `pdftk`, `gs`/Ghostscript) or Python (`pypdf`, `pymupdf`/`fitz`, `reportlab`). |
| **Quality & Compliance Constraints** | Target max file size, minimum image DPI (e.g., 150 DPI for screen, 300 DPI for print), and PDF/A or encryption needs. |

## 4. Step-by-Step Workflow / Quy trình thực hiện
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

## 5. Rules, Formulas & Guardrails / Quy tắc kiểm soát
- Ghostscript presets: `/screen` (72 DPI), `/ebook` (150 DPI), `/printer` (300 DPI), `/prepress` (300 DPI color-preserving).
- Page count invariant: every merge/split batch must log `expected_pages` vs `actual_pages` and fail if they diverge.
- Rotation handling: normalize or respect `/Rotate` page attributes before overlaying watermarks so text does not appear sideways.
- Compression guard: if `compressed_bytes >= original_bytes * 0.95`, retain the original crisp file.

## 6. Common Pitfalls & Verification Checklist / Lỗi thường gặp & Checklist nghiệm thu
### Common Pitfalls to Avoid
- [!] Lexicographical sorting (`1.pdf`, `10.pdf`, `2.pdf`) scrambling merged document page order.
- [!] Overlaying watermarks without checking page `/MediaBox` vs `/CropBox` or `/Rotate`, clipping or misaligning the stamp.
- [!] Running `gs` `/screen` preset on technical CAD or legal scans, making fine text illegible.

### Verification Checklist
- [ ] Batch script supporting `--dry-run`, natural sorting, and separate output directory.
- [ ] Integrity check (`qpdf --check`) and page-count invariant assertion per output PDF.
- [ ] Non-destructive watermark/compression settings preserving selectable vector text.
- [ ] Summary report logging input/output sizes, page counts, and any skipped/encrypted files.
