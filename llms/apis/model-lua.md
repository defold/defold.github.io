# Model

**Namespace:** `model`
**Language:** Lua
**Type:** Defold Lua
**File:** `model_ddf.proto`
**Source:** `engine/gamesys/proto/gamesys/model_ddf.proto`

Model API documentation

## API

### animation
*Type:* PROPERTY
The current animation set on the component. The type of the property is hash.
Pass { key = hash("layer_name") } in the go.get
options to address a layer on this model. Omit the key to address base playback.
The name remains usable while the model retains the layer, even after its handle is destroyed.
This property is read-only; use model.play_anim to change the animation.

**Examples**

How to read the current animation from a model component:
```
function init(self)
  -- Get the current animation on component "model"
  local animation = go.get("#model", "animation")
  if animation == hash("run_left") then
    -- Running left. Do something...
  end
end

```

### cursor
*Type:* PROPERTY
The normalized animation cursor. The type of the property is number.
Pass { key = hash("layer_name") } in the go.get
options to address a layer on this model. Omit the key to address base playback.
The name remains usable while the model retains the layer, even after its handle is destroyed.
 Please note that model events may not fire as expected when the cursor is manipulated directly.
go.set accepts the same selector. Changes affect only this model's layer playback.

**Examples**

How to read and change a layer's cursor by name:
```
local cursor = go.get("#model", "cursor", { key = hash("upper_body") })
go.set("#model", "cursor", cursor, { key = hash("upper_body") })

```

How to get the normalized cursor value:
```
function init(self)
  -- Get the cursor value on component "model"
  cursor = go.get("#model", "cursor")
end

```

How to animate the cursor from 0.0 to 1.0 using linear easing for 2.0 seconds:
```
function init(self)
  -- Get the current value on component "model"
  go.set("#model", "cursor", 0.0)
  -- Animate the cursor value
  go.animate("#model", "cursor", go.PLAYBACK_LOOP_FORWARD, 1.0, go.EASING_LINEAR, 2)
end

```

### model.aabb
*Type:* STRUCT
Axis-aligned bounding box

**Members**

- `min` (vector3) - minimum local-space bounds
- `max` (vector3) - maximum local-space bounds

### model.animation_layer
*Type:* FUNCTION
Creates an immutable layer definition, independent of any model component.
Reuse the returned handle in the layer property of model.play_anim.
Each model keeps its own playback cursor, crossfade and completion callback.
Release the definition with model.destroy_animation_layer when it is no longer
needed. Storing or discarding the numeric handle does not affect its lifetime.
Destroying a handle prevents reuse but leaves existing playback undisturbed.
The base animation is evaluated first, followed by layers in increasing order.
Layers override the pose beneath them with their weight; weights are not normalized.
Masks select local bone transforms, including descendants of each listed bone.
Bones still inherit movement from their parents. Missing animation channels use
the skeleton's rest transforms. Additional layers only affect skeletal animation.

**Parameters**

- `name` (string | hash) - non-empty layer name
- `options` (model.animation_layer_options) - layer configuration, copied at creation

**Returns**

- `layer_id` (number) - opaque layer handle

**Examples**

```
local upper_body = model.animation_layer("upper_body", {
    order = 1, weight = 0.8, bones = { "spine" }
})
function init(self)
    model.play_anim("#model", "run", go.PLAYBACK_LOOP_FORWARD)
    model.play_anim("#model", "wave", go.PLAYBACK_ONCE_FORWARD, { layer = upper_body })
end

```

### model.animation_layer_options
*Type:* STRUCT
Model animation layer options

**Members**

- `order` (integer) - positive evaluation order; names and orders must be unique among layers on a model
- `weight?` (number) - influence in [0, 1], defaults to 1; a zero-weight layer still advances and completes
- `bones?` ((string|hash)[]) - bone names whose subtrees are selected; omit or pass an empty array to select all bones; names must exist on each target model

