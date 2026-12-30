# DRIFT LEGENDS — Unity 6 menu prototype

This is a separate Unity 6 project folder added alongside the existing Godot game.
The existing Godot project and its game mechanics are not overwritten.

## Stage 1: greybox menu

1. Install/open Unity 6 (6000.0 LTS).
2. Open this folder as a Unity project: `Unity6MenuPrototype`.
3. Let Unity resolve the packages. Unity 6 includes TextMeshPro through uGUI, so a separate legacy TextMeshPro package is not pinned here.
4. Before the first scene build, select `Window → TextMeshPro → Import TMP Essential Resources`. This imports the default font assets used by the generated UI.

5. In the Unity menu select:
   `Drift Legends → Этап 1 — создать серый макет меню`.
6. Open the generated scene:
   `Assets/Scenes/Stage1_GrayboxMenu.unity`.
7. Press Play.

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

## Stage 4: cinematic camera and lighting

1. Open the Unity project and wait for compilation.
2. Select `Drift Legends → Этап 4 — кинематографичный свет и камера`.
3. Open `Assets/Scenes/Stage4_TokyoCinematicMenu.unity` and press Play.

This pass tightens the camera composition, enables HDR on the camera, adds colored spotlights for the coupe, torii and tower, and places lightweight neon reflection accents on the road. It uses standard Unity components and does not require extra packages. The look may vary with the project's active render pipeline and HDRP volume settings.

## Stage 5: polished menu, animation and sound

1. Open the Unity project and wait for compilation.
2. Select `Drift Legends → Этап 5 — финальный UI, анимации и звук`.
3. Open `Assets/Scenes/Stage5_TokyoPolishedMenu.unity` and press Play.

This pass skins the menu with dark translucent panels and violet/pink neon accents, gives the menu buttons a slight racing-style slant, adds animated hover/selection scaling and synthesised UI hover/click tones. The tones are generated at runtime; no audio files or external downloads are needed. The existing navigation panels are still placeholders and will be connected to game data in stage 6.

## Stage 6: functional menu and local save

1. Open the Unity project and wait for compilation.
2. Select `Drift Legends → Этап 6 — рабочее меню и сохранения`.
3. Open `Assets/Scenes/Stage6_FunctionalMenu.unity` and press Play.

The garage lets you select the starter coupe and buy three additional cars with in-game cash. The map menu stores the selected location. Tuning purchases engine, handling and grip levels. Cases use displayed reward odds (60/25/10/4/1 percent) and award in-game cash. The money screen grants a $5,000 daily in-game bonus (once per UTC day). Settings adjust UI audio volume. Stage 7 adds selectable graphics presets, FPS limits (30/60/120/monitor refresh rate) and windowed/fullscreen mode. Display preferences are stored separately with Unity PlayerPrefs. The selected car, map, money, stars, level, experience and upgrade levels are stored as JSON at `Application.persistentDataPath/drift_legends_save.json`.

This is menu/game-data functionality only: no real-money purchases, external Discord invite, driving physics or playable race scene are claimed. The race button currently displays the selected setup; the actual driving mode is a separate implementation task.

## Windows EXE build (Unity 6)

The workflow `.github/workflows/build-unity-windows.yml` builds the Unity project as a Windows x64 player and uploads the complete output folder (the `.exe` plus its required `_Data` folder and runtime files).

Before the first build, add these repository Actions secrets in GitHub:
- `UNITY_LICENSE`: the contents of the activated Unity Personal `.ulf` license file.
- `UNITY_EMAIL`: the email address of the Unity account.
- `UNITY_PASSWORD`: the Unity account password.

Do not put license credentials in the repository or in chat. See the [GameCI activation guide](https://game.ci/docs/github/activation/) for the one-time Personal license setup.

Then open the repository's **Actions → Build Unity Windows EXE → Run workflow**, select branch `feature/unity6-menu-stage3-environment`, and start the run. When it succeeds, open that run and download artifact `DRIFT-LEGENDS-UNITY-WINDOWS-x64`. Extract the ZIP and run `DRIFT LEGENDS.exe`; keep the adjacent `DRIFT LEGENDS_Data` folder and other runtime files together with it.

The workflow uses Unity 6 version from `ProjectSettings/ProjectVersion.txt` and generates the final scene automatically before exporting. A successful build has not yet been produced until a GitHub Actions run completes successfully.

## Stage 7: final Tokyo menu, responsive layout and optimisation

1. Open the Unity project and wait for script compilation.
2. Select `Drift Legends → Этап 7 — финальная сцена и оптимизация`.
3. Open `Assets/Scenes/Stage7_FinalTokyoMenu.unity` and press Play.
4. Open `НАСТРОЙКИ` to change graphics quality, FPS limit and window mode.
5. The editor command `Drift Legends → Проверить активную сцену` checks the required menu buttons and components.

This pass adapts Canvas scaling to the screen aspect ratio and fits the functional popup to the safe area. It removes decorative 3D colliders, disables unneeded environment shadows/probes, enables static batching for the generated environment and shortens the camera far clip. Graphics and display preferences are saved separately from career progress.

The editor validator checks scene structure; it is not a substitute for entering Play Mode or making a player build. No Unity Editor run, compilation, frame-rate benchmark or final visual test is claimed from this environment. Actual driving physics, a playable race scene and distinct map scenes remain separate tasks.


## Mountain Pass + separate vehicle workflow

The mountain environment and the vehicle are separate assets. Do not merge the Supra into the Blender mountain scene.

### 1. Export the Blender map

1. Open the saved GPX mountain-pass `.blend` file.
2. Run `Tools/Blender/Export_MountainPass_For_Unity.py` from Blender's Scripting workspace.
3. The script exports `DRIFT_LEGENDS_MountainPass_Unity.fbx` beside the .blend file.
4. It preserves the original Blender scene and exports a `CAR_SPAWN` Empty marker, copied from `CAR_START` when available.
5. Copy the FBX into `Unity6MenuPrototype/Assets/DRIFT_LEGENDS/Environment/`.

Expected Blender collections:
- Required: `DRIFT LEGENDS | REAL ALPINE LOOP`
- Optional: `DL | Scenic Upgrade (safe to rebuild)`

### 2. Import the Supra separately

1. Copy the downloaded Supra FBX and any companion texture files into `Assets/DRIFT_LEGENDS/Vehicles/SupraMK4/`.
2. In Unity, select the FBX and check its scale/import settings.
3. Drag it into the scene to check orientation and scale, then create a Prefab by dragging it from Hierarchy into the Project window.
4. Keep the model's source and license information with the project.

### 3. Set up spawning and third-person camera

1. Add `DriftLegendsChaseCamera` to the Main Camera.
2. Create an empty GameObject named `VehicleSpawner` and attach `DriftLegendsVehicleSpawner`.
3. Assign the Supra Prefab to **Car Prefab**.
4. Optionally assign the imported `CAR_SPAWN` transform to **Spawn Point**. If left empty, the spawner searches the loaded scene for a child named `CAR_SPAWN`.
5. Enter Play Mode. The car should instantiate at the spawn marker and the chase camera will follow it.

This is the initial spawn/camera layer only. Vehicle physics, wheel colliders, drift handling and damage are not implemented yet. Unity compilation and Play Mode testing still need to be done on the project machine.
