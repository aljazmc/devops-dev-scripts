import math
import os
import xml.etree.ElementTree as ET

WIDTH = 1920
HEIGHT = 1080
CENTER = (WIDTH / 2, HEIGHT / 2)
TEETH = 24
BACKGROUND = "#10233f"
RING = "#f4b942"
FACE = "#1d4e6b"
TICK = "#ffffff"


def gear(outer, inner):
    """The outline of a badge with TEETH points, as a path."""
    points = []
    for index in range(TEETH * 2):
        radius = outer if index % 2 == 0 else inner
        angle = math.pi * index / TEETH
        points.append(f"{CENTER[0] + radius * math.sin(angle):.2f},"
                      f"{CENTER[1] - radius * math.cos(angle):.2f}")
    return "M" + " L".join(points) + " Z"


def circle(svg, radius, **attributes):
    ET.SubElement(svg, "circle", cx=str(CENTER[0]), cy=str(CENTER[1]),
                  r=str(radius), **attributes)


def welcome():
    svg = ET.Element("svg", xmlns="http://www.w3.org/2000/svg",
                     width=str(WIDTH), height=str(HEIGHT),
                     viewBox=f"0 0 {WIDTH} {HEIGHT}")
    ET.SubElement(svg, "title").text = "It works"
    ET.SubElement(svg, "rect", width="100%", height="100%", fill=BACKGROUND)
    ET.SubElement(svg, "path", d=gear(420, 372), fill=RING)
    circle(svg, 320, fill=FACE)
    circle(svg, 290, fill="none", stroke=RING, **{"stroke-width": "6"})
    ET.SubElement(svg, "path", d="M 820 550 L 920 650 L 1110 440", fill="none",
                  stroke=TICK, **{"stroke-width": "56", "stroke-linecap": "round",
                                  "stroke-linejoin": "round"})
    return ET.tostring(svg, encoding="unicode", xml_declaration=True)


# --- output ----------------------------------------------------------------

def load_project(target):
    """Build the SVG document and return it with the output path (without
    extension) of this project inside the root-level target directory,
    named after the project folder; the exporters and savesvg.py call it."""
    project_dir = os.path.dirname(os.path.abspath(__file__))
    root_dir = os.path.dirname(os.path.dirname(project_dir))
    target_dir = os.path.join(root_dir, target)
    os.makedirs(target_dir, exist_ok=True)

    return welcome(), os.path.join(target_dir, os.path.basename(project_dir))


if __name__ == "__main__":
    print(welcome())
