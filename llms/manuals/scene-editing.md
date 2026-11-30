# The Defold scene editor {#manuals:scene-editing}

The **Scene Editor** is the visual editor used to build and edit scenes such as collections, game objects, and other visual assets.

The initial camera view depends on the resource. 3D resources such as models and glTF scenes default to **perspective**, while 2D resources such as sprites, tilemaps and GUI scenes default to **orthographic**. You can change the camera orientation, projection and grid through the scene toolbar.

## Opening the Scene Editor

Open the Scene Editor by double-clicking a visual resource in the *Assets* pane, such as:

- **Scene structure** — collections (`.collection`), game objects (`.go`)
- **2D assets** — atlas (`.atlas`), tilemaps (`.tilemap`), sprites (`.sprite`), tile sources (`.tilesource`)
- **3D assets** — models (`.model`, `.glb`, `.gltf`)
- **UI** — GUI scenes (`.gui`)
- **Effects** — particle effects (`.particlefx`)
- And others

## Remembered scene views

The editor remembers the camera state for each scene resource when its tab is closed or the editor exits. Reopening the same resource restores its view, so different collections or models can retain different camera positions, orientations and projections.

Visibility filters are also remembered per scene. Hiding models or component guides in one scene does not require using the same filters in another. These are editor view settings and do not change the game's camera or runtime visibility.

For resources without a saved camera state, model, mesh and glTF resources start in perspective. Collision objects choose their view from the project's 2D/3D physics setting; collections and game objects choose an initial view based on their scene geometry.

## Scene view navigation (camera controls)

The Scene Editor camera can be controlled with mouse and keyboard. The available controls depend on whether you are using the standard camera navigation or **Free Camera Mode**.

### Standard navigation (all visual editors)

These controls are available in visual editors:

- **Pan**
  - `Alt`/`⌥ Option` + `Left Mouse Button`
- **Zoom**
  - `Mouse Wheel`, or
  - `Ctrl`/`^ Control` + `Alt`/`⌥ Option` + `Left Mouse Button`
- **Rotate/Orbit (3D) around selection**
  - `Ctrl`/`^ Control` + `Left Mouse Button`

You may also use **Frame Selection** (`F`) to focus the camera on the current selection.

### Axis gizmo

The **Scene View Axis Gizmo** appears in the bottom-right corner of the scene view in 3D mode. It shows the camera's orientation relative to the world axes: **X** is red, **Y** is green and **Z** is blue.

| Control | Action |
| --- | --- |
| `Left Mouse Click` on an axis handle | Align the camera to view along that axis. The opposite handles provide views from the other side. |
| Click an already aligned axis handle | Switch to the opposite view along the same axis. |
| Hold `Left Mouse Button` and drag the gizmo | Orbit around the camera's current focus point. You can drag from an axis handle or the circular area around the handles, without holding a modifier key. |

Axis alignment preserves the camera's focus point, distance and projection. Use **Frame Selection** (`F`) first to focus on an object, then use the gizmo to inspect it from different directions. Standard pan, zoom and `Ctrl`/`^ Control` + `Left Mouse Button` orbit controls remain available.

