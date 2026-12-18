#!/usr/bin/env python3
"""Python runner and input validator for aut-pdf-merge-split-watermark-batch."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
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
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