### model.cancel
*Type:* FUNCTION
Without a layer, cancels all animation, freezes the base pose and releases
additional layers, without invoking their completion callbacks.
With a layer, removes only that layer from this model. Its contribution disappears
on the next pose update, revealing the base and remaining layers. Their playback
is unaffected. The cancelled layer's completion callback is not invoked.
Cancelling a layer that is not attached to the model has no effect.
The handle remains reusable and other models using it are unaffected.

**Parameters**

- `url` (string | hash | url) - the model for which to cancel the animation
- `options` (model.cancel_options) (optional) - optional cancellation properties

**Examples**

```
model.cancel("#model", { layer = upper_body })

```

### model.cancel_options
*Type:* STRUCT
Model animation cancellation options

**Members**

- `layer?` (number) - handle returned by <a href="/ref/model#model.animation_layer">model.animation_layer</a>; omit to cancel all animation

### model.destroy_animation_layer
*Type:* FUNCTION
Invalidates a handle returned by model.animation_layer. Further use of the
handle, including another destroy, raises an error. Existing animations continue
and keep the definition alive until cancelled or their model is destroyed/reloaded.
Once-mode animations retain their final pose. Cancel individual layers before
destroying their handle if their contribution should be removed immediately.
Remaining definitions are released when the script context is finalized.

**Parameters**

- `layer_id` (number) - opaque animation layer handle

### model.get_aabb
*Type:* FUNCTION
Get AABB of the whole model in local coordinate space.

**Parameters**

- `url` (string | hash | url) - the model

**Returns**

- `aabb` (model.aabb) - model bounds; an empty model returns zero vectors

**Examples**

```
model.get_aabb("#model") -> { min = vmath.vector3(-2.5, -3.0, 0), max = vmath.vector3(1.5, 5.5, 0) }
model.get_aabb("#empty") -> { min = vmath.vector3(0, 0, 0), max = vmath.vector3(0, 0, 0) }

```

### model.get_blend_weights
*Type:* FUNCTION
Returns a table of numbers with one entry per morph target on the first mesh of the model that has morph targets.
Values reflect the rig state at call time (after animation, and any active script override from model.set_blend_weights).

**Parameters**

- `url` (string | hash | url) - the model component

**Returns**

- `weights` (number[]) - array of weight values, or empty table if the model has no morph targets

**Examples**

```
local w = model.get_blend_weights("#model")
for i = 1, #w do
  print(i, w[i])
end
-- change the data in the table and then set the weights again
w[1] = 0.75
w[2] = 0.25
model.set_blend_weights("#model", w)

```

### model.get_go
*Type:* FUNCTION
Gets the id of the game object that corresponds to a model skeleton bone.
The returned game object can be used for parenting and transform queries.
This function has complexity O(n), where n is the number of bones in the model skeleton.
Game objects corresponding to a model skeleton bone can not be individually deleted.

**Parameters**

- `url` (string | hash | url) - the model to query
- `bone_id` (string | hash) - id of the corresponding bone

**Returns**

- `id` (hash) - id of the game object

**Examples**

The following examples assumes that the model component has id "model".
How to parent the game object of the calling script to the "right_hand" bone of the model in a player game object:
```
function init(self)
    local parent = model.get_go("player#model", "right_hand")
    msg.post(".", "set_parent", {parent_id = parent})
end

```

### model.get_mesh_aabb
*Type:* FUNCTION
Get AABB of all meshes.

**Parameters**

- `url` (string | hash | url) - the model

**Returns**

- `aabb` (table<hash, model.aabb>) - mesh bounds keyed by mesh identifier

**Examples**

```
model.get_mesh_aabb("#model") -> { hash("Sword") = { min = vmath.vector3(-0.5, -0.5, 0), max = vmath.vector3(0.5, 0.5, 0) }, hash("Shield") = { min = vmath.vector3(-0.5, -0.5, -0.5), max = vmath.vector3(0.5, 0.5, 0.5) } }

```

