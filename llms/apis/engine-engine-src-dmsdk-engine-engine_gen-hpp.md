# Engine

**Namespace:** `dmEngine`
**Language:** C++
**Type:** Defold C++
**File:** `engine_gen.hpp`
**Source:** `engine/engine/src/dmsdk/engine/engine_gen.hpp`
**Include:** `dmsdk/engine/engine_gen.hpp`

Engine instance handles and access to the engine-owned window.

## API

### ENGINE_CONTEXT_NAME
*Type:* CONSTANT
Engine-owned entry in the extension context registry, containing a borrowed
HEngine. Available from engine creation through application finalization,
including early events and cleanup after initialization failure.
Obtain the registry with ExtensionAppParamsGetContextRegistry or
ExtensionParamsGetContextRegistry, then look up this name with ContextRegistryGet.
A standalone host may have no registry or no engine entry.

### EngineGetWindow
*Type:* FUNCTION
The engine owns the returned window. Do not destroy it or retain it across
engine deletion or reboot. Call only on the engine thread with a live engine.

**Parameters**

- `engine` (HEngine) - live engine instance

**Returns**

- `window` (HWindow) - borrowed window, or null if the engine has no window

### GetWindow
*Type:* FUNCTION
The engine owns the returned window. Do not destroy it or retain it across
engine deletion or reboot. Call only on the engine thread with a live engine.

**Parameters**

- `engine` (HEngine) - live engine instance

**Returns**

- `window` (HWindow) - borrowed window, or null if the engine has no window

### HEngine
*Type:* TYPEDEF
Identifies an engine instance. Extension callbacks borrow the handle for the
callback; do not destroy the engine or retain the handle after engine deletion.
Engine initialization may be incomplete when handling events during startup
or cleanup after an initialization failure. Reboot creates a new instance.

### HEngine
*Type:* TYPEDEF
Identifies an engine instance. Extension callbacks borrow the handle for the
callback; do not destroy the engine or retain the handle after engine deletion.
Engine initialization may be incomplete when handling events during startup
or cleanup after an initialization failure. Reboot creates a new instance.
