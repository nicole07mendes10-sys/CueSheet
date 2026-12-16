#!/usr/bin/env python3
"""Extract a CueSheet hymnbook PDF into assets/data/hymnbook_seed.json.

Supports both text-layer PDFs and scanned image PDFs (using macOS Apple Vision OCR
completely offline via Xcode's built-in Swift compiler).

Rules enforced:
1. Unlabeled stanza paragraphs are detected via vertical spacing and separated by a blank line.
2. Each hymn starts strictly at its numbered title and runs until the line above the next hymn's title.
3. Multi-page hymns keep the hymnNumber and pageNumber of the page where the title starts.
"""

import hashlib
import json
import re
import subprocess
import sys
import tempfile
from dataclasses import dataclass, field
from pathlib import Path
import pymupdf

MARGIN_HYMN_RE = re.compile(r"^(\d{1,4})[.,]?$")
MARGIN_STANZA_RE = re.compile(r"^(Ch[:.;]?|Chorus:?|\([a-zA-Z]\))$", re.IGNORECASE)
INLINE_HYMN_RE = re.compile(r"^(\d{1,4})\.\s+(.+)$")
INLINE_STANZA_RE = re.compile(r"^(Ch[:.;]|Chorus:?|\([a-zA-Z]\))\s+(.+)$", re.IGNORECASE)
PAGE_NUM_RE = re.compile(r"^\d{1,4}$")
HEADER_RE = re.compile(r"^[A-Z][A-Z\s&/\-]{2,35}$")

HOMOGLYPHS = str.maketrans({
    "Υ": "Y", "Α": "A", "Β": "B", "Ε": "E", "Η": "H",
    "Ι": "I", "Κ": "K", "Μ": "M", "Ν": "N", "Ο": "O",
    "Ρ": "P", "Τ": "T", "Χ": "X", "’": "'", "‘": "'",
})

SMALL_WORDS = {
    "a", "an", "and", "as", "at", "by", "for", "from",
    "in", "of", "on", "or", "the", "to",
}

SWIFT_OCR_SOURCE = r"""
import Foundation
import Vision
import ImageIO

struct OcrBox: Encodable {
    let x0: Double
    let y0: Double
    let x1: Double
    let y1: Double
    let text: String
}

let args = Array(CommandLine.arguments.dropFirst())
var pagesOutput: [[OcrBox]] = []

for path in args {
    let url = URL(fileURLWithPath: path)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let cgImage = CGImageSourceCreateImageAtIndex(src, 0, nil) else {
        pagesOutput.append([])
        continue
    }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    request.recognitionLanguages = ["en-US"]

    let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
    var boxes: [OcrBox] = []
    do {
        try handler.perform([request])
        for obs in (request.results ?? []) {
            guard let top = obs.topCandidates(1).first else { continue }
            let b = obs.boundingBox
            boxes.append(OcrBox(
                x0: Double(b.minX) * 1000.0,
                y0: Double(1.0 - b.maxY) * 1000.0,
                x1: Double(b.maxX) * 1000.0,
                y1: Double(1.0 - b.minY) * 1000.0,
                text: top.string
            ))
        }
    } catch {
        fputs("OCR error on \(path): \(error)\n", stderr)
    }
    pagesOutput.append(boxes)
}

let data = try JSONEncoder().encode(pagesOutput)
FileHandle.standardOutput.write(data)
"""


@dataclass
class Box:
    x0: float
    y0: float
    x1: float
    y1: float
    text: str

    @property
    def y_mid(self) -> float:
        return (self.y0 + self.y1) / 2.0

    @property
    def x_mid(self) -> float:
        return (self.x0 + self.x1) / 2.0


@dataclass
class TextLine:
    y0: float
    y1: float
    y_mid: float
    x0: float
    text: str
    hymn_num: str | None = None
    stanza_tag: str | None = None
    new_paragraph: bool = False
    boxes: list[Box] = field(default_factory=list)


