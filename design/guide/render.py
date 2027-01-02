"""Renders the frames of the movement guide from the BodyParts3D anatomy model.

    blender -b --factory-startup -P render.py -- <meshes> <out> [exercise ...] [--frames 0,18,36] [--draft]

<meshes> holds stl/<id>.stl for the parts in parts.json. Writes <out>/<exercise>/<frame>.png and <out>/<exercise>.json
with the place of the shoulder, elbow and hand in each frame. See README.md.
"""
import json, math, re, sys
from pathlib import Path

import bpy
import numpy as np
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

FRAMES = 37
# Angles in degrees at the start and the end of the movement. The body faces -y and its right arm is at -x.
GUIDES = {
    "forwardElevation": dict(pose=dict(flex=(0, 90)), muscle=r"(clavicular|acromial) part of right deltoid",
                             target=(0, -290, 1140), azimuth=-90, elevation=4, height=980),
    "externalRotation": dict(pose=dict(elbow=(90, 90), turn=(0, 45)), muscle=r"right (infraspinatus|teres minor)",
                             target=(-235, -130, 1190), azimuth=-140, elevation=38, height=740, band=(420, -330, 1060)),
    "trapeziusRow": dict(pose=dict(flex=(35, -25)), muscle=r"ascending part of right trapezius",
                         target=(-90, -150, 1075), azimuth=-126, elevation=10, height=980, band=(-170, -900, 1060)),
}
SKIP = re.compile(r"platysma|gluteus|tensor fasc|quadratus lum|retinac|epicranius|of right leg")

args = sys.argv[sys.argv.index("--") + 1:]
draft = "--draft" in args
frames = range(FRAMES)
if "--frames" in args:
    at = args.index("--frames")
    frames = [int(i) for i in args[at + 1].split(",")]
    del args[at:at + 2]
args = [a for a in args if a != "--draft"]
MESHES, OUT = Path(args[0]), Path(args[1])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def read_stl(path):
    data = path.read_bytes()
    count = int.from_bytes(data[80:84], "little")
    points = np.frombuffer(data, np.dtype([("n", "<f4", 3), ("v", "<f4", (3, 3)), ("a", "<u2")]), count, 84)["v"].reshape(-1, 3)
    vertices, index = np.unique(np.round(points, 2), axis=0, return_inverse=True)
    return vertices.astype(np.float64), index.reshape(-1, 3).astype(np.int32)


meshes = []
for part in json.loads((Path(__file__).parent / "parts.json").read_text()):
    path = MESHES / "stl" / f"{part['id']}.stl"
    if path.exists() and path.stat().st_size > 84 and not SKIP.search(part["name"]):
        meshes.append((part["name"], part["kind"], *read_stl(path)))
by_name = {name: vertices for name, _, vertices, _ in meshes}

# The shoulder is the centre of a sphere through the head of the humerus; the elbow is the bone's lower end.
humerus = by_name["right humerus"]
head = humerus[(humerus[:, 2] > 1312) & (humerus[:, 0] > -172)]
SHOULDER = np.linalg.lstsq(np.c_[2 * head, np.ones(len(head))], (head ** 2).sum(1), rcond=None)[0][:3]
ELBOW = humerus[humerus[:, 2] < 1062].mean(0)
LENGTH = np.linalg.norm(ELBOW - SHOULDER)
AXIS = (ELBOW - SHOULDER) / LENGTH
# The model's arm hangs a little forward. Flexion is counted from a line from the shoulder straight down to the hand.
HANG = by_name["right third metacarpal bone"].mean(0) - SHOULDER
REST = np.degrees(np.arctan2(-HANG[1], -HANG[2]))
STILL = re.compile(r"rib|scapula|clavicle|trapezius|linea|spinalis|splenius|cervic|capitis|serratus|pectoralis minor|(external|internal) oblique|rectus|hip"
                   r"|iliocost|longiss|intercost|rhomb|levator|sternum|costal|vertebra|disk")
CROSSES_SHOULDER = re.compile(r"deltoid|pectoralis major|latissimus|teres m|spinatus|subscap")
STARTS_AT_SHOULDER = re.compile(r"biceps|triceps|coracobrach")


def turn(points, centre, axis, angle):
    axis, v = np.asarray(axis, float), points - centre
    cos, sin = np.cos(angle)[:, None], np.sin(angle)[:, None]
    return centre + v * cos + np.cross(axis, v) * sin + axis * (v @ axis)[:, None] * (1 - cos)


