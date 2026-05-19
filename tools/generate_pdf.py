#!/usr/bin/env python3
"""
Simple Markdown -> PDF generator (basic formatting).
Usage:
  pip install reportlab
  python tools/generate_pdf.py docs/summary.md docs/summary.pdf

This script uses simple rules: # headings -> larger text, - bullets, paragraphs.
"""
import sys
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, ListFlowable, ListItem
from reportlab.lib.units import mm


def md_to_flowables(md_text):
    lines = md_text.splitlines()
    flow = []
    styles = getSampleStyleSheet()
    normal = styles['Normal']
    h1 = ParagraphStyle('H1', parent=styles['Heading1'], fontSize=18, leading=22)
    h2 = ParagraphStyle('H2', parent=styles['Heading2'], fontSize=14, leading=18)

    buf_bullets = []

    def flush_bullets():
        nonlocal buf_bullets
        if not buf_bullets:
            return
        items = [ListItem(Paragraph(item.strip('- ').strip(), normal)) for item in buf_bullets]
        flow.append(ListFlowable(items, bulletType='bullet'))
        flow.append(Spacer(1, 6))
        buf_bullets = []

    for line in lines:
        if line.strip() == '':
            flush_bullets()
            flow.append(Spacer(1,6))
            continue
        if line.startswith('# '):
            flush_bullets()
            flow.append(Paragraph(line.lstrip('# ').strip(), h1))
            flow.append(Spacer(1,6))
            continue
        if line.startswith('## '):
            flush_bullets()
            flow.append(Paragraph(line.lstrip('# ').strip(), h2))
            flow.append(Spacer(1,6))
            continue
        if line.strip().startswith('- '):
            buf_bullets.append(line)
            continue
        # fallback: paragraph
        flush_bullets()
        flow.append(Paragraph(line.strip(), normal))
    flush_bullets()
    return flow


def main():
    if len(sys.argv) < 3:
        print('Usage: generate_pdf.py input.md output.pdf')
        sys.exit(2)

    src = sys.argv[1]
    dst = sys.argv[2]

    with open(src, 'r', encoding='utf-8') as f:
        md = f.read()

    doc = SimpleDocTemplate(dst, pagesize=A4, rightMargin=20*mm, leftMargin=20*mm, topMargin=20*mm, bottomMargin=20*mm)
    flow = md_to_flowables(md)
    doc.build(flow)
    print('PDF written to', dst)

if __name__ == '__main__':
    main()
