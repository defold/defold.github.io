# GUI material constant

Animate a damage flash and highlight with GUI material constants.

[Project files](https://github.com/defold/examples/tree/master/gui/material_color)

This example shows how to interact with materials of GUI nodes.
In it, a simple highlight is animated across the box all the time.
Click or tap the box to make it flash red, as if it took damage.

## Setup

The collection contains:

- **gui**: A game object with a GUI component referencing `material_color.gui` with:
  - **box**: An untextured blue box node. Its **Material** is **tint**.
  - **hint**: A text node using the vector `example.font`.

The GUI uses `material_color.gui_script` for the code handling and a `tint.material`.
This material resource is set up for GUI rendering:

- **Tags** includes `gui`, so the default render script draws it with the GUI.
- **Vertex Program** uses the default `/builtins/materials/gui.vp` and its **view_proj** vertex constant.
- **Fragment Program** uses the custom `tint.fp`, which draws the highlight and damage flash.
- **Fragment Constants** contains two **User** constants, `highlight` and `damage_flash`, both initially `(0, 0, 0, 0)`. Their names match the constants in `tint.fp` so the script can set them.

## How It Works

A material constant lets a script pass a value to a shader. This example uses two constants to control the highlight and damage flash independently.

The GUI script uses `gui.set()` to move the highlight across the box. The shader uses that position to brighten a narrow part of the box.

When you click or tap the box, the script sets the damage flash to full strength, then fades it out. The shader uses that strength to blend the box's color toward red. You could e.g. start the flash when a character takes damage.

See the [GUI API](https://defold.com/ref/gui/#gui.set:node-property-value-options) for material constants and the [materials manual](https://defold.com/manuals/material/) for material setup.

## Scripts

### material_color.gui_script

```lua
function init(self)
	msg.post(".", "acquire_input_focus") --<1>
	self.box = gui.get_node("box") --<2>
	self.position = -0.15 --<3>
	self.flash = 0 --<4>
end

function update(self, dt)
	self.position = (self.position + 0.15 + 0.3 * dt) % 1.3 - 0.15 --<5>
	gui.set(self.box, "highlight", vmath.vector4(self.position, 0, 0, 0)) --<6>

	if self.flash > 0 then
		self.flash = math.max(0, self.flash - dt / 0.6) --<7>
		gui.set(self.box, "damage_flash", vmath.vector4(self.flash, 0, 0, 0)) --<8>
	end
end

function on_input(self, action_id, action)
	if action_id == hash("damage") and action.pressed
	and gui.pick_node(self.box, action.x, action.y) then --<9>
		self.flash = 1 --<10>
		gui.set(self.box, "damage_flash", vmath.vector4(self.flash, 0, 0, 0)) --<11>
		return true
	end
end

--[[
First, in init:
1. Receive input in this GUI script.
2. Get the box node.
3. Start the highlight just outside the left edge.
4. Start without a damage flash.

Each frame, in update:
5. Move the highlight across 30% of the box per second. Wrap after it leaves the right edge.
6. Pass the highlight position to the box's material constant.
7. Fade an active flash from 1 to 0 over 0.6 seconds.
8. Pass the fading flash strength to the material constant.

Then, on input:
9. Check for a press inside the box.
10. Start or restart the flash at full strength.
11. Set the material constant immediately so the box flashes red.
]]
```

### tint.fp

```glsl
#version 140

in mediump vec2 var_texcoord0; // <1>
in mediump vec4 var_color; // <2>

uniform mediump sampler2D texture_sampler; // <3>
uniform fs_uniforms
{
    mediump vec4 highlight; // <4>
    mediump vec4 damage_flash; // <5>
};

out vec4 out_fragColor; // <6>

void main()
{
    vec4 base = texture(texture_sampler, var_texcoord0) * var_color; // <7>
    vec3 damage_color = vec3(1.0, 0.08, 0.08) * base.a; // <8>
    vec3 color = mix(base.rgb, damage_color, damage_flash.x); // <9>
    float distance_to_highlight = abs(var_texcoord0.x - highlight.x); // <10>
    float shine = 1.0 - smoothstep(0.0, 0.15, distance_to_highlight); // <11>
    out_fragColor = vec4(mix(color, vec3(base.a), shine * 0.7), base.a); // <12>
}

/*
1. Receive the texture coordinates for this pixel.
2. Receive the node's premultiplied color.
3. Receive the node's texture, or white for an untextured box.
4. Receive the highlight position in the constant's x component.
5. Receive the damage flash strength in the constant's x component.
6. Declare the color written for this pixel.
7. Combine the texture and node color.
8. Set the red flash color and premultiply it by the pixel's alpha.
9. Blend between the base color and red using the flash strength.
10. Find this pixel's horizontal distance from the highlight.
11. Fade the shine to zero at a distance of 0.15.
12. Brighten the color near the highlight and keep the original alpha.
*/
```
