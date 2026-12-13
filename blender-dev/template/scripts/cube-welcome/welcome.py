import math
import os

import bpy

# PREVIEW=1 in the environment: half resolution and every fourth frame
PREVIEW = os.environ.get("PREVIEW", "") not in ("", "0")
PREVIEW_PERCENTAGE = 50
PREVIEW_STEP = 4

FPS = 12
SECONDS = 2
FRAMES = FPS * SECONDS
CUBE_COLOR = (0.9, 0.2, 0.02, 1)  # linear RGBA
FLOOR_COLOR = (0.03, 0.05, 0.09, 1)


def material(name, color, roughness):
    new = bpy.data.materials.new(name)
    new.use_nodes = True
    shader = new.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = roughness
    return new


def setup_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    # without a graphics card, EEVEE needs minutes for a frame, and Cycles with
    # few samples and the denoiser seconds
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 8
    scene.cycles.use_denoising = True
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = FRAMES
    scene.world = bpy.data.worlds.new("World")
    scene.world.color = (0.01, 0.015, 0.03)
    return scene


def add_cube():
    bpy.ops.mesh.primitive_cube_add(size=2, location=(0, 0, 1.6))
    cube = bpy.context.object
    cube.data.materials.append(material("Cube", CUBE_COLOR, 0.35))
    bevel = cube.modifiers.new("Bevel", 'BEVEL')
    bevel.width = 0.12
    bevel.segments = 4

    # a quarter turn looks like none on a cube, so the video loops
    for frame, angle in ((1, 0), (FRAMES + 1, math.pi / 2)):
        cube.rotation_euler.z = math.radians(25) + angle
        cube.keyframe_insert("rotation_euler", index=2, frame=frame)


def add_floor():
    bpy.ops.mesh.primitive_plane_add(size=40)
    bpy.context.object.data.materials.append(material("Floor", FLOOR_COLOR, 0.6))


def add_light_and_camera(scene):
    bpy.ops.object.light_add(type='SUN', rotation=(math.radians(40), 0, math.radians(35)))
    bpy.context.object.data.energy = 4
    bpy.ops.object.camera_add(location=(0, -9, 4.2),
                              rotation=(math.radians(73), 0, 0))
    scene.camera = bpy.context.object


def welcome():
    scene = setup_scene()
    add_cube()
    add_floor()
    add_light_and_camera(scene)


# --- output ----------------------------------------------------------------

def load_project(target):
    """Build the scene and return the output path (without extension) of this
    project inside the root-level target directory, named after the project
    folder: what the exporters and saveblend.py write to."""
    welcome()
    project_dir = os.path.dirname(os.path.abspath(__file__))
    root_dir = os.path.dirname(os.path.dirname(project_dir))

    if PREVIEW:
        scene = bpy.context.scene
        scene.render.resolution_percentage = PREVIEW_PERCENTAGE
        scene.frame_step = PREVIEW_STEP
        scene.render.fps_base *= PREVIEW_STEP
        target = os.path.join(target, "preview")

    target_dir = os.path.join(root_dir, target)
    os.makedirs(target_dir, exist_ok=True)

    return os.path.join(target_dir, os.path.basename(project_dir))


if __name__ == "__main__":
    welcome()
