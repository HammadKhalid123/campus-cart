#!/usr/bin/env python3
"""Generate Campus Cart Viva PDF from markdown report."""

from pathlib import Path

from fpdf import FPDF

ROOT = Path(__file__).resolve().parents[1]
MD_PATH = ROOT / "docs" / "CAMPUS_CART_VIVA_REPORT.md"
PDF_PATH = ROOT / "docs" / "CAMPUS_CART_VIVA_REPORT.pdf"


class VivaPDF(FPDF):
    def header(self):
        self.set_font("Helvetica", "B", 10)
        self.set_text_color(80, 80, 80)
        self.cell(0, 8, "Campus Cart - University Viva Technical Report", align="C", new_x="LMARGIN", new_y="NEXT")
        self.ln(2)

    def footer(self):
        self.set_y(-12)
        self.set_font("Helvetica", "I", 8)
        self.set_text_color(120, 120, 120)
        self.cell(0, 8, f"Page {self.page_no()}/{{nb}}", align="C", new_x="LMARGIN", new_y="NEXT")


def sanitize(text: str) -> str:
    replacements = {
        "\u2014": "-",
        "\u2013": "-",
        "\u2018": "'",
        "\u2019": "'",
        "\u201c": '"',
        "\u201d": '"',
        "\u2192": "->",
        "\u2190": "<-",
        "\u2022": "-",
        "\u2713": "[OK]",
        "\u274c": "[X]",
        "\u26a0": "[!]",
        "`": "'",
    }
    for old, new in replacements.items():
        text = text.replace(old, new)
    cleaned = []
    for ch in text:
        try:
            ch.encode("latin-1")
            cleaned.append(ch)
        except UnicodeEncodeError:
            cleaned.append("?")
    return "".join(cleaned)


def write_line(pdf: VivaPDF, text: str, h: float = 5, bold: bool = False) -> None:
    text = text.strip()
    if not text:
        return

    pdf.set_x(pdf.l_margin)
    style = "B" if bold else ""
    pdf.set_font("Helvetica", style, pdf.font_size_pt)

    width = pdf.epw
    chunk_size = 100
    start = 0
    while start < len(text):
        chunk = text[start : start + chunk_size]
        pdf.multi_cell(width, h, chunk, new_x="LMARGIN", new_y="NEXT")
        start += chunk_size


def render_markdown(pdf: VivaPDF, content: str) -> None:
    pdf.set_auto_page_break(auto=True, margin=15)
    pdf.alias_nb_pages()

    for raw_line in content.splitlines():
        line = sanitize(raw_line.rstrip())

        if not line.strip():
            pdf.ln(2)
            continue

        if line.startswith("# "):
            pdf.ln(4)
            pdf.set_font("Helvetica", "B", 16)
            pdf.set_text_color(13, 27, 76)
            write_line(pdf, line[2:].strip(), 8, bold=True)
            pdf.ln(2)
            continue

        if line.startswith("## "):
            pdf.ln(3)
            pdf.set_font("Helvetica", "B", 13)
            pdf.set_text_color(30, 60, 120)
            write_line(pdf, line[3:].strip(), 7, bold=True)
            pdf.ln(1)
            continue

        if line.startswith("### "):
            pdf.ln(2)
            pdf.set_font("Helvetica", "B", 11)
            pdf.set_text_color(50, 50, 50)
            write_line(pdf, line[4:].strip(), 6, bold=True)
            pdf.ln(1)
            continue

        if line.startswith("```") or line.strip().startswith("+"):
            continue

        if line.startswith("|"):
            if set(line.replace("|", "").replace("-", "").replace(":", "").strip()) <= {" "}:
                continue
            line = " ".join(part.strip() for part in line.split("|") if part.strip())

        if line.startswith("- ") or line.startswith("* "):
            pdf.set_font("Helvetica", "", 9)
            pdf.set_text_color(30, 30, 30)
            write_line(pdf, line)
            continue

        if line.startswith("Q") and ":" in line[:4]:
            pdf.ln(1)
            pdf.set_font("Helvetica", "B", 9)
            pdf.set_text_color(0, 80, 40)
            write_line(pdf, line, bold=True)
            continue

        if line.startswith("A:"):
            pdf.set_font("Helvetica", "", 9)
            pdf.set_text_color(40, 40, 40)
            write_line(pdf, line)
            continue

        pdf.set_font("Helvetica", "", 9)
        pdf.set_text_color(30, 30, 30)
        write_line(pdf, line)


def main() -> None:
    if not MD_PATH.exists():
        raise SystemExit(f"Markdown report not found: {MD_PATH}")

    content = MD_PATH.read_text(encoding="utf-8")
    pdf = VivaPDF()
    pdf.set_margins(15, 15, 15)
    pdf.add_page()
    render_markdown(pdf, content)
    PDF_PATH.parent.mkdir(parents=True, exist_ok=True)
    pdf.output(str(PDF_PATH))
    print(f"PDF generated: {PDF_PATH}")


if __name__ == "__main__":
    main()
