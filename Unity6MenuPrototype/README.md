# DRIFT LEGENDS — Unity 6 menu prototype

This is a separate Unity 6 project folder added alongside the existing Godot game.
The existing Godot project and its game mechanics are not overwritten.

## Stage 1: greybox menu

1. Install/open Unity 6 (6000.0 LTS).
2. Open this folder as a Unity project: `Unity6MenuPrototype`.
3. Let Unity resolve the packages. Unity 6 ships the uGUI/TextMeshPro package with the Editor, so a separate legacy TextMeshPro package is not pinned here.
4. In the Unity menu select:
   `Drift Legends → Этап 1 — создать серый макет меню`.
5. Open the generated scene:
   `Assets/Scenes/Stage1_GrayboxMenu.unity`.
6. Press Play.

The current stage contains only a grey layout prototype. The navigation buttons open placeholder panels with a Back button. The exit and Discord controls are deliberately placeholders at this stage.

## Layout reference

Canvas reference resolution: 1920×1080.
Canvas Scaler: Scale With Screen Size, Match Width Or Height = 0.5.
The controls use the coordinates and dimensions from the brief.

## Stage 3: procedural Tokyo without Blender

1. Open the Unity project and wait for compilation.
2. Select `Drift Legends → Этап 3 — создать Токио без Blender`.
3. Open `Assets/Scenes/Stage3_TokyoProceduralMenu.unity` and press Play.

Road, skyline, torii gates, elevated expressway, sakura, street lamps, neon and a hero coupe are generated from Unity primitives and materials. No Blender install, FBX import or external 3D download is required. The geometry is deliberately lightweight and procedural; later stages refine composition, UI art and performance.

## Next

- Stage 4: camera composition and HDRP lighting refinement.
- Stage 5: final UI art, animations and sound.
- Stage 6: game data, button behaviour and JSON save.
- Stage 7: aspect-ratio checks and optimisation.

No Unity Editor run is claimed from this environment; validate the generated scene in Unity after opening the project.


- Stage 2: Blender vehicle and preview render.
- Stage 3: Tokyo environment assets.
- Stage 4: Unity HDRP lighting and camera.
- Stage 5: final art, slanted buttons, hover/click transitions and sound.
- Stage 6: game data, button behaviour and JSON save.
- Stage 7: aspect-ratio checks and optimisation.

No Unity Editor or Blender run is claimed from this environment; validate the generated scene in Unity after opening the project.
