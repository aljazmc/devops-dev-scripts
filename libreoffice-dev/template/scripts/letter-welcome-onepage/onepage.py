import os
from xml.sax.saxutils import escape

TITLE = "It works"
# project.sh warns if a font is not installed
DESIGN = {"accent": "#18a303",
          "font": "Lato"}
PARAGRAPHS = [
    "This page is made of a script. LibreOffice wrote it without a window, "
    "in a container of your own runner.",
    "Change this text in scripts/letter-welcome-onepage/onepage.py, push it "
    "to a branch, and open a pull request: the runner builds the page again.",
    "Once the change is merged to main, the new page is on the website.",
]

NAMESPACES = {
    "office": "urn:oasis:names:tc:opendocument:xmlns:office:1.0",
    "style": "urn:oasis:names:tc:opendocument:xmlns:style:1.0",
    "text": "urn:oasis:names:tc:opendocument:xmlns:text:1.0",
    "draw": "urn:oasis:names:tc:opendocument:xmlns:drawing:1.0",
    "fo": "urn:oasis:names:tc:opendocument:xmlns:xsl-fo-compatible:1.0",
    "svg": "urn:oasis:names:tc:opendocument:xmlns:svg-compatible:1.0",
}


def frame(x, y, width, height, content):
    """A text box at a fixed place of the page, in centimetres: both Writer
    and Draw, which makes the pictures, put it there."""
    return (f'<draw:frame draw:style-name="box" text:anchor-type="page" '
            f'text:anchor-page-number="1" svg:x="{x}cm" svg:y="{y}cm" '
            f'svg:width="{width}cm" svg:height="{height}cm">'
            f"<draw:text-box>{content}</draw:text-box></draw:frame>")


def paragraph(style, text):
    return f'<text:p text:style-name="{style}">{escape(text)}</text:p>'


def paragraph_style(name, size, color, weight="normal"):
    return (f'<style:style style:name="{name}" style:family="paragraph">'
            f'<style:paragraph-properties fo:margin-bottom="0.5cm" '
            f'fo:line-height="140%"/><style:text-properties '
            f'fo:font-family="{DESIGN["font"]}" fo:font-size="{size}pt" '
            f'fo:font-weight="{weight}" fo:color="{color}"/></style:style>')


def onepage():
    names = " ".join(f'xmlns:{prefix}="{uri}"'
                     for prefix, uri in NAMESPACES.items())
    body = "".join(paragraph("body", text) for text in PARAGRAPHS)
    return (
        f'<?xml version="1.0" encoding="UTF-8"?><office:document {names} '
        'office:version="1.3" '
        'office:mimetype="application/vnd.oasis.opendocument.text">'
        "<office:automatic-styles>"
        + paragraph_style("title", 34, DESIGN["accent"], "bold")
        + paragraph_style("body", 13, "#34414e")
        + '<style:style style:name="box" style:family="graphic">'
        '<style:graphic-properties draw:stroke="none" draw:fill="none" '
        'fo:border="none" fo:padding="0cm"/></style:style>'
        '<style:page-layout style:name="a4"><style:page-layout-properties '
        'fo:page-width="21cm" fo:page-height="29.7cm" fo:margin="2cm"/>'
        "</style:page-layout></office:automatic-styles>"
        '<office:master-styles><style:master-page style:name="Standard" '
        'style:page-layout-name="a4"/></office:master-styles>'
        "<office:body><office:text>"
        + frame(3, 4, 15, 2, paragraph("title", TITLE))
        + frame(3, 7, 15, 12, body)
        + "</office:text></office:body></office:document>")


def load_project(target):
    """Build the document and return it with the output path (without
    extension) inside the root-level target directory, named after the
    project's folder; the exporters and saveodf.py call it."""
    project_dir = os.path.dirname(os.path.abspath(__file__))
    target_dir = os.path.join(os.path.dirname(os.path.dirname(project_dir)), target)
    os.makedirs(target_dir, exist_ok=True)
    return onepage(), os.path.join(target_dir, os.path.basename(project_dir))


if __name__ == "__main__":
    print(onepage())
