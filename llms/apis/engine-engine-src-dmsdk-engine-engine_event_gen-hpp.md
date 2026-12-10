# EngineEvent

**Namespace:** `dmEngine`
**Language:** C++
**Type:** Defold C++
**File:** `engine_event_gen.hpp`
**Source:** `engine/engine/src/dmsdk/engine/engine_event_gen.hpp`
**Include:** `dmsdk/engine/engine_event_gen.hpp`

Built-in event identifiers and payloads published through the generic extension
event transport in ``. Custom events may use
their own identifiers and payloads without central registration.

Payloads and their handles are borrowed for the synchronous callback. Obtain
the source engine from the callback registry using ENGINE_CONTEXT_NAME.
Get the registry with dmExtension::ParamsGetContextRegistry, then use ContextRegistryGet
and cast the result to HEngine. Use dmEngine::GetWindow for its current window.
Window payloads identify the source window directly. A window
handle may be null during early startup or failure cleanup.
Window notifications retain the backend focus/minimize semantics. Minimization
is distinct from hide/show visibility; platform callback availability is unchanged.

## API

### ENGINE_EVENT_INPUT_ACTIONS
*Type:* CONSTANT
Event identifier for EngineInputActionsEvent notifications.

### ENGINE_STATE_EVENT
*Type:* CONSTANT
Identifier for EngineStateEvent notifications.

### ENGINE_WINDOW_EVENT
*Type:* CONSTANT
Identifier for EngineWindowEvent notifications.

### ENGINE_WINDOW_EVENT_INITIALIZER
*Type:* MACRO
Brace initializer for an EngineWindowEvent declaration, with zeroed event data.
Each argument is evaluated once. Available with the same name in C and C++.

**Examples**

```
EngineWindowEvent event = ENGINE_WINDOW_EVENT_INITIALIZER(window, ENGINE_WINDOW_EVENT_FOCUS_GAINED);

```

### ENGINE_WINDOW_EVENT_RESIZED_INITIALIZER
*Type:* MACRO
Brace initializer for an EngineWindowEvent declaration with type ENGINE_WINDOW_EVENT_RESIZED.
Each argument is evaluated once. Available with the same name in C and C++.

**Examples**

```
EngineWindowEvent event = ENGINE_WINDOW_EVENT_RESIZED_INITIALIZER(window, 800, 600);

```

### EngineInputActionsEvent
*Type:* STRUCT
Published once per completed input update after application bindings are
resolved, coordinates converted and text/marked-text ordered last, before
focused game-object dispatch. Empty updates are published; skipped input
updates are not. This is independent of extension Update and rendered-frame
count. Input events use the generic handler's application lifetime.
Iterate the current resolved batch through InputIterateActions and the iterator
getters. The batch belongs to input and remains valid until the next binding
update starts or the context is destroyed. Iteration cannot consume input or
change focused dispatch. Obtain the source engine from the extension context
registry using ENGINE_CONTEXT_NAME. Focused gameplay should use native
component input/update callbacks.

**Members**

- `m_Input` (HInputContext) - valid borrowed input context, including empty updates

### EngineState
*Type:* ENUM
Identifies the initialization or deletion notification in EngineStateEvent.

**Members**

- `ENGINE_STATE_INITIALIZED` - Successful engine initialization has completed.
- `ENGINE_STATE_DELETE_BEGIN` - Engine deletion begins, before collections and systems are torn down. Also delivered after initialization failure if AppInitialize succeeded.

### EngineStateEvent
*Type:* STRUCT
Payload for ENGINE_STATE_EVENT with data_size equal to sizeof(EngineStateEvent).
Obtain the source engine from the extension context registry using ENGINE_CONTEXT_NAME.

**Members**

- `m_State` (EngineState) - notification being delivered

### EngineWindowEvent
*Type:* STRUCT
Payload for ENGINE_WINDOW_EVENT with data_size equal to sizeof(EngineWindowEvent).
m_Type selects the valid union member. Only ENGINE_WINDOW_EVENT_RESIZED has
event-specific data: m_Data.m_Resized contains the physical framebuffer dimensions.
Do not read that member for other notification types.
Resize delivery follows the existing window state updates and notifications,
once per native resize callback with no initial-size replay. Window events may
arrive before engine Initialize; m_Window can be null during early startup.
Obtain the source engine from the extension context registry using ENGINE_CONTEXT_NAME.

**Members**