def normalize_text(text: str) -> str:
    text = text.translate(HOMOGLYPHS).replace("|", " ")
    return re.sub(r"\s+", " ", text).strip()


def normalize_stanza_tag(raw: str) -> str:
    low = raw.strip().lower().rstrip(":.;")
    if low in ("ch", "chorus"):
        return "Ch:"
    return low


def is_uppercase_title(text: str) -> bool:
    letters = [c for c in text if c.isalpha()]
    if len(letters) < 3:
        return False
    upper_ratio = sum(1 for c in letters if c.isupper()) / len(letters)
    return upper_ratio >= 0.85


def to_title_case(raw: str) -> str:
    words = raw.strip().split()
    out = []
    for i, w in enumerate(words):
        low = w.lower()
        if i > 0 and low in SMALL_WORDS:
            out.append(low)
        else:
            out.append(low.capitalize() if not low.startswith("'") else low)
    return " ".join(out)


def ensure_vision_ocr_binary() -> Path:
    digest = hashlib.sha256(SWIFT_OCR_SOURCE.encode("utf-8")).hexdigest()[:12]
    bin_path = Path(tempfile.gettempdir()) / f"cuesheet_vision_ocr_{digest}"
    if bin_path.exists():
        return bin_path

    src_path = bin_path.with_suffix(".swift")
    src_path.write_text(SWIFT_OCR_SOURCE, encoding="utf-8")
    print("[info] Compiling built-in macOS Apple Vision OCR helper (one-time)...")
    result = subprocess.run(
        ["swiftc", "-O", str(src_path), "-o", str(bin_path)],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(f"Failed to compile Apple Vision OCR helper:\n{result.stderr}")
    return bin_path


def run_vision_ocr_on_pages(doc: pymupdf.Document, page_indices: list[int], dpi: int = 220) -> dict[int, list[Box]]:
    binary = ensure_vision_ocr_binary()
    ocr_results: dict[int, list[Box]] = {}
    batch_size = 20

    with tempfile.TemporaryDirectory(prefix="cuesheet_ocr_") as tmp_dir:
        tmp_path = Path(tmp_dir)
        for start in range(0, len(page_indices), batch_size):
            batch = page_indices[start : start + batch_size]
            img_paths: list[str] = []
            for idx in batch:
                pix = doc[idx].get_pixmap(dpi=dpi)
                img_file = tmp_path / f"page_{idx:04d}.png"
                pix.save(str(img_file))
                img_paths.append(str(img_file))

            print(
                f"[info] Running offline Apple Vision OCR on pages "
                f"{batch[0] + 1}-{batch[-1] + 1} of {len(doc)}..."
            )
            proc = subprocess.run(
                [str(binary), *img_paths],
                capture_output=True,
                text=True,
            )
            if proc.returncode != 0:
                raise RuntimeError(f"Apple Vision OCR failed:\n{proc.stderr}")

            parsed = json.loads(proc.stdout)
            for idx, page_boxes in zip(batch, parsed):
                ocr_results[idx] = [
                    Box(
                        x0=b["x0"],
                        y0=b["y0"],
                        x1=b["x1"],
                        y1=b["y1"],
                        text=b["text"],
                    )
                    for b in page_boxes
                    if b["text"].strip()
                ]
    return ocr_results


def get_native_boxes(page: pymupdf.Page) -> list[Box]:
    w = page.rect.width or 1.0
    h = page.rect.height or 1.0
    boxes: list[Box] = []
    for x0, y0, x1, y1, text, *_ in page.get_text("words"):
        if text.strip():
            boxes.append(Box(
                x0=(x0 / w) * 1000.0,
                y0=(y0 / h) * 1000.0,
                x1=(x1 / w) * 1000.0,
                y1=(y1 / h) * 1000.0,
                text=text,
            ))
    return boxes


def group_boxes_into_rows(boxes: list[Box], y_tolerance: float = 9.0) -> list[TextLine]:
    if not boxes:
        return []
    rows: list[list[Box]] = []
    for b in sorted(boxes, key=lambda item: (item.y_mid, item.x0)):
        if rows:
            prev_mid = sum(r.y_mid for r in rows[-1]) / len(rows[-1])
            if abs(prev_mid - b.y_mid) <= y_tolerance:
                rows[-1].append(b)
                continue
        rows.append([b])

    lines: list[TextLine] = []
    for row in rows:
        row.sort(key=lambda item: item.x0)
        text = normalize_text(" ".join(item.text for item in row))
        if not text:
            continue
        y0 = min(item.y0 for item in row)
        y1 = max(item.y1 for item in row)
        lines.append(TextLine(
            y0=y0,
            y1=y1,
            y_mid=(y0 + y1) / 2.0,
            x0=row[0].x0,
            text=text,
            boxes=row,
        ))
    return lines


def parse_boxes(boxes: list[Box]) -> tuple[int | None, str | None, list[TextLine]]:
    """Parse normalized 0..1000 text boxes into detected page number, category, and aligned lines."""
    if not boxes:
        return None, None, []

    detected_page: int | None = None
    category: str | None = None

    # 1. Separate footer page number (bottom zone, centered or lowest numeric token)
    non_num_ys = [
        b.y_mid for b in boxes
        if not PAGE_NUM_RE.match(normalize_text(b.text).rstrip("."))
    ]
    lowest_text_y = max(non_num_ys) if non_num_ys else 0.0

    non_footer: list[Box] = []
    footer_candidates: list[tuple[Box, int]] = []
    for b in boxes:
        cleaned = normalize_text(b.text).rstrip(".")
        is_footer_y = b.y_mid > 800.0 and b.y_mid >= lowest_text_y - 10.0
        is_footer_x = (200.0 <= b.x_mid <= 800.0) or b.y_mid > 880.0
        if is_footer_y and is_footer_x and PAGE_NUM_RE.match(cleaned):
            footer_candidates.append((b, int(cleaned)))
        else:
            non_footer.append(b)

    if footer_candidates:
        footer_candidates.sort(key=lambda item: item[0].y_mid, reverse=True)
        detected_page = footer_candidates[0][1]

    # 2. Separate standalone left-margin hymn numbers & stanza tags from body text
    hymn_markers: list[tuple[float, str]] = []
    stanza_markers: list[tuple[float, str]] = []
    body_boxes: list[Box] = []

    for b in non_footer:
        cleaned = normalize_text(b.text)
        if b.x0 < 280.0:
            m_hymn = MARGIN_HYMN_RE.match(cleaned)
            if m_hymn and ("." in cleaned or b.x0 < 180.0):
                hymn_markers.append((b.y_mid, m_hymn.group(1)))
                continue
            m_stanza = MARGIN_STANZA_RE.match(cleaned)
            if m_stanza:
                stanza_markers.append((b.y_mid, normalize_stanza_tag(m_stanza.group(1))))
                continue
        body_boxes.append(b)

    body_lines = group_boxes_into_rows(body_boxes, y_tolerance=9.0)

    # 3. Strip top running section header (e.g., "ENTRANCE")
    filtered_lines: list[TextLine] = []
    for line in body_lines:
        is_top = line.y_mid < 120.0
        near_hymn_marker = any(abs(my - line.y_mid) <= 22.0 for my, _ in hymn_markers)
        if (
            is_top
            and not near_hymn_marker
            and not INLINE_HYMN_RE.match(line.text)
            and HEADER_RE.match(line.text)
        ):
            category = to_title_case(line.text)
            continue
        filtered_lines.append(line)

    body_lines = filtered_lines

    # 4. Snap left-margin hymn numbers to their matching title lines
    for my, num in hymn_markers:
        candidates = [
            (abs(line.y_mid - my), idx, line)
            for idx, line in enumerate(body_lines)
            if abs(line.y_mid - my) <= 26.0 and line.hymn_num is None
        ]
        if not candidates:
            continue
        upper_candidates = [c for c in candidates if is_uppercase_title(c[2].text)]
        best = min(upper_candidates or candidates, key=lambda c: c[0])
        best[2].hymn_num = num

    # 5. Detect inline hymn numbers / stanza tags before paragraph grouping
    for line in body_lines:
        if line.hymn_num is None:
            m = INLINE_HYMN_RE.match(line.text)
            if m and is_uppercase_title(m.group(2)):
                line.hymn_num = m.group(1)
                line.text = m.group(2).strip()
                continue
        if line.stanza_tag is None and line.hymn_num is None:
            m = INLINE_STANZA_RE.match(line.text)
            if m:
                line.stanza_tag = normalize_stanza_tag(m.group(1))
                line.text = m.group(2).strip()

    # 6. Detect vertical paragraph gaps BEFORE snapping margin stanza tags
    gaps = [
        body_lines[i].y_mid - body_lines[i - 1].y_mid
        for i in range(1, len(body_lines))
        if body_lines[i].hymn_num is None
        and body_lines[i - 1].hymn_num is None
        and 8.0 < (body_lines[i].y_mid - body_lines[i - 1].y_mid) < 65.0
    ]
    if len(gaps) >= 3:
        sorted_gaps = sorted(gaps)
        base_step = sorted_gaps[len(sorted_gaps) // 3]
        for i in range(1, len(body_lines)):
            if body_lines[i].hymn_num is not None or body_lines[i - 1].hymn_num is not None:
                continue
            dy = body_lines[i].y_mid - body_lines[i - 1].y_mid
            if dy > base_step * 1.40:
                body_lines[i].new_paragraph = True

    # 7. Group lyric lines into visual stanza blocks and snap margin tags to block starts
    blocks: list[list[TextLine]] = []
    for line in body_lines:
        if line.hymn_num is not None:
            blocks.append([])
            continue
        if not blocks or not blocks[-1] or line.new_paragraph or line.stanza_tag is not None:
            blocks.append([line])
        else:
            blocks[-1].append(line)
    real_blocks = [b for b in blocks if b]

    for my, tag in sorted(stanza_markers, key=lambda item: item[0]):
        containing = [
            b for b in real_blocks
            if (b[0].y0 - 16.0) <= my <= (b[-1].y1 + 16.0)
        ]
        target_block: list[TextLine] | None = None
        if containing:
            target_block = min(
                containing,
                key=lambda b: abs(((b[0].y0 + b[-1].y1) / 2.0) - my),
            )
        else:
            nearest = [
                (min(abs(b[0].y0 - my), abs(b[-1].y1 - my)), b)
                for b in real_blocks
            ]
            nearest = [item for item in nearest if item[0] <= 40.0]
            if nearest:
                target_block = min(nearest, key=lambda item: item[0])[1]

        if target_block is None:
            continue

        # Snap to the first line of the stanza block when tag sits near the top/middle of a short block
        if target_block[0].stanza_tag is None and my <= target_block[0].y_mid + 45.0:
            target_block[0].stanza_tag = tag
        else:
            untagged = [
                (abs(ln.y_mid - my), ln)
                for ln in target_block
                if ln.stanza_tag is None
            ]
            if untagged:
                best_ln = min(untagged, key=lambda item: item[0])[1]
                best_ln.stanza_tag = tag

    return detected_page, category, body_lines


def resolve_page_numbers(detected: list[int | None]) -> list[str]:
    """Interpolate any missing/cropped footer page numbers from consecutive neighbor pages."""
    resolved = list(detected)
    for i in range(len(resolved)):
        if resolved[i] is None:
            left = next(((j, resolved[j]) for j in range(i - 1, -1, -1) if resolved[j] is not None), None)
            right = next(((j, resolved[j]) for j in range(i + 1, len(resolved)) if resolved[j] is not None), None)
            if left and right and (right[1] - left[1]) == (right[0] - left[0]):
                resolved[i] = left[1] + (i - left[0])
            elif left:
                resolved[i] = left[1] + (i - left[0])
            elif right:
                resolved[i] = right[1] - (right[0] - i)
    return [str(p if p is not None else idx + 1) for idx, p in enumerate(resolved)]


def extract_hymns(pdf_path: Path) -> list[dict]:
    doc = pymupdf.open(pdf_path)

    page_boxes: dict[int, list[Box]] = {}
    ocr_needed: list[int] = []
    for idx in range(len(doc)):
        native = get_native_boxes(doc[idx])
        if len(native) >= 5:
            page_boxes[idx] = native
        else:
            ocr_needed.append(idx)

    if ocr_needed:
        page_boxes.update(run_vision_ocr_on_pages(doc, ocr_needed))

    parsed_pages = [parse_boxes(page_boxes.get(idx, [])) for idx in range(len(doc))]
    resolved_pages = resolve_page_numbers([p[0] for p in parsed_pages])

    hymns: list[dict] = []
    current: dict | None = None
    current_category = "General"
    skipped_prefix: list[str] = []
    continued_log: list[str] = []

    for idx, (_, page_category, lines) in enumerate(parsed_pages):
        printed_page = resolved_pages[idx]
        if not lines:
            print(f"[warn] PDF page {idx + 1} returned no text even after OCR.")
            continue

        if page_category:
            current_category = page_category

        is_first_line_on_page = True
        for line in lines:
            if line.hymn_num is not None:
                if current is not None:
                    hymns.append(current)
                current = {
                    "id": f"book_{line.hymn_num}",
                    "hymnNumber": line.hymn_num,
                    "title": to_title_case(line.text),
                    "category": current_category,
                    "pageNumber": printed_page,
                    "lines": [],
                }
                is_first_line_on_page = False
                continue

            if current is None:
                skipped_prefix.append(line.text)
                is_first_line_on_page = False
                continue

            if is_first_line_on_page and printed_page != current["pageNumber"]:
                continued_log.append(
                    f"#{current['hymnNumber']} (starts p.{current['pageNumber']}) -> continued on p.{printed_page}"
                )
            is_first_line_on_page = False

            if line.stanza_tag:
                if current["lines"] and current["lines"][-1] != "":
                    current["lines"].append("")
                current["lines"].append(line.stanza_tag)
                if line.text:
                    current["lines"].append(line.text)
            else:
                if line.new_paragraph and current["lines"] and current["lines"][-1] != "":
                    current["lines"].append("")
                if line.text:
                    current["lines"].append(line.text)

    if current is not None:
        hymns.append(current)

    if skipped_prefix:
        print(f"[info] Skipped {len(skipped_prefix)} trailing lines before the first hymn title on page 1.")
    for note in continued_log:
        print(f"[info] Multi-page stitch: {note}")

    return [
        {
            "id": h["id"],
            "hymnNumber": h["hymnNumber"],
            "title": h["title"],
            "category": h["category"],
            "pageNumber": h["pageNumber"],
            "lyrics": "\n".join(h["lines"]).strip(),
        }
        for h in hymns
    ]


def main() -> None:
    if len(sys.argv) < 2:
        print("Usage: python3 tools/extract_hymnbook_pdf.py <input.pdf> [output.json]")
        sys.exit(1)

    pdf_path = Path(sys.argv[1]).expanduser().resolve()
    out_path = Path(sys.argv[2]) if len(sys.argv) >= 3 else Path("assets/data/hymnbook_seed.json")
    out_path.parent.mkdir(parents=True, exist_ok=True)

    hymns = extract_hymns(pdf_path)
    payload = {"version": 1, "hymns": hymns}
    out_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    print(f"\nExtracted {len(hymns)} hymns -> {out_path}\n")
    for h in hymns:
        stanzas = len([b for b in h["lyrics"].split("\n\n") if b.strip()])
        print(
            f"  #{h['hymnNumber']:>3} | p.{h['pageNumber']:<3} | "
            f"{h['category']:<10} | {stanzas} stanzas | {h['title']}"
        )


if __name__ == "__main__":
    main()
