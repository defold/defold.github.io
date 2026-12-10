# Input

**Namespace:** `dmInput`
**Language:** C++
**Type:** Defold C++
**File:** `input_gen.hpp`
**Source:** `engine/input/src/dmsdk/input/input_gen.hpp`
**Include:** `dmsdk/input/input_gen.hpp`

Iterate the resolved actions from the most recent binding update. Action
storage is private; getters read the iterator's current action. Getters require
the last ActionIterateNext call to have returned true.

Call only on the engine thread. Iterators and actions are borrowed until
the next binding update starts or the context is destroyed. Reloading bindings
preserves the completed batch.
Iteration is read-only, allocation-free and independent between listeners.

## API

### ActionGetGamepadIndex
*Type:* FUNCTION
read the gamepad index

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext
- `out_index` (uint32_t*) - non-null output; unchanged for a non-gamepad action

**Returns**

- `result` (bool) - true if the current action belongs to a gamepad

### ActionGetGamepadNameHash
*Type:* FUNCTION
Hash of the input mapping's device name, retained on disconnect.
Identical names have the same hash; use the gamepad index to distinguish devices.
The value can be retained; reverse lookup of the name is not guaranteed.

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `hash` (dmhash_t) - dmHashString64 of the name, or zero for a non-gamepad action or unavailable name

### ActionGetId
*Type:* FUNCTION
read the action identifier

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `id` (dmhash_t) - hashed binding name; zero for unnamed pointer or acceleration samples

### ActionGetSource
*Type:* FUNCTION
read the device category

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `source` (ActionSource) - device category, or ACTION_SOURCE_UNKNOWN

### ActionGetValue
*Type:* FUNCTION
read the scalar binding value

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `value` (float) - resolved scalar value, including zero on release

### ActionIsGamepadConnected
*Type:* FUNCTION
True only when this action reports a connection transition, not while the
device remains connected. Requires a GAMEPAD_CONNECTED input binding.

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `connected` (bool) - true for a connection notification; false for other actions

### ActionIsGamepadDisconnected
*Type:* FUNCTION
True only when this action reports a disconnection transition. Requires a
GAMEPAD_DISCONNECTED input binding. The gamepad index may later be reused.

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `disconnected` (bool) - true for a disconnection notification; false for other actions

### ActionIsPressed
*Type:* FUNCTION
test the press transition

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `pressed` (bool) - true if the binding became active this input update

### ActionIsReleased
*Type:* FUNCTION
test the release transition

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `released` (bool) - true if the binding became inactive this input update

### ActionIsRepeated
*Type:* FUNCTION
test binding repeat

**Parameters**

- `iterator` (const ActionIterator*) - iterator positioned by a successful ActionIterateNext

**Returns**

- `repeated` (bool) - true if repeat was triggered this input update

### ActionIterateNext
*Type:* FUNCTION
A false result invalidates the current action. Further advances remain false.

**Parameters**

- `iterator` (ActionIterator*) - iterator initialized by IterateActions

**Returns**

- `result` (bool) - true when positioned on an action; false when exhausted or empty

### ActionIterator
*Type:* STRUCT
Small value-type cursor with reserved opaque state. Do not access its members;
initialize it with IterateActions and advance with ActionIterateNext.
Its ABI occupies two uintptr_t words and requires no allocation or destruction.

### ActionSource
*Type:* ENUM
resolved action source

**Members**

- `ACTION_SOURCE_UNKNOWN` - Unrecognized device category.
- `ACTION_SOURCE_KEYBOARD` - Keyboard binding.
- `ACTION_SOURCE_TEXT` - Text or marked-text binding.
- `ACTION_SOURCE_MOUSE` - Mouse binding or pointer movement.
- `ACTION_SOURCE_TOUCH` - Touch binding.
- `ACTION_SOURCE_GAMEPAD` - Gamepad binding or connectivity notification.
- `ACTION_SOURCE_ACCELEROMETER` - Accelerometer sample.

### HContext
*Type:* TYPEDEF
Borrowed engine-owned input context. Do not destroy it. Actions are empty
before the first binding update.

### HInputContext
*Type:* TYPEDEF
Borrowed engine-owned input context. Do not destroy it. Actions are empty
before the first binding update.

