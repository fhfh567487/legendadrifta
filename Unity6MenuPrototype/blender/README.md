# Stage 2 — Blender vehicle asset

This folder contains a procedural Blender build script for an original, unbranded
1990s Japanese sports coupe inspired by the Drift Legends visual direction.

## Generate the asset

Install Blender 4.5 LTS or newer, then run this from PowerShell or a terminal:

```powershell
blender -b -P .\Unity6MenuPrototype\blender\build_car.py
```

The script locates the Unity project relative to its own file path and creates:

- `Assets/Models/Car/DriftLegends_Coupe.blend`
- `Assets/Models/Car/DriftLegends_Coupe.fbx`
- `Assets/Models/Car/DriftLegends_Coupe_Report.json`
- `Assets/Textures/Car/DriftLegends_Body_BaseColor_4K.png`
- `Assets/Textures/Car/DriftLegends_Body_Normal_4K.png`
- `Assets/Textures/Car/DriftLegends_Body_Roughness_4K.png`
- `Assets/Textures/Car/DriftLegends_Body_Metalness_4K.png`
- `blender/preview/DriftLegends_Coupe_Preview.png`

## Model notes

The vehicle is constructed from separate editable mesh objects: pearl body shell,
roof/glass, front and rear bumpers, headlamp and tail-lamp assemblies, carbon trim,
side vinyl, exhausts, wing, and four separate wheel rigs. Each wheel rig is an Empty
with its local X axis aligned to the axle, so the wheel can be rotated independently.
Mesh parts receive applied rotation/scale and Smart UV Project unwraps.

The primary shell uses four 4096×4096 PBR images. The current maps are intentionally
simple neutral starter maps; the purple vinyl is separate geometry/material so the
livery can be recoloured independently. The Blender file also contains a studio
camera, floor and lights for the preview; these preview-only objects are excluded
from the FBX vehicle export.

The GitHub Actions workflow builds the Blender scene, exports the FBX, renders the
preview PNG and packages the output as an artifact.
