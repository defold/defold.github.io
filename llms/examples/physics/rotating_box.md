# Rotating Boxes with multithreading

Stress test Box2D with thousands of boxes inside a rotating drum.

[Project files](https://github.com/defold/examples/tree/master/physics/rotating_box)

Stress test Box2D with thousands of small boxes inside four rotating walls forming a closed drum using multithreading (available since 1.14.2).

In the GUI we show the spawned box count, fallen count and average milliseconds per frame.

Press **−1000** or **+1000** with a mouse or touch to choose a target from 1,000 to 5,000 boxes. Press **Reset** or `R` to apply it and restart the simulation.

## Setup

Main collection contains:

- **controller**
  - `script` spawns boxes, rotates the container and counts fallen boxes.
  - `box_factory` creates `example/box.go`, which has a sprite and a dynamic collision object.
  - `collector` is a wide trigger below the container.
- **container**
  - `collisionobject` contains four kinematic wall shapes.
  - `top`, `bottom`, `left` and `right` are the wall sprites.
- **info**
  - `gui` contains the count controls, Reset button and text nodes. `hud.gui_script` handles input and measures frame time.

In `game.project`, **Native Extensions → App Manifest** points to `box2d_v3.appmanifest`. In the App Manifest we select **Physics 2D** to **Box2D Version 3**, which supports physics worker threads. Defold's default legacy Box2D backend does not support them.

To enable multithreading for Box2D in the `game.project` set **Box2D → Worker Count** to `3`, so physics uses three background workers alongside the main thread on supported platforms. See the [Box2D worker thread documentation](https://defold.com/manuals/physics/#box2d-worker-threads).

## How It Works

The main `rotating_box.script` spawns the boxes in a grid and turns the container continuously. When a box enters the collector trigger, the script counts it once as "fallen", deletes it and sends the updated fallen count to the GUI.

The GUI stores the target count. When clicking Reset we remove all existing boxes, reset the container and spawn the new selected target amoun of boxes. The GUI then updates the spawned count and clears the measurements.

The `hud.gui_script` measures elapsed time between updates with `socket.gettime()` and refreshes the average every half second.

## Scripts

### rotating_box.script

```lua
-- Distances in pixels
local COLUMNS = 90
local SPACING = 3
local CENTER = vmath.vector3(360, 350, 0)

-- Angular speed in radians per second
local ROTATION_SPEED = math.rad(15)

local COLORS = {
	vmath.vector4(0.35, 0.80, 0.88, 1),
	vmath.vector4(0.98, 0.70, 0.38, 1),
	vmath.vector4(0.71, 0.82, 0.47, 1),
	vmath.vector4(0.85, 0.58, 0.69, 1),
}

-- Spawn a grid of boxes
local function start_position(index, count)
	local column = (index - 1) % COLUMNS
	local row = math.floor((index - 1) / COLUMNS)
	local rows = math.ceil(count / COLUMNS)
	return CENTER + vmath.vector3(
		(column - (COLUMNS - 1) / 2) * SPACING,
		(row - (rows - 1) / 2) * SPACING, 0)
end

-- Keep the live ids so trigger messages can count and delete each box once.
local function spawn_boxes(self)
	for i = 1, self.box_count do
		local id = factory.create("#box_factory", start_position(i, self.box_count))
		go.set(msg.url(nil, id, "sprite"), "tint", COLORS[(i - 1) % #COLORS + 1])
		self.boxes[id] = true
	end
	msg.post("/info#gui", "simulation_started", { count = self.box_count })
end

-- Replace the surviving boxes with the count requested by the GUI.
local function reset(self, count)
	for id in pairs(self.boxes) do
		go.delete(id)
	end
	self.boxes = {}
	self.box_count = count
	self.angle = 0
	self.rotation = vmath.quat()
	self.rotation_changed = false
	go.set_rotation(self.rotation, "/container")
	go.set("/container#collisionobject", "angular_velocity", vmath.vector3(0, 0, ROTATION_SPEED))
	self.fallen = 0
	self.reported_fallen = 0
	-- Deletion finishes at the end of this frame. Spawn after those slots are free.
	timer.delay(0, false, spawn_boxes)
end

function init(self)
	self.boxes = {}
end

function update(self, dt)
	if self.pending_count then
		reset(self, self.pending_count)
		self.pending_count = nil
	elseif self.rotation_changed then
		-- Fixed physics steps run before update. Show the angle they reached.
		go.set_rotation(self.rotation, "/container")
		self.rotation_changed = false
	end
	-- Send one count update even when several boxes enter the collector together.
	if self.fallen ~= self.reported_fallen then
		msg.post("/info#gui", "fallen_changed", { count = self.fallen })
		self.reported_fallen = self.fallen
	end
end

-- Start each step at the previous angle. Box2D then advances it using angular velocity.
-- Tracking the same angle in Lua avoids raw body access, which disables event buffers.
function fixed_update(self, dt)
	if self.rotation then
		go.set_rotation(self.rotation, "/container")
		self.angle = (self.angle + ROTATION_SPEED * dt) % (2 * math.pi)
		self.rotation = vmath.quat_rotation_z(self.angle)
		self.rotation_changed = true
	end
end

-- Only entering the collector counts. Remove the id before deferred deletion.
function on_message(self, message_id, message, sender)
	if message_id == hash("reset_simulation") then
		self.pending_count = math.max(1000, math.min(6000, math.floor(message.count / 1000) * 1000))
	elseif message_id == hash("trigger_response") and message.enter and self.boxes[message.other_id] then
		self.boxes[message.other_id] = nil
		go.delete(message.other_id)
		self.fallen = self.fallen + 1
	end
end
```

### hud.gui_script

```lua
-- Counts change in steps of 1,000. The target only takes effect on reset.
local MIN_BOXES = 1000
local MAX_BOXES = 5000
local BOX_STEP = 1000
local SAMPLE_SECONDS = 0.5

local NORMAL_SCALE = vmath.vector3(1)
local HOVER_SCALE = vmath.vector3(1.05, 1.05, 1)
local PRESSED_SCALE = vmath.vector3(0.95, 0.95, 1)

-- Pick at the normal size so scaling does not change the clickable area.
local function button_at(self, x, y)
	for _, button in ipairs(self.buttons) do
		local scale = gui.get_scale(button)
		gui.set_scale(button, NORMAL_SCALE)
		local inside = gui.pick_node(button, x, y)
		gui.set_scale(button, scale)
		if inside then return button end
	end
end

-- A held press takes priority over hover. Releasing restores the current hover size.
local function show_buttons(self)
	for _, button in ipairs(self.buttons) do
		local scale = self.hovered == button and HOVER_SCALE or NORMAL_SCALE
		for _, pressed in pairs(self.pressed) do
			if pressed == button then scale = PRESSED_SCALE end
		end
		gui.set_scale(button, scale)
	end
end

-- Keep the target visible and dim buttons when their limit is reached.
local function show_target(self)
	gui.set_text(self.target_node, "Target: " .. self.target)
	gui.set_alpha(self.decrease, self.target > MIN_BOXES and 1 or 0.35)
	gui.set_alpha(self.increase, self.target < MAX_BOXES and 1 or 0.35)
end

-- Wait for the simulation to confirm spawning before changing the active count.
local function reset_simulation(self)
	if self.reset_pending then return end
	self.reset_pending = true
	msg.post("/controller#script", "reset_simulation", { count = self.target })
end

-- Apply the action once, when the button is pressed.
local function press(self, button)
	if button == self.decrease then
		self.target = math.max(MIN_BOXES, self.target - BOX_STEP)
		show_target(self)
	elseif button == self.increase then
		self.target = math.min(MAX_BOXES, self.target + BOX_STEP)
		show_target(self)
	elseif button == self.reset_button then
		reset_simulation(self)
	end
end

function init(self)
	msg.post(".", "acquire_input_focus")
	self.total = gui.get_node("total")
	self.fallen = gui.get_node("fallen")
	self.frame_time = gui.get_node("frame_time")
	self.target_node = gui.get_node("target")
	self.decrease = gui.get_node("decrease")
	self.increase = gui.get_node("increase")
	self.reset_button = gui.get_node("reset")
	self.buttons = { self.decrease, self.increase, self.reset_button }
	self.pressed = {}
	self.target = 3000
	self.sample_time = 0
	self.sample_frames = 0
	show_target(self)
	reset_simulation(self)
end

-- Measure real frame intervals, including physics, rendering and frame pacing.
function update(self, dt)
	local now = socket.gettime()
	if self.previous_time then
		local elapsed = now - self.previous_time
		if elapsed > 0 then
			self.sample_time = self.sample_time + elapsed
			self.sample_frames = self.sample_frames + 1
		else
			self.sample_time = 0
			self.sample_frames = 0
		end
		if self.sample_time >= SAMPLE_SECONDS then
			gui.set_text(self.frame_time, string.format("%.2f ms / frame", 1000 * self.sample_time / self.sample_frames))
			self.sample_time = 0
			self.sample_frames = 0
		end
	end
	self.previous_time = now
end

function on_message(self, message_id, message, sender)
	if message_id == hash("simulation_started") then
		gui.set_text(self.total, message.count .. " boxes")
		gui.set_text(self.fallen, "0 fallen")
		gui.set_text(self.frame_time, "Measuring...")
		self.previous_time = nil
		self.sample_time = 0
		self.sample_frames = 0
		self.reset_pending = false
	elseif message_id == hash("fallen_changed") then
		gui.set_text(self.fallen, message.count .. " fallen")
	end
end

function on_input(self, action_id, action)
	if action_id == nil or action_id == hash("click") then
		self.hovered = button_at(self, action.x, action.y)
		if action.pressed then
			self.pressed.mouse = self.hovered
			press(self, self.hovered)
		elseif action.released then
			self.pressed.mouse = nil
		end
	elseif action_id == hash("touch") then
		self.hovered = nil
		for _, touch in ipairs(action.touch or {}) do
			if touch.pressed then
				self.pressed[touch.id] = button_at(self, touch.x, touch.y)
				press(self, self.pressed[touch.id])
			elseif touch.released then
				self.pressed[touch.id] = nil
			end
		end
	elseif action_id == hash("reset") then
		if action.pressed then
			self.pressed.keyboard = self.reset_button
			reset_simulation(self)
		elseif action.released then
			self.pressed.keyboard = nil
		end
	end
	show_buttons(self)
end
```