- `m_Window` (HWindow) - borrowed source window, or null if not yet available
- `m_Type` (EngineWindowEventType) - notification selecting the valid payload
- `m_Data.m_Resized.m_Width` (uint32_t) - physical framebuffer width; valid only for ENGINE_WINDOW_EVENT_RESIZED
- `m_Data.m_Resized.m_Height` (uint32_t) - physical framebuffer height; valid only for ENGINE_WINDOW_EVENT_RESIZED

### EngineWindowEventType
*Type:* ENUM
Identifies the active payload in EngineWindowEvent.

**Members**

- `ENGINE_WINDOW_EVENT_RESIZED` - Resize notification. Read physical dimensions from m_Data.m_Resized.
- `ENGINE_WINDOW_EVENT_MINIMIZED` - The window was minimized; not a hide notification.
- `ENGINE_WINDOW_EVENT_RESTORED` - The window was restored from minimization; not a show notification.
- `ENGINE_WINDOW_EVENT_FOCUS_GAINED` - The window or app screen gained focus.
- `ENGINE_WINDOW_EVENT_FOCUS_LOST` - The window or app screen lost focus.

### EVENT_INPUT_ACTIONS
*Type:* CONSTANT
Event identifier for InputActionsEvent notifications.

### EVENT_STATE
*Type:* CONSTANT
Identifier for StateEvent notifications.

### EVENT_WINDOW
*Type:* CONSTANT
Identifier for WindowEvent notifications.

### InputActionsEvent
*Type:* STRUCT
Published once per completed input update after application bindings are
resolved, coordinates converted and text/marked-text ordered last, before
focused game-object dispatch. Empty updates are published; skipped input
updates are not. This is independent of extension Update and rendered-frame
count. Input events use the generic handler's application lifetime.
Iterate the current resolved batch through dmInput::IterateActions and the iterator
getters. The batch belongs to input and remains valid until the next binding
update starts or the context is destroyed. Iteration cannot consume input or
change focused dispatch. Obtain the source engine from the extension context
registry using ENGINE_CONTEXT_NAME. Focused gameplay should use native
component input/update callbacks.

**Members**

- `m_Input` (dmInput::HContext) - valid borrowed input context, including empty updates

### State
*Type:* ENUM
Identifies the initialization or deletion notification in StateEvent.

**Members**

- `STATE_INITIALIZED` - Successful engine initialization has completed.
- `STATE_DELETE_BEGIN` - Engine deletion begins, before collections and systems are torn down. Also delivered after initialization failure if AppInitialize succeeded.

### StateEvent
*Type:* STRUCT
Payload for EVENT_STATE with data_size equal to sizeof(StateEvent).
Obtain the source engine from the extension context registry using ENGINE_CONTEXT_NAME.

**Members**

- `m_State` (State) - notification being delivered

### WindowEvent
*Type:* STRUCT
Payload for EVENT_WINDOW with data_size equal to sizeof(WindowEvent).
m_Type selects the valid union member. Only WINDOW_EVENT_RESIZED has
event-specific data: m_Data.m_Resized contains the physical framebuffer dimensions.
Do not read that member for other notification types.
Resize delivery follows the existing window state updates and notifications,
once per native resize callback with no initial-size replay. Window events may
arrive before engine Initialize; m_Window can be null during early startup.
Obtain the source engine from the extension context registry using ENGINE_CONTEXT_NAME.

**Members**

- `m_Window` (HWindow) - borrowed source window, or null if not yet available
- `m_Type` (WindowEventType) - notification selecting the valid payload
- `m_Data.m_Resized.m_Width` (uint32_t) - physical framebuffer width; valid only for WINDOW_EVENT_RESIZED
- `m_Data.m_Resized.m_Height` (uint32_t) - physical framebuffer height; valid only for WINDOW_EVENT_RESIZED

### WindowEventType
*Type:* ENUM
Identifies the active payload in WindowEvent.

**Members**

- `WINDOW_EVENT_RESIZED` - Resize notification. Read physical dimensions from m_Data.m_Resized.
- `WINDOW_EVENT_MINIMIZED` - The window was minimized; not a hide notification.
- `WINDOW_EVENT_RESTORED` - The window was restored from minimization; not a show notification.
- `WINDOW_EVENT_FOCUS_GAINED` - The window or app screen gained focus.
- `WINDOW_EVENT_FOCUS_LOST` - The window or app screen lost focus.
