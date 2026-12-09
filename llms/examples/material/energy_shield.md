# Interactive Energy Shield with dissolve

Render a procedural semi-transparent energy shield with animated impacts and a dissolve effect.

[Project files](https://github.com/defold/examples/tree/master/material/energy_shield)

This example shows how to draw a glowing energy shield on a sphere and make a ripple spread from the spot where you hit it.
Try hitting one side of the shield with mouse or touch several times. The rings will bend around the shell and the blue glow will turn red indicating the shield has taken more damage.

It also shows how to apply the dissolve effect to toggle the shield on and off.
Press `Space` to hide the shell - the shell will dissolve and vanish, and clicking it again will bring the shiled back.

| Action | Mouse and keyboard | Touch |
| --- | --- | --- |
| Hit the shield | Click the `left mouse button` on the sphere. | Tap over the sphere. |
| Hide or reveal the shield | Press `Space`. | - |

## Setup

Example collection includes:

- `shield` game object with:
  - `controller` script component that runs `energy_shield.script`, sends hits to the material and animates the shield’s life and visibility.
  - `model` component that draws Defold’s built-in sphere with `shield.material`.
  - `collisionobject` component with a static sphere in the `shield` collision group. Its center and radius match the visible shell so the script can find the point you touched.
- `camera` game object with:
  - `camera` component that provides the fixed perspective view used to draw the scene and aim the pointer ray.
- `core` game object with:
  - `model` component that draws the rotating Defold logo inside the shield.
- `floor` game object with:
  - `model` component that draws a flattened cube below the shield.
- `lighting` game object with:
  - ambient light `fill` for general ambient light
  - point light `key` that lights the scene from above, in front and to the left.

Select `shield.material` to see how the script and shaders connect:

- **Vertex Space** is **Local**. The shader uses positions on the sphere to place the grid and rings.
- The **shield** tag lets the render script draw the shell after the solid objects.
- The **shield_state** vertex attribute stores the reveal amount in X and remaining life in Y. Try changing **shield_color** or **damage_color** to set the colors at full and empty life.
- The **hits** fragment constant has six slots. Each stores the contact point in XYZ and its start time in seconds in W. In **hit_settings**, X changes the ring speed and Y changes its width.

The core and floor share the built-in `model_lit.material`. Set the **tex0** texture slot on both models to `pixel_blue.png`.

In `game.project`, **Bootstrap → Render** points to `energy_shield.render`, which selects `energy_shield.render_script`. The script groups objects by material tag using render predicates. The `model` tag selects the core and floor. The `shield` tag selects the shell. [Defold render manual](https://defold.com/manuals/render/#render-predicates)

## How It Works

The shield is a single sphere. Its shader brightens the surface where you see it edge-on, giving the sphere a glowing outline. This is called the Fresnel rim.

Additional grid of hexagons and two moving noise patterns add lines and drifting patches of light to its surface.

### Drawing the glow

The glow needs to brighten the scene behind it while keeping the logo visible. The custom render script lets the example change how Defold combines colors just for the shell. Each frame it draws the scene in two steps.

1. Draw the core and floor first. They write their colors to the screen and record how close their surfaces are to the camera in the depth buffer.
2. Draw the shell with additive blending. The GPU adds the shell’s color to the scene color already on screen. Bright parts like the rim and ripples add light. Dark parts add very little, so you can still see the logo. The shell checks the saved depth so a solid object in front can hide it, and leaves that depth intact.

The script draws only the front faces of the sphere so the grid on the far side stays hidden.

### Hits

When you release a click or tap, Lua casts a ray from the camera through that screen position. If the ray hits the sphere, the script converts the hit point into the local coordinates that the shader uses. The script saves each hit in the next of six slots. If a seventh hit arrives before the first ring fades, it replaces that ring. The shader adds the active rings to the shell color, so the renderer draws the shield mesh once per frame.

Imagine tapping the top of a globe. At first only the spot under your finger lights up. A moment later, all points a little farther down the globe light up together, forming a ring. In `shield.fp`, the shader measures that distance as an angle around the center of the sphere. As the hit gets older, the shader lights up a larger ring and fades it out.

Each hit lowers the shield’s life. In `shield.vp`, life sets the color of the whole shell, from red-orange when damaged to blue at full life. Life eases back to full over seven seconds after the last hit.

### Dissolve

Pressing `Space` animates a separate value, the reveal amount. During that transition, `shield.fp` samples a noise pattern so different patches disappear at different times. Their edges glow as the shield dissolves.

## Credits

The shaders are inspired by Christian Oritz’s [Creating an Interactive Sci-Fi Shield with React Three Fiber](https://pmnd.rs/blog/creating-flow-shield/).

## Scripts

### energy_shield.script

```lua
local MAX_HITS = 6 -- <1>
local HIT_DAMAGE = 0.12 -- <2>
local LOGO_ROTATION_SPEED = math.rad(40) -- <3>

local SHIELD_GROUPS = { hash("shield") } -- <4>

local SHIELD_MODEL = "#model"	--<5>
local SHIELD_GO = "/shield"
local CAMERA = "/camera#camera"
local CORE_GO = "/core"

local SHIELD_STATE = "shield_state" -- <6>
local SHIELD_REVEAL = "shield_state.x"
local SHIELD_LIFE = "shield_state.y"
local SHIELD_DISSOLVE_VARIANT = "shield_state.z"

local SPHERE_NODE_INVERSE = vmath.quat_rotation_x(math.rad(-90)) -- <7>

local function set_shield_visible(self, visible)
	self.shield_visible = visible -- <8>

	local shield_state = go.get(SHIELD_MODEL, SHIELD_STATE)

	if visible and shield_state.x <= 0.001 then -- <9>
		local next_variant = (shield_state.z + 0.6180339) % 1 -- <10>
		go.set(SHIELD_MODEL, SHIELD_DISSOLVE_VARIANT, next_variant)
	end

	go.cancel_animations(SHIELD_MODEL, SHIELD_REVEAL) -- <11>
	go.animate( -- <12>
		SHIELD_MODEL,
		SHIELD_REVEAL,
		go.PLAYBACK_ONCE_FORWARD,
		visible and 1 or 0,
		visible and go.EASING_OUTQUAD or go.EASING_INQUAD,
		visible and 1.6 or 0.9
	)
end

local function hit_shield(self, screen_x, screen_y)
	local camera_url = msg.url(CAMERA)
	local ray_from = camera.screen_xy_to_world(screen_x, screen_y, camera_url) -- <13>
	local ray_to = camera.screen_to_world(vmath.vector3(screen_x, screen_y, camera.get_far_z(camera_url)), camera_url) -- <14>
	local hit = physics.raycast(ray_from, ray_to, SHIELD_GROUPS) -- <15>
	if not hit then return end -- <16>

	local local_hit = go.world_to_local_position(hit.position, SHIELD_GO) -- <17>
	local_hit = vmath.rotate(SPHERE_NODE_INVERSE, local_hit) -- <18>

	self.hit_slot = self.hit_slot % MAX_HITS + 1 -- <19>
	local ripple = vmath.vector4(local_hit.x, local_hit.y, local_hit.z, self.elapsed) -- <20>
	go.set(SHIELD_MODEL, "hits", ripple, { index = self.hit_slot }) -- <21>

	local life = math.max(0, go.get(SHIELD_MODEL, SHIELD_LIFE) - HIT_DAMAGE) -- <22>
	go.set(SHIELD_MODEL, SHIELD_LIFE, life) -- <23>
	go.animate(SHIELD_MODEL, SHIELD_LIFE, go.PLAYBACK_ONCE_FORWARD, 1, go.EASING_INOUTSINE, 7) -- <24>
end

function init(self)
	msg.post(".", "acquire_input_focus") -- <25>

	self.elapsed = 0 -- <26>
	self.logo_start_rotation = go.get_rotation(CORE_GO) -- <27>
	self.hit_slot = 0 -- <28>

	go.set(SHIELD_MODEL, SHIELD_REVEAL, 0) -- <29>
	set_shield_visible(self, true)
end

function update(self, dt)
	self.elapsed = self.elapsed + dt -- <30>

	local spin = vmath.quat_rotation_y(self.elapsed * LOGO_ROTATION_SPEED) -- <31>
	go.set_rotation(self.logo_start_rotation * spin, CORE_GO)
end

local POINTER = hash("hit") -- <32>
local TOGGLE_SHIELD = hash("energy_shield_toggle")

function on_input(self, action_id, action)
	if action_id == POINTER and action.released and self.shield_visible then -- <33>
		hit_shield(self, action.screen_x, action.screen_y)
	elseif action_id == TOGGLE_SHIELD and action.pressed then -- <34>
		set_shield_visible(self, not self.shield_visible)
	end
end

--[[
Settings and material properties
1. Maximum ripples that appear on hit. This must be the same as MAX_HITS in shield.fp.
2. Life ranges from 0 to 1. When you hit the shield a small amount of health is removed.
3. Speed of the rotation animation of the logo model in degrees per second.
4. Constant for the shield group - we only test collision objects in the shield group when looking for a raycast hit.
5. Constants with URL addresses.

6. We have for variables needed for shield shader, so we put them in a vector4. These property names help access given vector places. X is for revealing the shell, Y sets its life color, and Z selects a different dissolve pattern.
7. The built-in sphere mesh is turned 90 degrees around X inside its model, so we need the opposite turn to align physics hits with the shader’s mesh coordinates.

set_shield_visible helper function:
8. Remember the target visibility so we can hit the shield only while it is visible.
9. Choose a different noise pattern only when showing an almost fully hidden shield. This keeps the pattern steady even if you reverse the effect halfway through.
10. Advance the noise offset and wrap it into the range from 0 up to 1. Sending it to Z changes where the next patches appear.
11. Stop the previous reveal animation at its current value.
12. Animate X to 1 to reveal the shell over 1.6 seconds, or to 0 to dissolve it over 0.9 seconds.

hit_shield helper function:
13. Find the point under the pointer on the camera’s near plane. This is the start of the ray in world coordinates.
14. Use the same screen pixel at the far plane to find the other end. The line between these points runs through the scene under the pointer.
15. Find the nearest point where that ray crosses the shield collider.
16. Stop here if the pointer missed the sphere.
17. Convert the world-space contact point to the shield game object’s coordinates. This accounts for its position, rotation and scale.
18. Undo the mesh’s own turn so the shader draws the ring on the side you touched.
19. Cycle through slots 1 to 6. When all six have been used, overwrite the oldest hit.
20. Pack the mesh-local contact point into XYZ and the start time in seconds into W.
21. Send the hit to its slot in the shader. The other five slots keep their values.
22. Read life from the model while it is recovering. Subtract damage from that current value and clamp the result at zero.
23. Apply the lower life immediately. On hit, the shell shifts toward its damage color.
24. Recover life back to full over time. Another hit will interrupt this recovery.

init:
25. Request input focus so the controller receives mouse, touch and keyboard events.
26. Start the clock used to time hits and spin the logo.
27. Save the tilt set on the core in the collection so it can spin around its own tilted axis.
28. Start at zero, so the first release action will write to slot 1.
29. Start fully hidden and begin the reveal immediately.

update:
30. Add the seconds since the previous frame to the clock used for hit timestamps and the logo’s rotation.
31. Multiply elapsed seconds by the rotation speed to get the angle. Combine that Y rotation with the core’s original tilt.

on_input:
32. Pre-hash the action ids. These hashes match the input bindings for a click or tap on the shield and for the Space key.
33. Cast the ray through the release position of the left mouse button or finger, wherever the press began.
34. Toggle once when Space is pressed. Pass the opposite visibility to start the reveal or dissolve.
]]
```

### shield.vp

```glsl
#version 140

in highp vec4 position;
in mediump vec3 normal;
in highp mat4 mtx_world;
in mediump mat4 mtx_normal;

in mediump vec4 shield_color; // <1>
in mediump vec4 damage_color;
in mediump vec4 shield_state;

uniform shield_vp
{
    highp mat4 mtx_view;
    highp mat4 mtx_proj;
};

out highp vec3 var_local_position;
out highp vec3 var_view_position;
out mediump vec3 var_view_normal;
out mediump vec3 var_color;
out mediump vec2 var_dissolve;

void main()
{
    vec4 world_position = mtx_world * vec4(position.xyz, 1.0); // <2>
    vec4 view_position = mtx_view * world_position;

    var_local_position = position.xyz; // <3>
    var_view_position = view_position.xyz;

    var_view_normal = normalize((mtx_normal * vec4(normal, 0.0)).xyz); // <4>
    var_color = mix(damage_color.rgb, shield_color.rgb, clamp(shield_state.y, 0.0, 1.0)); // <5>
    var_dissolve = shield_state.xz; // <6>

    gl_Position = mtx_proj * view_position; // <7>
}

/*
1. Read the healthy color, damaged color and current state for this shield instance.
2. Place the sphere in the scene, then express its position relative to the camera.
3. Use the original sphere coordinates to keep the grid and rings attached to its surface.
4. Transform the surface normal into camera space for the glowing rim.
5. Use life to mix the damaged and healthy colors. Every point on the shell uses this same color.
6. Pass the reveal amount and pattern offset to the fragment shader.
7. Project the sphere onto the screen.
*/
```

### shield.fp

```glsl
#version 140

#define MAX_HITS 6
#define PI 3.14159265

in highp vec3 var_local_position;
in highp vec3 var_view_position;
in mediump vec3 var_view_normal;
in mediump vec3 var_color;
in mediump vec2 var_dissolve; // <1>

out mediump vec4 out_fragColor;

uniform shield_constants
{
    highp vec4 time;
    mediump vec4 fresnel_settings; // <2>
    mediump vec4 hex_settings; // <3>
    mediump vec4 flow_settings; // <4>
    mediump vec4 dissolve_settings; // <5>
    mediump vec4 hit_settings; // <6>
    highp vec4 hits[MAX_HITS]; // <7>
};

// These defines are here only to make it easier to read and decode the meaning of the values in the vectors:
#define TIME_SECONDS (time.x)

#define DISSOLVE_REVEAL (var_dissolve.x)
#define DISSOLVE_PATTERN_OFFSET (var_dissolve.y)

#define FRESNEL_POWER (fresnel_settings.x)
#define FRESNEL_BRIGHTNESS (fresnel_settings.y)

#define HEX_SCALE (hex_settings.x)
#define HEX_BRIGHTNESS (hex_settings.y)
#define HEX_LINE_WIDTH (hex_settings.z)
#define HEX_FLICKER_STRENGTH (hex_settings.w)

#define FLOW_SCALE (flow_settings.x)
#define FLOW_SPEED (flow_settings.y)
#define FLOW_BRIGHTNESS (flow_settings.z)

#define DISSOLVE_SCALE (dissolve_settings.x)
#define DISSOLVE_EDGE_WIDTH (dissolve_settings.y)
#define DISSOLVE_EDGE_BRIGHTNESS (dissolve_settings.z)

#define RIPPLE_SPEED (hit_settings.x)
#define RIPPLE_WIDTH (hit_settings.y)
#define RIPPLE_LIFETIME (hit_settings.z)
#define RIPPLE_DISTORTION (hit_settings.w)

float hash_corner(vec3 corner) // <8>
{
    corner = fract(corner * 0.1031);
    corner += dot(corner, corner.yzx + 33.33);
    return fract((corner.x + corner.y) * corner.z);
}

float value_noise(vec3 sample_position) // <9>
{
    vec3 cell_origin = floor(sample_position);
    vec3 cell_fraction = fract(sample_position);
    vec3 blend_weight = cell_fraction * cell_fraction * (3.0 - 2.0 * cell_fraction);

    float near_lower = mix(hash_corner(cell_origin), hash_corner(cell_origin + vec3(1.0, 0.0, 0.0)), blend_weight.x);
    float near_upper = mix(hash_corner(cell_origin + vec3(0.0, 1.0, 0.0)), hash_corner(cell_origin + vec3(1.0, 1.0, 0.0)), blend_weight.x);
    float far_lower = mix(hash_corner(cell_origin + vec3(0.0, 0.0, 1.0)), hash_corner(cell_origin + vec3(1.0, 0.0, 1.0)), blend_weight.x);
    float far_upper = mix(hash_corner(cell_origin + vec3(0.0, 1.0, 1.0)), hash_corner(cell_origin + vec3(1.0, 1.0, 1.0)), blend_weight.x);

    return mix(mix(near_lower, near_upper, blend_weight.y), mix(far_lower, far_upper, blend_weight.y), blend_weight.z);
}

float hash_cell_id(vec2 cell_id)
{
    return fract(sin(dot(cell_id, vec2(127.1, 311.7))) * 43758.5453);
}

float hex_pattern(vec2 uv, out vec2 cell_id)
{
    const vec2 repeat_size = vec2(1.0, 1.7320508); // <10>
    vec2 grid_position = uv * HEX_SCALE;
    vec4 grid_centres = floor(vec4(grid_position, grid_position - vec2(0.5, 1.0)) / repeat_size.xyxy) + 0.5;
    vec4 centre_offsets = vec4(
        grid_position - grid_centres.xy * repeat_size,
        grid_position - (grid_centres.zw + 0.5) * repeat_size
    );

    bool use_first = dot(centre_offsets.xy, centre_offsets.xy) < dot(centre_offsets.zw, centre_offsets.zw); // <11>
    vec2 offset_from_centre = use_first ? centre_offsets.xy : centre_offsets.zw;
    cell_id = use_first ? grid_centres.xy : grid_centres.zw + 0.5;

    offset_from_centre = abs(offset_from_centre);
    float distance_from_centre = max(dot(offset_from_centre, repeat_size * 0.5), offset_from_centre.x);
    return smoothstep(0.5 - HEX_LINE_WIDTH, 0.5, distance_from_centre); // <12>
}

float cell_flicker(vec2 cell_id)
{
    float random_value = hash_cell_id(cell_id); // <13>
    float phase = random_value * PI * 2.0;
    float speed = 0.5 + random_value * 1.5;
    return smoothstep(0.6, 1.0, sin(TIME_SECONDS * 0.6 * speed + phase));
}

float hex_layer(vec3 local_position, out float flicker)
{
    vec3 axis_weights = abs(normalize(local_position));
    vec2 face_uv;

    if (axis_weights.x >= axis_weights.y && axis_weights.x >= axis_weights.z) { // <14>
        face_uv = local_position.yz;
    } else if (axis_weights.y >= axis_weights.z) {
        face_uv = local_position.xz;
    } else {
        face_uv = local_position.xy;
    }

    float dominance = max(axis_weights.x, max(axis_weights.y, axis_weights.z));
    float hex_fade = smoothstep(0.65, 0.85, dominance); // <15>

    vec2 cell_id;
    float hex_lines = hex_pattern(face_uv, cell_id);
    flicker = cell_flicker(cell_id) * hex_fade;
    return hex_lines * hex_fade;
}

float fresnel_effect(vec3 view_normal, vec3 view_direction)
{
    float facing = max(dot(normalize(view_normal), view_direction), 0.0); // <16>
    return pow(1.0 - facing, FRESNEL_POWER) * FRESNEL_BRIGHTNESS;
}

float flow_noise(vec3 local_position)
{
    float flow_time = TIME_SECONDS * FLOW_SPEED;

    vec3 broad_offset = vec3(flow_time, flow_time * 0.61, -flow_time * 0.37); // <17>
    vec3 fine_offset = vec3(-flow_time * 0.43, flow_time * 0.83, flow_time * 0.29);
    float broad_noise = value_noise(local_position * FLOW_SCALE + broad_offset);
    float fine_noise = value_noise(local_position * FLOW_SCALE * 2.07 + fine_offset);
    float combined_noise = broad_noise * 0.6 + fine_noise * 0.4;

    return smoothstep(0.42, 0.78, combined_noise); // <18>
}

float dissolve_layer(vec3 local_position, out float bright_edge)
{
    float reveal = DISSOLVE_REVEAL;
    bright_edge = 0.0;
    if (reveal <= 0.0 || reveal >= 1.0) return reveal; // <19>

    vec3 variant_offset = DISSOLVE_PATTERN_OFFSET * vec3(13.7, 29.3, 47.1); // <20>
    float dissolve_noise = value_noise(
        local_position * DISSOLVE_SCALE
        + vec3(7.1, 2.3, 5.7)
        + variant_offset
    );
    float edge_width = max(DISSOLVE_EDGE_WIDTH, 0.001);
    float threshold = mix(-edge_width, 1.0 + 1.5 * edge_width, reveal); // <21>

    bright_edge = 1.0 - smoothstep(0.0, edge_width * 1.5, abs(dissolve_noise - threshold)); // <22>
    return smoothstep(0.0, edge_width, threshold - dissolve_noise);
}

float ripple_noise(vec3 surface_direction, float hit_age)
{
    return sin(dot(surface_direction, vec3(13.0, 17.0, 11.0)) + hit_age * 5.0) * RIPPLE_DISTORTION; // <23>
}

float hit_ripples(vec3 local_position)
{
    vec3 surface_direction = normalize(local_position);
    float combined_glow = 0.0;

    for (int slot = 0; slot < MAX_HITS; ++slot) {
        highp vec4 hit_data = hits[slot];
        highp vec3 contact_point = hit_data.xyz;
        highp float start_time = hit_data.w;
        highp float hit_age = TIME_SECONDS - start_time; // <24>

        if (contact_point != vec3(0.0) && hit_age >= 0.0 && hit_age < RIPPLE_LIFETIME) {
            vec3 hit_direction = normalize(contact_point);
            float angle_from_hit = acos(clamp(dot(surface_direction, hit_direction), -1.0, 1.0)); // <25>
            float ring_radius = hit_age * RIPPLE_SPEED; // <26>
            float distance_to_ring = abs(angle_from_hit + ripple_noise(surface_direction, hit_age) - ring_radius);
            float ring_glow = 1.0 - smoothstep(0.0, RIPPLE_WIDTH, distance_to_ring);

            float contact_glow = 1.0 - smoothstep(0.0, 0.2, angle_from_hit); // <27>
            contact_glow *= 1.0 - smoothstep(0.0, 0.28, hit_age);

            float lifetime_fade = 1.0 - smoothstep(RIPPLE_LIFETIME * 0.55, RIPPLE_LIFETIME, hit_age); // <28>
            float radial_fade = 1.0 - smoothstep(PI * 0.72, PI, ring_radius);
            combined_glow += ring_glow * lifetime_fade * radial_fade + contact_glow * 1.35;
        }
    }

    return combined_glow;
}

void main()
{
    float dissolve_edge;
    float dissolve_mask = dissolve_layer(var_local_position, dissolve_edge);
    if (dissolve_mask < 0.005) { // <29>
        discard;
    }

    vec3 view_direction = normalize(-var_view_position); // <30>

    float fresnel = fresnel_effect(var_view_normal, view_direction);
    float flicker;
    float hex = hex_layer(var_local_position, flicker);
    float flow = flow_noise(var_local_position);
    float impacts = hit_ripples(var_local_position);

    float hex_visibility = 0.3 + clamp(fresnel, 0.0, 1.0) * 0.7;

    float base_energy = 0.035;
    float emission = base_energy // <31>
        + fresnel
        + hex * HEX_BRIGHTNESS * hex_visibility
        + flicker * HEX_FLICKER_STRENGTH
        + flow * FLOW_BRIGHTNESS
        + impacts * 1.8
        + dissolve_edge * DISSOLVE_EDGE_BRIGHTNESS;

    vec3 color = var_color * emission * dissolve_mask; // <32>
    out_fragColor = vec4(color, clamp(emission * 0.5, 0.0, 1.0)); // <33>
}

/*
1. The vertex shader passes the reveal amount in X and the dissolve pattern offset in Y.
2. Rim power and brightness.
3. Grid scale, brightness, line width and flicker strength.
4. Current scale, speed and brightness.
5. Dissolve scale, edge width and edge brightness.
6. Ring speed, width, lifetime in seconds and distortion.
7. XYZ stores the contact point on the sphere and W stores the start time. An unused slot has zero XYZ, the center of the sphere.
8. Give a repeatable noise value to each grid corner.
9. Blend the values of eight neighboring corners so the noise changes smoothly through space.
10. Two offset grids supply the possible centers of the hexagons.
11. Choose the nearest cell center so each point belongs to one hexagon.
12. Brighten the line when the point approaches the edge of its cell.
13. Give each cell its own pulse speed and phase.
14. Project the grid onto YZ, XZ or XY according to which axis points most directly out of the sphere here.
15. Soften the grid where the shader switches planes to hide the seam.
16. Fresnel effect. A surface that faces the camera gives a value near 1. Subtracting it from 1 makes the silhouette brighter.
17. Move two noise patterns in different directions to make broad and fine currents.
18. Increase contrast between bright currents and quiet patches.
19. A fully hidden or fully visible shield has no dissolve edge. Return its visibility before sampling the noise.
20. Shift the noise sample when Lua selects a new dissolve pattern.
21. Move a cutoff through the noise when the shield appears or disappears.
22. Light the narrow band where the surface is appearing.
23. Distort the ring slightly over time.
24. Subtract the start time from the current time to get the ring’s age in seconds. Skip empty slots and expired rings.
25. Measure the angle from the hit to this pixel around the sphere’s center.
26. Increase the ring radius with time. Points at this angular distance from the hit form the bright band.
27. Flash at the contact point.
28. Fade each wave with time and distance traveled.
29. Skip the parts of the shell that are still hidden.
30. In camera space the eye is at the origin. Point back toward it to calculate the rim.
31. Add the brightness of the rim, grid, currents, impacts and dissolve edge.
32. Scale the life color from the vertex shader by the glow and visibility at this pixel.
33. The render script adds this RGB value to the color already on screen.
*/
```

### energy_shield.render_script

```
function init(self)
	self.model = render.predicate({ "model" }) -- <1>
	self.shield = render.predicate({ "shield" })
	local background = vmath.vector4(
		sys.get_config_number("render.clear_color_red"),
		sys.get_config_number("render.clear_color_green"),
		sys.get_config_number("render.clear_color_blue"), 1)
	self.clear_buffers = {
		[graphics.BUFFER_TYPE_COLOR0_BIT] = background,
		[graphics.BUFFER_TYPE_DEPTH_BIT] = 1,
	}
end

function update(self)
	local width, height = render.get_window_width(), render.get_window_height()
	if width == 0 or height == 0 then return end
	render.set_viewport(0, 0, width, height)
	render.set_depth_mask(true)
	render.clear(self.clear_buffers) -- <2>
	local scene_camera = camera.get_cameras()[1] -- <3>
	if not scene_camera then return end
	render.set_camera(scene_camera, { use_frustum = true })

	render.enable_state(graphics.STATE_DEPTH_TEST)
	render.enable_state(graphics.STATE_CULL_FACE)
	render.set_cull_face(graphics.FACE_TYPE_BACK) -- <4>
	render.draw(self.model) -- <5>

	render.set_depth_mask(false) -- <6>
	render.enable_state(graphics.STATE_BLEND)
	render.set_blend_func(graphics.BLEND_FACTOR_ONE, graphics.BLEND_FACTOR_ONE) -- <7>
	render.draw(self.shield)
	render.disable_state(graphics.STATE_BLEND)
	render.set_depth_mask(true)
end

--[[
1. Select the materials for the solid models and the glowing shield separately.
2. Clear the previous frame’s colors and depths before drawing the scene.
3. Use the same perspective camera for the scene and the pointer ray.
4. Draw front faces so the far side of the shell cannot double the hex grid.
5. The logo and floor write their colors and depths first.
6. Test the shield against those depths while keeping the stored depths intact.
7. Add the shield’s RGB to the existing scene color. Dark areas let the core show through.
]]
```
