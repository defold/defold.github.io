# Decals

Shows how to attach a decal to the surface of an animated 3D model

[Project files](https://github.com/defold/examples/tree/master/material/decals)

This example shows how to attach a decal to an animated 3D model so it sticks to the surface as the character moves. This is useful for a sticker or a painting applied to a 3D surface.

With a mouse, place the logo on the character and release. As the character walks, the logo follows the moving surface. Rotate the character before placing the logo to reach another side.

| Action | Mouse | Touch |
| --- | --- | --- |
| Rotate the model | Move while holding `left mouse button`. | `Drag` with one finger. |
| Move the decal | Move while holding `right mouse button`. | - |
| Zoom | `Scroll` the mouse wheel. | - |

## Setup

- **character** holds the model and its script.
  - **model** draws `character-medium.glb` with `decal.material` and plays the animations from `walk.glb`. Its Y offset is deliberately chosen to place the rotation pivot near the torso.
  - **script** rotates the character, positions the stamp and switches between the walking animation and the placement pose.
- **camera** holds the perspective camera.
- **info** holds the GUI with the mouse controls.

In `decal.material`, use the `model` tag and set **Vertex Space** to **Local**. Add the vertex constants `view_proj` (ViewProj) and `model_to_projector` (User Matrix4). On the model, assign the Skater Masculine skin to `skin_texture` and the Defold logo to `logo_texture`.

## How It Works

Think of the logo as a stamp. The shader draws the character’s skin and adds the logo wherever the stamp touches the surface. Both colors belong to the same triangles, so they cannot flicker from competing for the same depth.

When you hold the right mouse button, the character switches to Kenney’s still `0.Targeting Pose`. Dragging moves a small box along with the pointer. The vertex shader locates each point of the original mesh relative to that box. Inside the box, the fragment shader reads the logo on surfaces that face the stamp. The transparent parts let the skin show through.

When you release the button, the character resumes `Walk`. The logo keeps its coordinates on the original mesh while the bones move the vertices. Try placing the logo on an arm to see it follow the arm through the walk.

## Credits

Kenney's [Animated Characters Protagonists](https://kenney.nl/assets/animated-characters-protagonists) under CC0 1.0.

## Scripts

### main.script

```lua
local WIDTH = sys.get_config_number("display.width") -- <1>
local HEIGHT = sys.get_config_number("display.height")

local UP = vmath.vector3(0, 1, 0) -- <2>
local DRAG_SPEED = 0.4 -- <3>
local MODEL_OFFSET = vmath.matrix4_translation(vmath.vector3(0, -2, 0)) -- <4>
local CAMERA_OBJECT_URL = "/camera"

local function place_sticker(x, y) -- <5>
	local projection = camera.get_projection(msg.url("/camera#camera")) -- <6>
	local screen_x = 2 * x / WIDTH - 1 -- <7>
	local screen_y = 2 * y / HEIGHT - 1
	local ray = vmath.vector3(screen_x / projection.m00, screen_y / projection.m11, -1) -- <8>
	local distance = go.get_position(CAMERA_OBJECT_URL).z / go.get_scale().x -- <9>
	local center = vmath.vector3(ray.x * distance, ray.y * distance, 0) -- <10>
	local stamp = vmath.matrix4_look_at(center, center + ray, UP) -- <11>
	local rotation = vmath.matrix4_quat(go.get_rotation()) -- <12>
	local model_to_projector_matrix = stamp * rotation * MODEL_OFFSET -- <13>
	go.set("#model", "model_to_projector", model_to_projector_matrix) -- <14>
end

local function rotate(self) -- <15>
	local yaw = vmath.quat_rotation_y(math.rad(self.yaw))
	local pitch = vmath.quat_rotation_x(math.rad(self.pitch))
	go.set_rotation(yaw * pitch) -- <16>
end

function init(self)
	msg.post(".", "acquire_input_focus") -- <17>
	self.yaw = -30 -- <18>
	self.pitch = 0
	rotate(self)
	go.set("#model", "model_to_projector", MODEL_OFFSET) -- <19>
end

function on_input(self, id, action)
	if id == hash("touch") then -- <20>
		if action.pressed then
			self.drag_x, self.drag_y = action.x, action.y -- <21>
		elseif action.released then
			self.drag_x = nil -- <22>
		end
	elseif id == hash("move_decal") then -- <23>
		if action.released then
			self.moving = false
			model.play_anim("#model", "Walk", go.PLAYBACK_LOOP_FORWARD) -- <24>
		elseif action.pressed then
			self.moving = true
			model.play_anim("#model", "0.Targeting Pose", go.PLAYBACK_LOOP_FORWARD) -- <25>
			place_sticker(action.x, action.y) -- <26>
		end
	elseif id == nil and action.x then -- <27>
		if self.moving then
			place_sticker(action.x, action.y) -- <26>
		elseif self.drag_x then
			self.yaw = self.yaw + (action.x - self.drag_x) * DRAG_SPEED -- <28>
			local pitch = self.pitch - (action.y - self.drag_y) * DRAG_SPEED
			self.pitch = math.max(-90, math.min(90, pitch)) -- <29>
			self.drag_x, self.drag_y = action.x, action.y -- <30>
			rotate(self)
		end
	elseif (id == hash("zoom_in") or id == hash("zoom_out")) and action.pressed then -- <31>
		local step = id == hash("zoom_in") and -0.6 or 0.6 -- <32>
		local distance = go.get_position(CAMERA_OBJECT_URL).z + step
		distance = math.max(2.4, math.min(12, distance)) -- <33>
		go.set_position(vmath.vector3(0, 0, distance), CAMERA_OBJECT_URL)
	end
end

--[[
1. Read the display width and height configured in game.project.
2. The Y axis points toward the top of the stamp, perpendicular to the surface.
3. Dragging rotates the character by this many degrees per pixel.
4. Move points down by the model component's Y offset in the collection.
5. Place the stamp at the pointer position (x, y), perpendicular to the axis of the camera looking at the model.
6. Read the perspective camera's projection matrix.
7. Normalize the screen coordinates. Both are 0 at the center. The right and top edges have a value of 1.
8. The ray points from the camera through the clicked point on screen. The projection matrix's m00 and m11 account for field of view and aspect ratio.
9. Calculate the camera distance in model units.
10. Calculate the stamp's center on the character's plane.
11. Point the stamp along the ray.
12. Include the current rotation of the character.
13. Calculate the matrix that transforms model points into positions relative to the stamp. Multiplication works from right to left.
	Rotation accounts for the character's rotation, and stamp accounts for the stamp position. The offset places the model origin below the rotation pivot.
14. Pass the matrix to the shader.
15. Apply horizontal rotation (yaw) and vertical tilt (pitch). Angles are in degrees.
16. Turn the character around its pivot.
17. Request mouse and touch events.
18. Start with the character turned and tilted by these angles in degrees.
19. Place the initial stamp on the torso.
20. If left mouse button or touch is used:
21. Save the starting position for rotation.
22. A missing starting position means the rotation has ended.
23. If right mouse button is used:
24. Resume walking when the button is released. The marked surface carries the logo.
25. Kenney includes a still pose in walk.glb.
26. Clicking also places the logo. During a drag, the stamp follows the mouse.
27. If Pointer movement is detected between pressing and releasing:
28. Horizontal dragging turns the character around Y.
29. Stop the tilt at vertical.
30. Calculate the next movement from this pointer position.
31. If scroll is used:
32. Each scroll step moves the camera closer or farther away.
33. The allowed camera distance from the character.
--]]
```

### decal.vp

```glsl
#version 140

in highp vec4 position; // <1>
in mediump vec2 texcoord0;
in mediump vec3 normal; // <2>
in mediump vec4 bone_weights; // <3>
in mediump vec4 bone_indices;
in highp vec4 animation_data;
in highp mat4 mtx_world; // <4>

uniform vs_uniforms {
    highp mat4 view_proj; // <5>
    highp mat4 model_to_projector; // <6>
};
out mediump vec2 skin_uv; // <7>
out mediump vec3 projector_position; // <8>
out mediump float facing; // <9>

#include "/builtins/materials/skinning.glsl" // <10>

void main() {
    skin_uv = texcoord0;
    projector_position = (model_to_projector * vec4(position.xyz, 1.0)).xyz; // <11>
    facing = (mat3(model_to_projector) * normal).z; // <12>

    vec4 animated_position = get_skinned_position(position); // <13>
    gl_Position = view_proj * mtx_world * animated_position; // <14>
}

/*
1. Vertex position in the rest pose, in model space.
2. The direction perpendicular to the surface.
3. Bone weights give each bone's influence on the vertex. Bone indices identify
   those bones. Animation data lets Defold find the current skeleton pose.
4. Place the model in the scene.
5. Transform points from the scene to the camera view.
6. The script sets the stamp's position and direction relative to the model.
7. Pass the model's texture coordinates to decal.fp to read the skin.
8. Pass the position relative to the stamp's center to decal.fp.
9. A value near 1 means the surface faces directly toward the stamp.
10. Defold's built-in functions animate vertices with the skeleton.
11. Calculate the logo's position on the stationary model. The value 1 includes
    translation. When the hand moves, the vertex keeps its place on the logo.
12. Rotate the surface direction and read its Z component.
13. Move the vertex with the current bone pose.
14. Draw the animated vertex at its position on screen.
*/
```

### decal.fp

```glsl
#version 140

in mediump vec2 skin_uv;
in mediump vec3 projector_position; // <1>
in mediump float facing; // <2>
uniform sampler2D skin_texture;
uniform sampler2D logo_texture;
out vec4 color;

const float LOGO_WIDTH = 0.5; // <3>

void main() {
    color = texture(skin_texture, skin_uv); // <4>
    vec3 offset = abs(projector_position);
    if (max(offset.x, offset.y) > LOGO_WIDTH * 0.5 || offset.z > 1.0 || facing < 0.15) { // <5>
        return;
    }
    vec2 uv = projector_position.xy / LOGO_WIDTH + 0.5; // <6>
    vec4 logo = texture(logo_texture, uv);
    color.rgb = logo.rgb + color.rgb * (1.0 - logo.a); // <7>
}

/*
1. The surface point's position relative to the stamp.
2. How directly the surface faces the stamp.
3. The logo's width and height in model units.
4. Start with the character's skin color at this point.
5. Keep the skin color outside the stamp or where the surface turns away.
6. Map the stamp to image coordinates from 0 to 1. Its center maps to (0.5, 0.5).
7. The logo's RGB already includes its opacity. Add the skin color in proportion
   to how much shows through the logo.
*/
```
