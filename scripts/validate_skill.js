#!/usr/bin/env node
"use strict";

const fs = require("fs");
const path = require("path");

const SKILL_SPEC = {
  "id": "234",
  "slug": "aut-pdf-merge-split-watermark-batch",
  "title": "Batch Merging, Splitting, Compressing, and Watermarking PDFs",
  "description": "Automates bulk PDF operations including deterministic merging, page-range splitting, lossless/lossy compression, metadata scrubbing, and diagonal watermarking using qpdf, pypdf, and Ghostscript.",
  "category": "Workflow Automation & Scripting",
  "language": "en",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Source PDFs & Ordering Rule",
      "detail": "Input directory or manifest CSV, sort order (natural filename, date, or explicit list), and password handling if encrypted."
    },
    {
      "field": "Operation Type",
      "detail": "Merge, split (ranges/chunks), compress (target DPI/size), watermark (text/opacity/angle), or metadata scrub."
    },
    {
      "field": "Preferred Toolchain",
      "detail": "CLI tools (`qpdf`, `pdftk`, `gs`/Ghostscript) or Python (`pypdf`, `pymupdf`/`fitz`, `reportlab`)."
    },
    {
      "field": "Quality & Compliance Constraints",
      "detail": "Target max file size, minimum image DPI (e.g., 150 DPI for screen, 300 DPI for print), and PDF/A or encryption needs."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Preflight Inputs and Check Integrity",
      "actions": [
        "Scan input PDFs with `qpdf --check` or `pypdf` to detect corrupt streams, encrypted files, or zero-page documents.",
        "Sort input paths using natural sorting or an explicit manifest before any merge operation."
      ]
    },
    {
      "stepTitle": "Execute Merge or Split Pipeline",
      "actions": [
        "For merging, combine pages with `qpdf --empty --pages ... -- out.pdf` or `pypdf.PdfWriter`, preserving or generating bookmarks.",
        "For splitting, extract explicit page ranges (`qpdf in.pdf --pages . 1-5 -- part1.pdf`) into a dedicated output folder."
      ]
    },
    {
      "stepTitle": "Apply Watermarks or Metadata Scrubbing",
      "actions": [
        "Generate a transparent vector watermark PDF (e.g. via `reportlab`) and overlay/underlay it using `qpdf --overlay` or `pypdf` `merge_page`.",
        "Strip sensitive XMP/Info metadata (`exiftool -all:all=` + `qpdf --linearize`) when preparing external deliverables."
      ]
    },
    {
      "stepTitle": "Compress with Controlled Downsampling",
      "actions": [
        "Run Ghostscript (`-dPDFSETTINGS=/ebook` for 150 DPI or `/printer` for 300 DPI) with `-dEmbedAllFonts=true` to shrink embedded rasters without rasterizing text.",
        "Compare original vs. compressed size and skip saving the compressed copy if size did not decrease."
      ]
    },
    {
      "stepTitle": "Verify Page Counts and Visual Output",
      "actions": [
        "Assert `sum(input_pages) == merged_pages` for merges and `sum(split_pages) == original_pages` for splits.",
        "Spot-check rendered pages (page 1, middle, last) to confirm watermark opacity, orientation, and font rendering."
      ]
    }
  ],
  "rules": [
    "Ghostscript presets: `/screen` (72 DPI), `/ebook` (150 DPI), `/printer` (300 DPI), `/prepress` (300 DPI color-preserving).",
    "Page count invariant: every merge/split batch must log `expected_pages` vs `actual_pages` and fail if they diverge.",
    "Rotation handling: normalize or respect `/Rotate` page attributes before overlaying watermarks so text does not appear sideways.",
    "Compression guard: if `compressed_bytes >= original_bytes * 0.95`, retain the original crisp file."
  ],
  "pitfalls": [
    "Lexicographical sorting (`1.pdf`, `10.pdf`, `2.pdf`) scrambling merged document page order.",
    "Overlaying watermarks without checking page `/MediaBox` vs `/CropBox` or `/Rotate`, clipping or misaligning the stamp.",
    "Running `gs` `/screen` preset on technical CAD or legal scans, making fine text illegible."
  ],
  "checklist": [
    "Batch script supporting `--dry-run`, natural sorting, and separate output directory.",
    "Integrity check (`qpdf --check`) and page-count invariant assertion per output PDF.",
    "Non-destructive watermark/compression settings preserving selectable vector text.",
    "Summary report logging input/output sizes, page counts, and any skipped/encrypted files."
  ]
};

function buildTemplate() {
  const tpl = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    tpl[item.field] = "";
  }
  return tpl;
}

function validateInput(payload) {
  const present = [];
  const missing = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const val = payload[item.field];
    if (val === undefined || val === null || String(val).trim() === "") missing.push(item.field);
    else present.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const score = total > 0 ? Math.round((present.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missing.length === 0, readinessPercent: score, presentFields: present, missingFields: missing };
}

function main() {
  const args = process.argv.slice(2);
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const target = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(target, JSON.stringify(buildTemplate(), null, 2) + "\n", "utf8");
    console.log("Created template:", target);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const result = validateInput(JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")));
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  if (args.includes("--checklist")) {
    SKILL_SPEC.checklist.forEach((item, i) => console.log(`${i + 1}. [ ] ${item}`));
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    requiredFields: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (require.main === module) {
  main();
}

module.exports = { SKILL_SPEC, buildTemplate, validateInput };
