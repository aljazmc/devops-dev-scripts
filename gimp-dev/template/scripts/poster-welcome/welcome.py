import os

import gi

gi.require_version("Gimp", "3.0")
gi.require_version("Gegl", "0.4")

from gi.repository import Gegl, Gimp

WIDTH = 1920
HEIGHT = 1080
SKY = ("#1b1035", "#d2532b")  # top and bottom
SUN = "#ffd166"
HILLS = (  # colour, and the points of the ridge from left to right
    ("#5b2245", (0, 700, 420, 560, 900, 730, 1400, 540, 1920, 690)),
    ("#2b1233", (0, 860, 520, 760, 1080, 890, 1560, 770, 1920, 850)),
)


def add_layer(image, name):
    layer = Gimp.Layer.new(image, name, WIDTH, HEIGHT,
                           Gimp.ImageType.RGBA_IMAGE, 100.0, Gimp.LayerMode.NORMAL)
    image.insert_layer(layer, None, 0)
    return layer


def fill_selection(image, layer, color):
    Gimp.context_set_foreground(Gegl.Color.new(color))
    layer.edit_fill(Gimp.FillType.FOREGROUND)
    Gimp.Selection.none(image)


def add_sky(image):
    layer = add_layer(image, "Sky")
    Gimp.context_set_foreground(Gegl.Color.new(SKY[0]))
    Gimp.context_set_background(Gegl.Color.new(SKY[1]))
    Gimp.context_set_gradient_fg_bg_rgb()
    layer.edit_gradient_fill(Gimp.GradientType.LINEAR, 0, False, 1, 0, True,
                             0, 0, 0, HEIGHT * 0.75)


def add_sun(image):
    layer = add_layer(image, "Sun")
    image.select_ellipse(Gimp.ChannelOps.REPLACE, 1180, 300, 280, 280)
    fill_selection(image, layer, SUN)


def add_hills(image):
    for number, (color, ridge) in enumerate(HILLS, 1):
        layer = add_layer(image, f"Hill {number}")
        image.select_polygon(Gimp.ChannelOps.REPLACE,
                             [*ridge, WIDTH, HEIGHT, 0, HEIGHT])
        fill_selection(image, layer, color)


def welcome():
    image = Gimp.Image.new(WIDTH, HEIGHT, Gimp.ImageBaseType.RGB)
    Gimp.context_set_antialias(True)
    Gimp.context_set_feather(False)
    add_sky(image)
    add_sun(image)
    add_hills(image)
    return image


# --- output ----------------------------------------------------------------

def load_project(target, flatten=True):
    """Build the image and return it with the output path (without
    extension) of this project inside the root-level target directory, named
    after the project folder; the exporters and savexcf.py call it.

    Unless flatten is False (formats keeping layers), the image is flattened.
    """
    image = welcome()
    if flatten:
        image.flatten()

    project_dir = os.path.dirname(os.path.abspath(__file__))
    root_dir = os.path.dirname(os.path.dirname(project_dir))
    target_dir = os.path.join(root_dir, target)
    os.makedirs(target_dir, exist_ok=True)

    return image, os.path.join(target_dir, os.path.basename(project_dir))
