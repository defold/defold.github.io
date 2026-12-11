# Skeletal animation layers

How to blend two animations for 3D model - a character running and swinging hand.

[Project files](https://github.com/defold/examples/tree/master/animation/3d_animations_layers)

This example uses skeletal animation layers introduced in Defold 1.14.2 to make a mannequin run in place with its upper body in a sword guard (idle) pose.

Click, tap or press `Space` to swing the hand. The animation for the bottom part of the body should still be running.

## Setup

Example collection includes:

- `camera` game object with:
  - `camera` component that shows the character at an angle.
- `character` game object with:
  - `main` script component that starts the run animation and plays the upper-body animation on input.
  - `model` component that uses `UAL1_Standard.glb` for the mesh, skeleton and animations. Both material slots use Defold's built-in `model_skinned.material`.
- `plane` game object with:
  - `model` component for the floor under the character.
- `gui` game object with:
  - `gui` component that displays the hint.

## How It Works

We first start with `Jog_Fwd_Loop` animation for the whole character. Then we play `Sword_Idle` animation over it, starting at `spine_03` in the chest. The sword clip controls the chest, head and arms, and the lower parts of the body and both legs keep the running animation.

Note that the upper body part will inherit the tilt of the pelvis and lower spine. Starting the sword layer animation lower, e.g. at `spine_01`, makes it bend the back lower.

On input we pass the same layer handle to `model.play_anim()` to crossfade from `Sword_Idle` into `Sword_Attack`. The `Sword_Attack` animation is played once, and then its completion callback blends back to a `Sword_Idle`  pose, because a one-shot clip would otherwise hold its last pose. Both changes affect only the upper-body layer, so the run animation is continuous.

See the [model animation manual](https://defold.com/manuals/model-animation/#playing-multiple-animations) for layer weights, bone masks, playback order and more details.

## Credits

- The mannequin and animation clips come from the Universal Animation Library by Quaternius, with animation contributions by Gonzalo Furnier. [Asset pack](https://quaternius.itch.io/universal-animation-library), CC0 1.0.

## Scripts

### main.script

```lua
local function play_guard(self)
	model.play_anim("#model", "Sword_Idle", go.PLAYBACK_LOOP_FORWARD, { -- <1>
		layer = self.upper_body,
		blend_duration = 0.12,
	})
end

function init(self)
	assert(model.animation_layer, "Skeletal animation layers require Defold 1.14.2 or newer.")
	self.upper_body = model.animation_layer("upper_body", { -- <2>
		order = 1,
		bones = { "spine_03" },
	})

	model.play_anim("#model", "Jog_Fwd_Loop", go.PLAYBACK_LOOP_FORWARD) -- <3>
	play_guard(self)	--<4>
	msg.post(".", "acquire_input_focus") --<5>
end

function on_input(self, action_id, action)
	if action_id == hash("slash") and action.pressed then -- <6>
		model.play_anim("#model", "Sword_Attack", go.PLAYBACK_ONCE_FORWARD, { -- <7>
			layer = self.upper_body,
			blend_duration = 0.08,
		}, play_guard)
	end
end

function final(self)
	if self.upper_body then
		model.destroy_animation_layer(self.upper_body) -- <8>
	end
end

--[[
1. Helper function to play the `Sword_Idle` animation on the upper body with a smoothing blend duration.
2. Start at the chest so the head and arms follow the sword clips while the run controls the lower spine.
3. Start the run on the whole skeleton before applying the guard pose over it.
4. Use the helper function to play the `Sword_Idle` animation at start.
5. Acquire input focus.
6. When the player presses the mouse button, touches the screen or presses Space key:
7. Play one `Sword_Attack` animation on the same layer and call the helper function `play_guard` when it is finished.
8. Release the layer definition when the character is removed.
--]]
```
