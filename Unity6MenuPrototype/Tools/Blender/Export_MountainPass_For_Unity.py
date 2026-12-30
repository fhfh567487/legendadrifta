import bpy
import math
import os

# DRIFT LEGENDS — Export the existing Alpine Mountain Pass to Unity.
# Run in the saved MountainPass.blend scene using Blender > Scripting > Alt+P.
# Exports only the real GPX map collection and optional scenic-upgrade collection.
# Creates a CAR_SPAWN empty from CAR_START if needed. Does not rebuild the map.

MAP_COLLECTION = "DRIFT LEGENDS | REAL ALPINE LOOP"
SCENIC_COLLECTION = "DL | Scenic Upgrade (safe to rebuild)"
OUTPUT_FILE = "DRIFT_LEGENDS_MountainPass_Unity.fbx"
SPAWN_NAME = "CAR_SPAWN"

def find_collection(parent, name):
    if parent.name == name:
        return parent
    for child in parent.children:
        found = find_collection(child, name)
        if found:
            return found
    return None

def collect_recursive(collection, output):
    if not collection:
        return
    for obj in collection.objects:
        output.add(obj)
    for child in collection.children:
        collect_recursive(child, output)

def find_spawn_source(objects):
    for obj in objects:
        if obj.name.upper().startswith("CAR_START"):
            return obj
    return None

def create_spawn(map_collection, objects, road):
    for obj in objects:
        if obj.name == SPAWN_NAME:
            return obj
    source = find_spawn_source(objects)
    empty = bpy.data.objects.new(SPAWN_NAME, None)
    map_collection.objects.link(empty)
    empty.empty_display_type = "ARROWS"
    empty.empty_display_size = 3.0
    if source:
        empty.matrix_world = source.matrix_world.copy()
        return empty

    # Fallback: derive a spawn transform from the first two road ribbon samples.
    if road and road.type == "MESH" and len(road.data.vertices) >= 4:
        verts = road.data.vertices
        centers = []
        for i in range(0, len(verts)-1, 2):
            c = (verts[i].co + verts[i+1].co) * 0.5
            centers.append(road.matrix_world @ c)
        if len(centers) >= 2:
            forward = centers[1] - centers[0]
            forward.z = 0
            if forward.length > 0.001:
                forward.normalize()
            empty.location = centers[0]
            empty.location.z += 0.7
            empty.rotation_euler[2] = math.atan2(forward.y, forward.x) - math.pi/2
    return empty

def main():
    if not bpy.data.filepath:
        raise RuntimeError("Save the .blend project first (Ctrl+Shift+S).")

    map_collection = find_collection(bpy.context.scene.collection, MAP_COLLECTION)
    if map_collection is None:
        raise RuntimeError("Could not find map collection: " + MAP_COLLECTION +
                           ". Open the saved GPX mountain-pass project.")

    scenic_collection = find_collection(bpy.context.scene.collection, SCENIC_COLLECTION)
    sources = set()
    collect_recursive(map_collection, sources)
    collect_recursive(scenic_collection, sources)

    road = next((o for o in sources if o.type == "MESH" and
                 ("REAL GPX ROAD" in o.name.upper() or "TOUGE ROAD" in o.name.upper())), None)
    if road is None:
        raise RuntimeError("Road mesh not found in map collection.")

    spawn = create_spawn(map_collection, sources, road)
    sources.add(spawn)

    temp = bpy.data.collections.new("TEMP | DRIFT LEGENDS FBX EXPORT")
    bpy.context.scene.collection.children.link(temp)
    copies = []

    try:
        for original in sorted(sources, key=lambda o: o.name):
            if original.type not in {"MESH", "CURVE", "EMPTY"}:
                continue
            if original.type == "EMPTY" and original.name != SPAWN_NAME:
                continue
            duplicate = original.copy()
            if original.data is not None:
                duplicate.data = original.data.copy()
            temp.objects.link(duplicate)
            duplicate.matrix_world = original.matrix_world.copy()
            copies.append(duplicate)

        # Convert only duplicated curves to meshes; original scene remains untouched.
        for duplicate in list(copies):
            if duplicate.type == "CURVE":
                bpy.ops.object.select_all(action="DESELECT")
                duplicate.select_set(True)
                bpy.context.view_layer.objects.active = duplicate
                bpy.ops.object.convert(target="MESH")
                converted = bpy.context.view_layer.objects.active
                if converted and converted not in copies:
                    copies.append(converted)

        bpy.ops.object.select_all(action="DESELECT")
        exportables = [o for o in copies if o.name in bpy.context.scene.objects]
        if not exportables:
            raise RuntimeError("No map objects were prepared for export.")
        for obj in exportables:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = next(
            (o for o in exportables if o.type == "MESH"), exportables[0])

        output = os.path.join(os.path.dirname(bpy.data.filepath), OUTPUT_FILE)
        bpy.ops.export_scene.fbx(
            filepath=output,
            use_selection=True,
            object_types={"EMPTY", "MESH"},
            global_scale=1.0,
            apply_unit_scale=True,
            axis_forward="-Z",
            axis_up="Y",
            use_mesh_modifiers=True,
            mesh_smooth_type="FACE",
            add_leaf_bones=False,
            bake_anim=False,
            path_mode="AUTO",
            embed_textures=False
        )
        print("DRIFT LEGENDS map export complete:", output)
        print("Exported objects:", len(exportables))
        print("Spawn marker:", SPAWN_NAME)
        print("Note: procedural Blender shader graphs may need material recreation in Unity.")
    finally:
        for obj in list(temp.objects):
            bpy.data.objects.remove(obj, do_unlink=True)
        bpy.data.collections.remove(temp)
        bpy.ops.object.select_all(action="DESELECT")

main()
