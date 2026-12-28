# DRIFT LEGENDS — Unity 6 / Tokyo Environment Stage 3

Stage 3 adds a fully procedural Blender environment generator. It creates a night-Tokyo menu environment with wet asphalt, puddle plates, two red torii gates, elevated expressway, modular buildings with emissive windows, a red-white lattice broadcast tower, three sakura trees, street lamps, a violet 東京 sign, a large moon and a purple atmosphere volume.

## Generate the scene

Install Blender 4.2+ (Blender 4.3 LTS recommended), then from the repository root run:

\`\`\`powershell
blender -b -P .\Unity6MenuPrototype\blender\build_environment.py
\`\`\`

The script writes:
- \`Assets/Models/Environment/Tokyo_Night_Environment.blend\`
- \`Assets/Models/Environment/Tokyo_Night_Environment.fbx\`
- \`Assets/Models/Environment/environment_manifest.json\`
- \`blender/preview/Tokyo_Night_Environment_Preview.png\`

## Notes

- The entire environment is generated from editable Blender objects by Python; no downloaded map or copyrighted game assets are used.
- Materials are procedural and include emissive night lighting. The wet road and puddle plates are designed to receive reflections in Unity HDRP; final screen-space reflection settings belong to Stage 4.
- The script does not generate final 2K PBR texture sets for every environment asset. It creates editable procedural materials instead.
- No Blender render or FBX export is claimed until the script has actually been run in Blender.
- Import the FBX into Unity in Stage 4, then set the HDRP camera, fog, bloom, reflections, and menu composition.

## Existing work

This folder is part of the separate Unity 6 prototype. The original Godot game is left untouched.