def arm_weights(name, vertices):
    """How far each vertex follows the upper arm (0...1) and its place along it, or None for the trunk."""
    if STILL.search(name) or vertices[:, 0].mean() > -60 or (vertices[:, 0].min() > -140 and not CROSSES_SHOULDER.search(name)):
        return None
    along = (vertices - SHOULDER) @ AXIS / LENGTH
    distance = np.linalg.norm(vertices - (SHOULDER + np.clip(along, 0, 1)[:, None] * AXIS * LENGTH), axis=1)
    weight = np.ones(len(vertices))
    if "deltoid" in name:
        weight = (1 - smooth(38, 105, distance)) * smooth(-0.3, 0.3, along)
    elif CROSSES_SHOULDER.search(name):
        weight = (1 - smooth(28, 95, distance)) * smooth(-0.12, 0.32, along)
        if "latiss" in name:
            weight *= 1 - smooth(0.2, 0.5, along)
    elif STARTS_AT_SHOULDER.search(name):
        weight = smooth(-0.15, 0.18, along)
    return weight, along


def pose(vertices, weights, angles):
    if weights is None:
        return vertices
    weight, along = weights
    vertices = turn(vertices, ELBOW, (1, 0, 0), -np.radians(angles.get("elbow", 0)) * smooth(0.93, 1.07, along))
    vertices = turn(vertices, SHOULDER, AXIS, np.radians(angles.get("turn", 0)) * weight * smooth(0.1, 0.9, along))
    return turn(vertices, SHOULDER, (1, 0, 0), -np.radians(angles["flex"] - REST if "flex" in angles else 0) * weight)