The gizmo is available with both perspective and orthographic projection in 3D mode. In 2D mode it is hidden; use **Align/Realign Camera 2D/3D** in the [toolbar](#toolbar-overview), or press `.`, to switch to 3D. Use the separate [camera projection toggle](#camera-type-perspective-vs-orthographic) to choose perspective or orthographic projection. The gizmo controls the Scene Editor's view of your scene.

## 2D and 3D scene orientation

The scene view can be used in both 2D and 3D workflows. A typical 2D setup uses an orthographic view with the grid on the X-Y plane:

To work in 3D, turn off the **2D** toggle in the toolbar. This changes the view orientation and switches to the 3D grid settings. You can use the **Grid Settings** dropdown to adjust the grid plane and appearance.

For a perspective view, enable **Perspective camera** in the toolbar:

You can also change the view through the **View** menu.

Use the [axis gizmo](#axis-gizmo) in 3D mode to align the view to an axis or orbit with the mouse.

## Toolbar overview

In the top-right of the scene view there is a toolbar with commonly used tools and view options.

The options in the toolbar numbered from left to right are:

1. **Move tool** (`W`) - move selected objects.
2. **Rotate tool** (`E`) - rotate selected objects.
3. **Scale tool** (`R`) - resize selected objects.
4. **Grid** - toggle the grid, or use the dropdown to open Grid Settings.
5. **2D mode** (`2D`) - switch between 2D and 3D orientation. You can also use **Realign Camera** (`.`).
6. **Perspective camera** - switch between perspective and orthographic projection in 3D mode. Use the dropdown for camera settings.
7. **Visibility filters** - show or hide component types and guides in the scene view.

Hover over a toolbar button to see its keyboard shortcut, including any custom binding.

## Selecting and manipulating objects {#manipulating-objects}

### Selecting objects

`Left Mouse Click` on objects in the main window to select them. The rectangle (or cuboid) surrounding the object in the editor view will highlight with cyan to indicate what item is selected. The selected object is also highlighted in the `Outline` view as in the picture above.

  You can also select objects by:

- `Left Mouse Click` and `Drag` to select all objects inside the selection region.
- `Left Mouse Click` objects in the `Outline`, and while holding `⇧ Shift` you can expand selection or while holding `Ctrl`/`⌘ Cmd` you can (un)select clicked.

#### Move tool

To move objects, use the *Move Tool*. You can find it in the Toolbar in the top right corner of the scene editor, or by pressing the `W` key.

The gizmo changes and shows a set of manipulators - squares and arrows (selected manipulator will turn to orange color) that you can `Drag` to move:

- one cyan center square handle to move the object only in the screen space,
- 3 red, green and blue arrows along each axis to move the object only along the given X, Y or Z axis.
- 3 red, green and blue square handles (outlined with a transparent fill) to move the object only on the given plane, e.g. X-Y (blue) and (visible if rotating the camera in 3D) X-Z (green) and Y-Z (red) planes.

#### Rotate tool

To rotate objects, use the *Rotate Tool* by selecting it in the Toolbar, or by pressing the `E` key.

This tool consists of four circular manipulators (selected manipulator will turn to orange color) that you can `Drag` to rotate:

- one cyan (outer, biggest circle) manipulator that rotates the object in the screen space
- 3 smaller red, green and blue circle manipulators allowing rotation around each of the X, Y and Z axes separately. For 2D orthographic view, the two of them are perpendicular to the X- and Y-axis, so the circles only appear as two lines crossing the object.

#### Scale tool

To scale objects, use the *Scale Tool* by selecting it in the toolbar, or by pressing the `R` key.

This tool consists of a set of square/cube manipulators (selected manipulator will turn to orange color) that you can `Drag` to scale:

- one cyan cube in the center scales the object uniformly in all axes (including Z).
- 3 red, blue and green cube manipulators scale the object along each of the X, Y and Z axes separately.
- 3 red, green and blue square manipulators (outlined with a transparent fill) scale the object on the X-Y, X-Z or Y-Z planes separately.

### Visibility filters

Click on the **Visibility Eye Icon** (`👁`) in the Toolbar to toggle visibility of various component types as well as bounding boxes and guide lines (`Component Guides` or shortcut `Ctrl` + `H` (Win/Linux) or `^ Ctrl` + `⌘ Cmd` + `H`(Mac)).

## Grid settings

The grid can be customized to match your workflow (especially useful in 3D). Click the **Grid Settings** button (`▦`) to open the grid settings popup.

The editor keeps separate grid settings for 2D and 3D views. Set the size, plane and appearance while the desired mode is active; switching modes restores that mode's grid settings. **Reset to Defaults** resets the active mode's settings.

Settings include:

- **Grid size (X/Y/Z)**
  Sets the spacing between grid lines along each axis. Use smaller values for precise placement of small objects, or larger values for a broader overview.
- **Active plane (X/Y/Z)**
  Selects which plane the grid is drawn on. In 2D workflows this is typically **Z** (the default X-Y plane). In 3D workflows, **Y** is common to represent a ground/floor plane.
- **Align Plane to View**
  Updates the grid plane when you click an axis on the 3D [axis gizmo](#axis-gizmo). Turn this off to keep the chosen plane when switching views.
- **Grid color**
  Sets the color of the grid lines. Useful for contrast against different scene backgrounds.
- **Grid opacity**
  Controls how transparent the grid lines are. Lower values make the grid less intrusive while still providing a reference.
- A **Reset to Defaults** button
  Restores all grid settings to their original values.

## Camera type: Perspective vs Orthographic

The Scene Editor supports both:

- **Orthographic** camera (common in 2D workflows)
- **Perspective** camera (common in 3D workflows)

Use the camera toggle in the toolbar to switch. In 3D scenes, perspective navigation usually feels more natural.

## Free Camera Mode

For fast 3D navigation, the Scene Editor provides **Free Camera Mode**, a first-person / “FPS-style” camera.

### Activating Free Camera Mode

- Hold `Right Mouse Button` — Free Camera Mode is active as long as the button is held
- `Shift` + ``` (backtick) — toggles Free Camera Mode on, keeping it active after release

On some keyboard layouts (e.g. Swedish) the backtick key is a dead key and may not trigger the shortcut as expected. You
can rebind this shortcut in `File ▸ Preferences ▸ Keys` and enter a shortcut for `Scene -> Free Camera -> Activate`

When Free Camera Mode is active the Scene View is highlighted with a line around the edges.

### Exiting Free Camera Mode

- Release `Right Mouse Button` (when activated by hold), or
- `Left Mouse Button`, `Right Mouse Button` (press and release), or press `Esc` when Free Camera Mode was activated as a toggle.

### Looking around (mouse look)

While Free Camera Mode is active, these keys control camera movement (instead of editor tools):

- Move the mouse to control **yaw** (left/right) and **pitch** (up/down)
- Pitch is clamped to avoid flipping the camera

You can also optionally invert the Y axis (see **Free camera settings** below).

### Moving

While Free Camera Mode is active:

- `W` — forward
- `S` — backward
- `A` — left
- `D` — right
- `E` — up
- `Q` — down

All movement keys can be rebound in `File ▸ Preferences ▸ Keys`. Then search for `Scene -> Free Camera`

Speed modifiers:

- Hold `Shift` — move faster
- Hold `Alt`/`⌥ Option` — move slower / more precisely

### Walking mode (optional)

Free Camera Mode supports **Walking Mode**.

When enabled:
- Up/down movement is constrained to behave more like grounded first-person walking on a ground plane.
- This is useful when exploring a level and you want consistent “grounded” movement.

## Camera settings popup

The perspective camera button in the toolbar has a settings popup for camera-related preferences.

The popup contains:

- **Move Speed**
  Adjusts free camera movement speed.

- **Look Sensitivity**
  Adjusts how quickly the camera rotates in response to mouse movement.

- **Invert Y**
  Inverts vertical mouse look.

- **Walking Mode**
  Constrains movement for ground-like navigation.

- **Reset to Defaults**
  Restores default camera settings.