### model.get_mesh_enabled
*Type:* FUNCTION
Get the enabled state of a mesh

**Parameters**

- `url` (string | hash | url) - the model
- `mesh_id` (string | hash | url) - the id of the mesh

**Returns**

- `enabled` (boolean) - true if the mesh is visible, false otherwise

**Examples**

```
function init(self)
    if model.get_mesh_enabled("#model", "Sword") then
       -- set properties specific for the sword
       self.weapon_properties = game.data.weapons["Sword"]
    end
end

```

### model.play_anim
*Type:* FUNCTION
Plays an animation on a model component with specified playback
mode and parameters.
With play_properties.layer, only playback on that layer is replaced. Other
layers and base playback continue independently. blend_duration crossfades
within the selected layer, or fades its influence in on first use. Once-mode
animations hold their final pose until replaced or cancelled. Layered completion
callbacks and messages include the layer name hash in message.layer.
Base playback omits this field. Callback arguments are unchanged.
An optional completion callback function can be provided that will be called when
the animation has completed playing. If no function is provided,
a model_animation_done message is sent to the script that started the animation.
 The callback is not called (or message sent) if the animation is
cancelled with model.cancel. The callback is called (or message sent) only for
animations that play with the following playback modes:

go.PLAYBACK_ONCE_FORWARD
go.PLAYBACK_ONCE_BACKWARD
go.PLAYBACK_ONCE_PINGPONG

**Parameters**

- `url` (string | hash | url) - the model for which to play the animation
- `anim_id` (string | hash) - id of the animation to play
- `playback` (go.PLAYBACK) - playback mode of the animation
- `play_properties` (model.play_properties) (optional) - optional playback properties
- `complete_function` (fun(self:script_instance, message_id:hash, message:message.model.model_animation_done, sender:url)) (optional) - function to call when the animation has completed.
<dl>
<dt class="api-lua-v2-type-definition"><code>self:<a href="../builtins-lua/#script_instance">script_instance</a></code></dt>
<dd>The current script instance.</dd>
<dt class="api-lua-v2-type-definition"><code>message_id:<a href="../builtins-lua/#hash">hash</a></code></dt>
<dd>The name of the completion message, <code>"model_animation_done"</code>.</dd>
<dt class="api-lua-v2-type-definition"><code>message:<a href="#model_animation_done">message.model.model_animation_done</a></code></dt>
<dd>Information about the completion.</dd>
<dt class="api-lua-v2-type-definition"><code>sender:<a href="../msg-lua/#url">url</a></code></dt>
<dd>The invoker of the callback: the model component.</dd>
</dl>

**Examples**

The following examples assumes that the model has id "model".
How to play the "jump" animation followed by the "run" animation:
```
local function anim_done(self, message_id, message, sender)
  if message_id == hash("model_animation_done") then
    if message.animation_id == hash("jump") then
      -- open animation done, chain with "run"
      local properties = { blend_duration = 0.2 }
      model.play_anim(url, "run", go.PLAYBACK_LOOP_FORWARD, properties, anim_done)
    end
  end
end

function init(self)
    local url = msg.url("#model")
    local play_properties = { blend_duration = 0.1 }
    -- first blend during 0.1 sec into the jump, then during 0.2 s into the run animation
    model.play_anim(url, "jump", go.PLAYBACK_ONCE_FORWARD, play_properties, anim_done)
end

```

### model.play_properties
*Type:* STRUCT
Model animation playback properties

**Members**

- `blend_duration?` (number) - duration of a linear blend from the current animation
- `offset?` (number) - normalized initial animation cursor
- `layer?` (number) - animation layer returned by <a href="/ref/model#model.animation_layer">model.animation_layer</a>; omit to play on the base layer
- `playback_rate?` (number) - positive animation playback rate

### model.reset_constant
*Type:* FUNCTION
Resets a shader constant for a model component.
The constant must be defined in the material assigned to the model.
Resetting a constant through this function implies that the value defined in the material will be used.
Which model to reset a constant for is identified by the URL.

