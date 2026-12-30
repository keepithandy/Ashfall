"""Build the editable library from the GLBs in this directory. Run in background Blender."""
from pathlib import Path
import hashlib

import bpy
from mathutils import Vector, Quaternion

if not bpy.app.background:
    raise RuntimeError("Run in background mode to keep the current Blender scene intact.")

HERE = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.name = "Ashfall | Ground clutter"
scene.unit_settings.system = 'METRIC'
images = {}
assets = []
for folder, title, x0, step in [('groups', 'Ground clutter', -4.2, 2.9),
                                 ('plants', 'Ground cover', 3.5, 1.75)]:
    shelf = bpy.data.collections.new(title)
    scene.collection.children.link(shelf)
    for i, path in enumerate(sorted((HERE / folder).glob('*.glb'))):
        before = set(scene.objects)
        result = bpy.ops.import_scene.gltf(filepath=str(path), import_pack_images=True)
        if 'FINISHED' not in result:
            raise RuntimeError(f"Could not import {path}")
        objects = set(scene.objects) - before
        root, = [o for o in objects if not o.parent]
        assert root.type == 'EMPTY' and root.location.length < 0.0001
        root.empty_display_size = .12
        root.location = (x0 + (i % 3 - 1) * step, (1 - i // 3) * step, 0)
        group = bpy.data.collections.new(path.stem)
        shelf.children.link(group)
        parts = sorted(objects - {root}, key=lambda o: o.name)
        for obj in [root] + parts:
            for owner in list(obj.users_collection):
                owner.objects.unlink(obj)
            group.objects.link(obj)
        for obj in parts:
            assert obj.type == 'MESH' and obj.data.polygons and obj.data.uv_layers and obj.active_material
            if obj.data.users > 1:
                obj.data = obj.data.copy()
            assert not obj.data.validate(verbose=True), obj.name
            assert obj.data.color_attributes or any(n.type == 'TEX_IMAGE' for n in obj.active_material.node_tree.nodes)
        assets.append((root, parts))
        group.asset_mark()
        group.asset_data.description = f"Ashfall • {title} • {path.stem}"
        group.instance_offset = root.location
        print('CHECK', path.stem, len(parts), sum(len(o.data.polygons) for o in parts), flush=True)
assert len(assets) == 18
for image in list(bpy.data.images):
    if image.type != 'IMAGE':
        continue
    assert image.packed_file and image.size[0] > 0, image.name
    key = (hashlib.sha256(image.packed_file.data).digest(), image.colorspace_settings.name)
    if key in images:
        image.user_remap(images[key])
        bpy.data.images.remove(image)
    else:
        images[key] = image
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active = None
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == 'VIEW_3D':
            view = area.spaces.active
            view.overlay.show_extras = False
            view.overlay.show_floor = False
            view.overlay.show_axis_x = False
            view.overlay.show_axis_y = False
            view.shading.light = 'STUDIO'
            view.shading.color_type = 'VERTEX'
            view.shading.show_cavity = True
            view.region_3d.view_perspective = 'ORTHO'
            view.region_3d.view_rotation = Quaternion((1, 0, 0), 0.59)
            view.region_3d.view_location = Vector((-1.15, 0, .16))
            view.region_3d.view_distance = 11.5
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / 'Ashfall_Ground_Clutter.blend'), compress=True)