def linear(hex_colour):
    channels = [int(hex_colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels] + [1]


def plain(name, colour, roughness=0.5):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = linear(colour)
    shader.inputs["Roughness"].default_value = roughness
    return material


def fibres(name, light, dark, tendon, roughness=0.42):
    """Muscle with fibres along its length and pale ends."""
    material = plain(name, light, roughness)
    nodes, link = material.node_tree.nodes, material.node_tree.links.new
    shader = nodes["Principled BSDF"]
    shader.inputs["Subsurface Weight"].default_value = 0.15
    shader.inputs["Subsurface Radius"].default_value = (4, 2, 1.4)
    shader.inputs["Coat Weight"].default_value = 0.12
    direction = nodes.new("ShaderNodeAttribute"); direction.attribute_name = "fibre"
    mapping = nodes.new("ShaderNodeMapping"); mapping.inputs["Scale"].default_value = (0.012, 0.55, 0.55)
    noise = nodes.new("ShaderNodeTexNoise"); noise.inputs["Scale"].default_value = 1; noise.inputs["Detail"].default_value = 5
    noise.inputs["Roughness"].default_value = 0.62
    ramp = nodes.new("ShaderNodeValToRGB")
    for element, place, colour in zip(ramp.color_ramp.elements, (0.33, 0.66), (dark, light)):
        element.position, element.color = place, linear(colour)
    ends = nodes.new("ShaderNodeAttribute"); ends.attribute_name = "tendon"
    mix = nodes.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.inputs[7].default_value = linear(tendon)
    bump = nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.55; bump.inputs["Distance"].default_value = 1.1
    link(direction.outputs["Vector"], mapping.inputs["Vector"]); link(mapping.outputs[0], noise.inputs["Vector"])
    link(noise.outputs["Fac"], ramp.inputs["Fac"]); link(ends.outputs["Fac"], mix.inputs["Factor"])
    link(ramp.outputs["Color"], mix.inputs[6]); link(mix.outputs[2], shader.inputs["Base Color"])
    link(noise.outputs["Fac"], bump.inputs["Height"]); link(bump.outputs[0], shader.inputs["Normal"])
    return material


def build(name, kind, vertices, faces, material):
    mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(len(vertices)); mesh.vertices.foreach_set("co", vertices.astype(np.float32).ravel())
    mesh.loops.add(len(faces) * 3); mesh.loops.foreach_set("vertex_index", faces.ravel())
    mesh.polygons.add(len(faces)); mesh.polygons.foreach_set("loop_start", np.arange(0, len(faces) * 3, 3))
    mesh.polygons.foreach_set("use_smooth", np.ones(len(faces), bool))
    if kind == "muscle":
        middle = vertices.mean(0)
        _, _, axes = np.linalg.svd(vertices[::max(1, len(vertices) // 4000)] - middle, full_matrices=False)
        along = (vertices - middle) @ axes.T
        mesh.attributes.new("fibre", "FLOAT_VECTOR", "POINT").data.foreach_set("vector", along.astype(np.float32).ravel())
        u = (along[:, 0] - along[:, 0].min()) / (np.ptp(along[:, 0]) + 1e-6)
        tendon = (1 - smooth(0, 0.16, np.minimum(u, 1 - u))) * (0.35 if "deltoid" in name else 0.8)
        if "external oblique" in name:
            tendon = np.maximum(tendon, (1 - smooth(30, 80, np.abs(vertices[:, 0]))) * 0.38)
        mesh.attributes.new("tendon", "FLOAT", "POINT").data.foreach_set("value", tendon.astype(np.float32))
    mesh.materials.append(material)
    mesh.update(calc_edges=True)
    made = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(made)
    return made


def stretch_band(band, hand, anchor):
    spline = band.data.splines[0]
    spline.points[0].co, spline.points[1].co = (*hand, 1), (*anchor, 1)


def render(exercise):
    guide = GUIDES[exercise]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    muscle = fibres("muscle", "#D3C7C3", "#8F7D7A", "#F6EFEB")
    working = fibres("working", "#E3186E", "#980A4A", "#FFB3D0", 0.36)
    bone = plain("bone", "#EFE6DA")
    moving = []
    for name, kind, vertices, faces in meshes:
        material = bone if kind != "muscle" else working if re.search(guide["muscle"], name) else muscle
        made = build(name, kind, vertices, faces, material)
        weights = arm_weights(name, vertices)
        if weights:
            moving.append((made, name, vertices, weights))
        # The left half is the right half mirrored. From the side only its fingers would show, so there it has no arm.
        if "right" in name and not (weights and exercise == "forwardElevation"):
            build(name + " mirrored", kind, vertices * (-1, 1, 1), faces[:, ::-1], bone if kind != "muscle" else muscle)
    if anchor := guide.get("band"):
        curve = bpy.data.curves.new("band", "CURVE")
        curve.dimensions, curve.bevel_depth = "3D", 7
        curve.splines.new("POLY").points.add(1)
        curve.materials.append(plain("band", "#3A1726", 0.6))
        band = bpy.data.objects.new("band", curve)
        scene.collection.objects.link(band)

    target, azimuth, elevation = Vector(guide["target"]), math.radians(guide["azimuth"]), math.radians(guide["elevation"])

    def place(made, side, up, distance):
        made.location = target + Vector((math.sin(side) * math.cos(up), -math.cos(side) * math.cos(up), math.sin(up))) * distance
        made.rotation_euler = (target - made.location).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(made)

    lens = bpy.data.cameras.new("camera")
    lens.sensor_fit, lens.sensor_height, lens.lens, lens.clip_start, lens.clip_end = "VERTICAL", 24, 24 * 4200 / guide["height"], 10, 20000
    camera = bpy.data.objects.new("camera", lens)
    place(camera, azimuth, elevation, 4200)
    scene.camera = camera
    for side, up, distance, size, energy, colour in [(-42, 38, 1900, 900, 46, (1, 0.97, 0.94)), (50, 10, 2100, 1500, 14, (0.93, 0.96, 1)),
                                                     (155, 40, 1800, 700, 40, (1, 1, 1)), (-150, 25, 1800, 600, 26, (1, 0.93, 0.9))]:
        light = bpy.data.lights.new("light", "AREA")
        light.size, light.energy, light.color = size, energy * 1e6, colour
        place(bpy.data.objects.new("light", light), azimuth + math.radians(side), math.radians(up), distance)
    scene.world = bpy.data.worlds.new("world")
    scene.world.use_nodes = True
    sky = scene.world.node_tree.nodes["Background"]
    sky.inputs[0].default_value, sky.inputs[1].default_value = (1, 0.98, 0.97, 1), 0.55

    scene.render.engine = "CYCLES"
    devices = bpy.context.preferences.addons["cycles"].preferences
    devices.compute_device_type = "METAL"
    devices.get_devices()
    for device in devices.devices:
        device.use = device.type != "CPU"
    scene.cycles.device, scene.cycles.samples, scene.cycles.use_denoising, scene.cycles.max_bounces = "GPU", 12 if draft else 32, True, 6
    scene.cycles.seed = 1       # the same noise in every frame, so still muscles do not shimmer
    scene.render.use_persistent_data = True
    scene.render.film_transparent = True
    scene.render.resolution_x = scene.render.resolution_y = 420 if draft else 900
    scene.view_settings.view_transform, scene.view_settings.look = "AgX", "AgX - Medium High Contrast"
    scene.render.image_settings.color_mode = "RGBA"

    places = []
    for frame in frames:
        angles = {joint: a + (b - a) * frame / (FRAMES - 1) for joint, (a, b) in guide["pose"].items()}
        for made, name, vertices, weights in moving:
            posed = pose(vertices, weights, angles)
            made.data.vertices.foreach_set("co", posed.astype(np.float32).ravel())
            made.data.update()
            if name == "right third metacarpal bone":
                hand = posed.mean(0)
        elbow = pose(ELBOW[None], (np.ones(1), np.ones(1)), {**angles, "elbow": 0})[0]
        if anchor:
            stretch_band(band, hand, anchor)
        bpy.context.view_layer.update()
        seen = [world_to_camera_view(scene, camera, Vector(p)) for p in (SHOULDER, elbow, hand)]
        places.append([[round(p.x, 4), round(1 - p.y, 4)] for p in seen])
        scene.render.filepath = str(OUT / exercise / f"{frame:02}.png")
        bpy.ops.render.render(write_still=True)
    if len(places) == FRAMES:
        (OUT / f"{exercise}.json").write_text(json.dumps(places))


for exercise in args[2:] or GUIDES:
    render(exercise)
