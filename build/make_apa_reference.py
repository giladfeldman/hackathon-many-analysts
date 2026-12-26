"""make_apa_reference.py - turns pandoc's default reference.docx into an APA 7-style one for the kit.

Times New Roman 12 pt, double spacing, 1-inch margins, first-line indent for body text, APA heading levels
(level 1 centred bold, level 2 flush-left bold), centred bold title, page numbers are left to Word.
Run from the repository folder:  python build/make_apa_reference.py   (needs build/pandoc-default-reference.docx, python-docx)
"""
from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Pt, Inches, RGBColor
from docx.oxml.ns import qn

src = "build/pandoc-default-reference.docx"
out = "kit/tools/apa-reference.docx"
d = Document(src)
for s in d.sections:
    s.top_margin = s.bottom_margin = s.left_margin = s.right_margin = Inches(1)

BLACK = RGBColor(0, 0, 0)
for st in d.styles:
    try:
        f = st.font
    except AttributeError:
        continue
    if f is None:
        continue
    f.name = "Times New Roman"
    rpr = st.element.rPr
    if rpr is not None and rpr.rFonts is not None:
        for a in list(rpr.rFonts.attrib):
            if a.endswith("Theme"):
                del rpr.rFonts.attrib[a]
        for a in ("w:hAnsi", "w:cs", "w:eastAsia"):
            rpr.rFonts.set(qn(a), "Times New Roman")
    if st.name not in ("Source Code", "Verbatim Char"):
        f.color.rgb = BLACK


def para(name, size=12, bold=None, italic=None, align=None, indent=None, space_after=0, double=True):
    try:
        st = d.styles[name]
    except KeyError:
        return
    st.font.size = Pt(size)
    if bold is not None:
        st.font.bold = bold
    if italic is not None:
        st.font.italic = italic
    pf = st.paragraph_format
    pf.space_before = Pt(0)
    pf.space_after = Pt(space_after)
    pf.line_spacing = 2.0 if double else 1.0
    if align is not None:
        pf.alignment = align
    if indent is not None:
        pf.first_line_indent = indent


C = WD_ALIGN_PARAGRAPH.CENTER
L = WD_ALIGN_PARAGRAPH.LEFT
para("Normal")
para("Body Text", indent=Inches(0.5))
para("First Paragraph", indent=Inches(0.5))
para("Compact", double=False, indent=Inches(0))
para("Title", size=12, bold=True, align=C, space_after=12)
para("Subtitle", size=12, align=C)
para("Author", size=12, align=C)
para("Date", size=12, align=C)
para("Abstract", size=12, align=L, indent=Inches(0))
para("Heading 1", size=12, bold=True, italic=False, align=C)
para("Heading 2", size=12, bold=True, italic=False, align=L)
para("Heading 3", size=12, bold=True, italic=True, align=L)
para("Table Caption", size=12, italic=True, align=L, double=False, space_after=6)
para("Image Caption", size=12, italic=True, align=L, double=False, space_after=12)
para("Bibliography", indent=Inches(-0.5))
d.core_properties.author = d.core_properties.last_modified_by = ""
d.save(out)
print("wrote", out)