### InputActionGetGamepadIndex
*Type:* FUNCTION
read the gamepad index

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext
- `out_index` (uint32_t*) - non-null output; unchanged for a non-gamepad action

**Returns**

- `result` (bool) - true if the current action belongs to a gamepad

### InputActionGetGamepadNameHash
*Type:* FUNCTION
Hash of the input mapping's device name, retained on disconnect.
Identical names have the same hash; use the gamepad index to distinguish devices.
The value can be retained; reverse lookup of the name is not guaranteed.

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `hash` (dmhash_t) - dmHashString64 of the name, or zero for a non-gamepad action or unavailable name

### InputActionGetId
*Type:* FUNCTION
read the action identifier

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `id` (dmhash_t) - hashed binding name; zero for unnamed pointer or acceleration samples

### InputActionGetSource
*Type:* FUNCTION
read the device category

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `source` (InputActionSource) - device category, or INPUT_ACTION_SOURCE_UNKNOWN

### InputActionGetValue
*Type:* FUNCTION
read the scalar binding value

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `value` (float) - resolved scalar value, including zero on release

### InputActionIsGamepadConnected
*Type:* FUNCTION
True only when this action reports a connection transition, not while the
device remains connected. Requires a GAMEPAD_CONNECTED input binding.

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `connected` (bool) - true for a connection notification; false for other actions

### InputActionIsGamepadDisconnected
*Type:* FUNCTION
True only when this action reports a disconnection transition. Requires a
GAMEPAD_DISCONNECTED input binding. The gamepad index may later be reused.

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `disconnected` (bool) - true for a disconnection notification; false for other actions

### InputActionIsPressed
*Type:* FUNCTION
test the press transition

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `pressed` (bool) - true if the binding became active this input update

### InputActionIsReleased
*Type:* FUNCTION
test the release transition

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `released` (bool) - true if the binding became inactive this input update

### InputActionIsRepeated
*Type:* FUNCTION
test binding repeat

**Parameters**

- `iterator` (const InputActionIterator*) - iterator positioned by a successful InputActionIterateNext

**Returns**

- `repeated` (bool) - true if repeat was triggered this input update

### InputActionIterateNext
*Type:* FUNCTION
A false result invalidates the current action. Further advances remain false.

**Parameters**

- `iterator` (InputActionIterator*) - iterator initialized by InputIterateActions

**Returns**

- `result` (bool) - true when positioned on an action; false when exhausted or empty

### InputActionIterator
*Type:* STRUCT
Small value-type cursor with reserved opaque state. Do not access its members;
initialize it with InputIterateActions and advance with InputActionIterateNext.
Its ABI occupies two uintptr_t words and requires no allocation or destruction.

### InputActionSource
*Type:* ENUM
resolved action source

**Members**

- `INPUT_ACTION_SOURCE_UNKNOWN` - Unrecognized device category.
- `INPUT_ACTION_SOURCE_KEYBOARD` - Keyboard binding.
- `INPUT_ACTION_SOURCE_TEXT` - Text or marked-text binding.
- `INPUT_ACTION_SOURCE_MOUSE` - Mouse binding or pointer movement.
- `INPUT_ACTION_SOURCE_TOUCH` - Touch binding.
- `INPUT_ACTION_SOURCE_GAMEPAD` - Gamepad binding or connectivity notification.
- `INPUT_ACTION_SOURCE_ACCELEROMETER` - Accelerometer sample.

### InputIterateActions
*Type:* FUNCTION
Iterates the latest completed binding update, with text actions last.
The iterator starts before the first action. Multiple iterators advance
independently. The next binding update invalidates existing iterators and
current actions.

**Parameters**

- `context` (HInputContext) - live borrowed input context

**Returns**

- `iterator` (InputActionIterator) - cursor positioned before the first action

### IterateActions
*Type:* FUNCTION
Iterates the latest completed binding update, with text actions last.
The iterator starts before the first action. Multiple iterators advance
independently. The next binding update invalidates existing iterators and
current actions.

**Parameters**

- `context` (HContext) - live borrowed input context

**Returns**

- `iterator` (ActionIterator) - cursor positioned before the first action