**Parameters**

- `url` (string | hash | url) - the model that should have a constant reset.
- `constant` (string | hash) - name of the constant.

**Examples**

The following examples assumes that the model has id "model" and that the default-material in builtins is used, which defines the constant "tint".
If you assign a custom material to the model, you can reset the constants defined there in the same manner.
How to reset the tinting of a model:
```
function init(self)
    model.reset_constant("#model", "tint")
end

```

### model.set_blend_weights
*Type:* FUNCTION
Copies numeric values from weights into each morph target slot for every mesh on the model that has morph targets.
At most as many weights are applied as each mesh has morph targets; extra entries in the table are ignored.
Missing weights leave the tail zero-filled for meshes with more targets than entries.
The override is re-applied every frame after animations run, until cleared by omitting weights or passing nil.
To reset the weights, use model.set_blend_weights(url) or model.set_blend_weights(url, nil).

**Parameters**

- `url` (string | hash | url) - the model component
- `weights` (number[] | nil) (optional) - array of weight values (1-based indices). Omit or pass <code>nil</code> to clear the override and return morphs to animation only

**Examples**

```
-- set the weights for the first 4 morph targets
model.set_blend_weights("#model", { 0, 1, 0.5, 0 })
-- clear the override, animation will continue if the weights are driven by an animation
model.set_blend_weights("#model") -- clear script override

```

### model.set_mesh_enabled
*Type:* FUNCTION
Enable or disable visibility of a mesh

**Parameters**

- `url` (string | hash | url) - the model
- `mesh_id` (string | hash | url) - the id of the mesh
- `enabled` (boolean) - true if the mesh should be visible, false if it should be hideen

**Examples**

```
function init(self)
    model.set_mesh_enabled("#model", "Sword", false) -- hide the sword
    model.set_mesh_enabled("#model", "Axe", true)    -- show the axe
end

```

### model_animation_done
*Type:* MESSAGE
This message is sent when a Model animation has finished playing back to the script
that started the animation.
 No message is sent if a completion callback function was supplied
when the animation was started. No message is sent if the animation is cancelled with
model.cancel(). This message is sent only for animations that play with
the following playback modes:

go.PLAYBACK_ONCE_FORWARD
go.PLAYBACK_ONCE_BACKWARD
go.PLAYBACK_ONCE_PINGPONG

**Parameters**

- `animation_id` (hash) - the id of the completed animation
- `playback` (go.PLAYBACK) - the playback mode of the completed animation
- `layer` (hash) - the layer name for layered playback; absent for base playback

**Examples**

```
function on_message(self, message_id, message, sender)
  if message_id == hash("model_animation_done") then
    if message.animation_id == hash("run") and message.playback == go.PLAYBACK_ONCE_FORWARD then
      -- The animation "run" has finished running forward.
    end
  end
end

```

### playback_rate
*Type:* PROPERTY
The animation playback rate. A multiplier to the animation playback rate. The type of the property is number.
Pass { key = hash("layer_name") } in the go.get
options to address a layer on this model. Omit the key to address base playback.
The name remains usable while the model retains the layer, even after its handle is destroyed.
go.set accepts the same selector. Changes affect only this model's layer playback.

**Examples**

How to set the playback_rate on component "model" to play at double the current speed:
```
function init(self)
  -- Get the current value on component "model"
  playback_rate = go.get("#model", "playback_rate")
  -- Set the playback_rate to double the previous value.
  go.set("#model", "playback_rate", playback_rate * 2)
end

```

The playback_rate is a non-negative number, a negative value will be clamped to 0.

### textureN
*Type:* PROPERTY
The texture hash id of the model. Used for getting/setting model texture for unit 0-7

**Examples**

How to set texture using a script property (see resource.texture):
```
go.property("my_texture", texture("/texture.png"))
function init(self)
  go.set("#model", "texture0", self.my_texture)
end

```

See resource.set_texture for an example on how to set the texture of an atlas.
