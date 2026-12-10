# Extension

**Namespace:** `dmExtension`
**Language:** C++
**Type:** Defold C++
**File:** `extension_gen.hpp`
**Source:** `engine/extension/src/dmsdk/extension/extension_gen.hpp`
**Include:** `dmsdk/extension/extension_gen.hpp`

Functions for creating and controlling engine native extension libraries.

## API

### AppExitCode
*Type:* ENUM
Engine exit code.

**Members**

- `APP_EXIT_CODE_NONE`
- `APP_EXIT_CODE_REBOOT`
- `APP_EXIT_CODE_EXIT`

### AppParams
*Type:* STRUCT
The extension app parameters

**Members**

- `m_ConfigFile` (HConfigFile) - Deprecated
- `m_ExitStatus` (AppExitCode) - App exit code

### AppParamsFinalize
*Type:* FUNCTION
Finalizes an extension app params struct (deallocates internal memory)

**Parameters**

- `app_params` (AppParams*) - the params

### AppParamsGetAppExitCode
*Type:* FUNCTION
get the app exit code

**Parameters**

- `app_params` (dmExtension::AppParams*) - The app params sent to the extension dmExtension::AppInitialize / dmExtension::AppInitialize

**Returns**

- `code` (AppExitCode) - engine exit code

### AppParamsGetContext
*Type:* FUNCTION
Gets a context using a specified name hash

**Notes**

- Deprecated. Use [ref:ContextRegistryGetByHash] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (AppParams) - the params
- `name_hash` (dmhash_t) - the context name hash

**Returns**

- `context` (void*) - The context, if it exists

### AppParamsGetContextByName
*Type:* FUNCTION
Gets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistryGet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (AppParams) - the params
- `name` (const char*) - the context name

**Returns**

- `context` (void*) - The context, if it exists

### AppParamsGetContextRegistry
*Type:* FUNCTION
Gets the context registry used by the extension app params.

**Parameters**

- `params` (AppParams*) - the params

**Returns**

- `context_registry` (HContextRegistry) - the context registry

### AppParamsGetUserData
*Type:* FUNCTION
Returns the pointer associated with this extension by SetUserData.
Available during AppInitialize and AppFinalize, including failed initialization
cleanup. Returns null if no pointer was set or outside an extension callback.
The extension owns the memory; do not retain the borrowed parameters.

**Parameters**

- `params` (const AppParams*) - valid application callback parameters

**Returns**

- `user_data` (void*) - this extension's user data, or null

### AppParamsInitialize
*Type:* FUNCTION
Initializes an extension app params struct
NOTE: this is an opaque struct, do not use it's members directly!

**Parameters**

- `app_params` (AppParams*) - the params

### AppParamsSetContext
*Type:* FUNCTION
Sets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistrySet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (AppParams) - the params
- `name` (const char*) - the context name
- `context` (void*) - the context

**Returns**

- `result` (int) - 0 if successful

### BroadcastEvent
*Type:* FUNCTION
Synchronously delivers an event to every eligible generic extension handler.
The engine accepts arbitrary event hashes and opaque payloads without event
or payload registration. Receivers ignore event ids they do not recognize.
Use extension-specific names for custom events; names beginning with _dm_event_
are reserved for engine events.
This function is not thread-safe. Call only on the engine thread. Callbacks run
on the calling thread; no queuing or worker-thread marshalling occurs. Nested
dispatch is supported. Delivery order is unspecified; events cannot be consumed.
The context registry and payload are borrowed until return. Each broadcast
supplies callback parameters using the registry's contexts and each receiver's
user data. Event parameters have a delta time of zero.
The sender retains ownership. Data is read-only to receivers. Passing null
data with data_size zero sends a payload-free event. The engine forwards
the payload without interpreting its contents.

**Parameters**

- `context_registry` (HContextRegistry) - borrowed engine context registry, or null for no contexts
- `event_id` (dmhash_t) - hash of the event name
- `data` (const void*) - borrowed payload, or null for a payload-free event
- `data_size` (uint32_t) - payload size in bytes; zero for a payload-free event

**Examples**

```
HContextRegistry context_registry = ParamsGetContextRegistry(params);
uint32_t value = 42;
BroadcastEvent(context_registry, dmHashString64("my_extension.changed"), &value, sizeof(value));

```

### CallbackType
*Type:* ENUM
Extra callback type for RegisterCallback function.

**Members**

- `CALLBACK_PRE_RENDER`
- `CALLBACK_POST_RENDER`

### DM_DECLARE_EXTENSION
*Type:* MACRO
Declare an extension using its identifier and register/unregister
callbacks. The identifier is also its exported registration symbol and name.
Register configures lifecycle callbacks on the opaque extension handle, before
AppInitialize. Unregister runs after AppFinalize. Both repeat on engine reboot.
The legacy eight-argument form remains supported and emits a compiler
deprecation warning: DM_DECLARE_EXTENSION(symbol, name, app_init, app_final,
init, update, on_event, final). It keeps its callbacks and ABI. Do not add new
callbacks to that form; use setters through the three-argument form.

**Examples**

```
static ExtensionResult RegisterMyExtension(HExtension extension)
{
    ExtensionSetUpdateFn(extension, UpdateMyExtension);
    return EXTENSION_RESULT_OK;
}
DM_DECLARE_EXTENSION(MyExtension, RegisterMyExtension, 0);

```

### DM_PLATFORM_ANDROID
*Type:* MACRO
Set if the platform is Android

### DM_PLATFORM_HTML5
*Type:* MACRO
Set if the platform is Html5

### DM_PLATFORM_IOS
*Type:* MACRO
Set if the platform is iPhoneOS

### DM_PLATFORM_LINUX
*Type:* MACRO
Set if the platform is Linux

### DM_PLATFORM_OSX
*Type:* MACRO
Set if the platform is OSX

### DM_PLATFORM_WINDOWS
*Type:* MACRO
Set if the platform is Windows  (on both x86 and x86_64)

### Event
*Type:* STRUCT
Extension event

**Notes**

- Deprecated. Use FEventCallback with SetEventFn.

**Members**

- `m_Event` (EventID)

### EventID
*Type:* ENUM
Event id enumeration.
EVENT_ID_ICONIFYAPP and EVENT_ID_DEICONIFYAPP only available on

**Members**

- `EVENT_ID_ACTIVATEAPP`
- `EVENT_ID_DEACTIVATEAPP`
- `EVENT_ID_ICONIFYAPP`
- `EVENT_ID_DEICONIFYAPP`
- `EVENT_ID_ENGINE_INITIALIZED`
- `EVENT_ID_ENGINE_DELETE`

### ExtensionAppExitCode
*Type:* ENUM
Engine exit code.

**Members**

- `EXTENSION_APP_EXIT_CODE_NONE`
- `EXTENSION_APP_EXIT_CODE_REBOOT`
- `EXTENSION_APP_EXIT_CODE_EXIT`

### ExtensionAppParams
*Type:* STRUCT
The extension app parameters

**Members**

- `m_ConfigFile` (HConfigFile) - Deprecated
- `m_ExitStatus` (ExtensionAppExitCode) - App exit code

### ExtensionAppParamsFinalize
*Type:* FUNCTION
Finalizes an extension app params struct (deallocates internal memory)

**Parameters**

- `app_params` (ExtensionAppParams*) - the params

### ExtensionAppParamsGetAppExitCode
*Type:* FUNCTION
get the app exit code

**Parameters**

- `app_params` (dmExtension::AppParams*) - The app params sent to the extension dmExtension::AppInitialize / dmExtension::AppInitialize

**Returns**

- `code` (ExtensionAppExitCode) - engine exit code

### ExtensionAppParamsGetContext
*Type:* FUNCTION
Gets a context using a specified name hash

**Notes**

- Deprecated. Use [ref:ContextRegistryGetByHash] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (ExtensionAppParams) - the params
- `name_hash` (dmhash_t) - the context name hash

**Returns**

- `context` (void*) - The context, if it exists

### ExtensionAppParamsGetContextByName
*Type:* FUNCTION
Gets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistryGet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (ExtensionAppParams) - the params
- `name` (const char*) - the context name

**Returns**

- `context` (void*) - The context, if it exists

### ExtensionAppParamsGetContextRegistry
*Type:* FUNCTION
Gets the context registry used by the extension app params.

**Parameters**

- `params` (ExtensionAppParams*) - the params

**Returns**

- `context_registry` (HContextRegistry) - the context registry

### ExtensionAppParamsGetUserData
*Type:* FUNCTION
Returns the pointer associated with this extension by ExtensionSetUserData.
Available during AppInitialize and AppFinalize, including failed initialization
cleanup. Returns null if no pointer was set or outside an extension callback.
The extension owns the memory; do not retain the borrowed parameters.

**Parameters**

- `params` (const ExtensionAppParams*) - valid application callback parameters

**Returns**

- `user_data` (void*) - this extension's user data, or null

### ExtensionAppParamsInitialize
*Type:* FUNCTION
Initializes an extension app params struct
NOTE: this is an opaque struct, do not use it's members directly!

**Parameters**

- `app_params` (ExtensionAppParams*) - the params

### ExtensionAppParamsSetContext
*Type:* FUNCTION
Sets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistrySet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (ExtensionAppParams) - the params
- `name` (const char*) - the context name
- `context` (void*) - the context

**Returns**

- `result` (int) - 0 if successful

### ExtensionBroadcastEvent
*Type:* FUNCTION
Synchronously delivers an event to every eligible generic extension handler.
The engine accepts arbitrary event hashes and opaque payloads without event
or payload registration. Receivers ignore event ids they do not recognize.
Use extension-specific names for custom events; names beginning with _dm_event_
are reserved for engine events.
This function is not thread-safe. Call only on the engine thread. Callbacks run
on the calling thread; no queuing or worker-thread marshalling occurs. Nested
dispatch is supported. Delivery order is unspecified; events cannot be consumed.
The context registry and payload are borrowed until return. Each broadcast
supplies callback parameters using the registry's contexts and each receiver's
user data. Event parameters have a delta time of zero.
The sender retains ownership. Data is read-only to receivers. Passing null
data with data_size zero sends a payload-free event. The engine forwards
the payload without interpreting its contents.

**Parameters**

- `context_registry` (HContextRegistry) - borrowed engine context registry, or null for no contexts
- `event_id` (dmhash_t) - hash of the event name
- `data` (const void*) - borrowed payload, or null for a payload-free event
- `data_size` (uint32_t) - payload size in bytes; zero for a payload-free event

**Examples**

```
HContextRegistry context_registry = ExtensionParamsGetContextRegistry(params);
uint32_t value = 42;
ExtensionBroadcastEvent(context_registry, dmHashString64("my_extension.changed"), &value, sizeof(value));

```

### ExtensionCallbackType
*Type:* ENUM
Extra callback type for RegisterCallback function.

**Members**

- `EXTENSION_CALLBACK_PRE_RENDER`
- `EXTENSION_CALLBACK_POST_RENDER`

### ExtensionDescBufferSize
*Type:* CONSTANT
Used when registering new extensions

### ExtensionEvent
*Type:* STRUCT
Extension event

**Notes**

- Deprecated. Use FExtensionEventCallback with ExtensionSetEventFn.

**Members**

- `m_Event` (ExtensionEventID)

### ExtensionEventID
*Type:* ENUM
Event id enumeration.
EVENT_ID_ICONIFYAPP and EVENT_ID_DEICONIFYAPP only available on

**Members**

- `EXTENSION_EVENT_ID_ACTIVATEAPP`
- `EXTENSION_EVENT_ID_DEACTIVATEAPP`
- `EXTENSION_EVENT_ID_ICONIFYAPP`
- `EXTENSION_EVENT_ID_DEICONIFYAPP`
- `EXTENSION_EVENT_ID_ENGINE_INITIALIZED`
- `EXTENSION_EVENT_ID_ENGINE_DELETE`

### ExtensionGetUserData
*Type:* FUNCTION
Use during register or unregister to retrieve the pointer associated with
this extension by ExtensionSetUserData. The extension owns the memory.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle

**Returns**

- `user_data` (void*) - this extension's user data, or null

### ExtensionParam
*Type:* ENUM
Parameters available through ExtensionParamsGetFloat.

**Members**

- `EXTENSION_PARAM_DT` - engine update delta time

### ExtensionParams
*Type:* STRUCT
Parameters for an extension's engine lifecycle, update, render and event callbacks.

**Members**

- `m_ConfigFile` (HConfigFile) - The game project settings (including overrides and plugins)
- `m_ResourceFactory` (HResourceFactory) - The game resource factory / repository
- `m_L` (lua_State*) - The Lua state.

### ExtensionParamsFinalize
*Type:* FUNCTION
Finalizes an extension  params struct (deallocates internal memory)

**Parameters**

- `app_params` (ExtensionParams*) - the params

### ExtensionParamsGetContext
*Type:* FUNCTION
Gets a context using a specified name hash

**Notes**

- Deprecated. Use [ref:ContextRegistryGetByHash] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (ExtensionParams) - the params
- `name_hash` (dmhash_t) - the context name hash

**Returns**

- `context` (void*) - The context, if it exists

### ExtensionParamsGetContextByName
*Type:* FUNCTION
Gets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistryGet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (ExtensionParams) - the params
- `name` (const char*) - the context name

**Returns**

- `context` (void*) - The context, if it exists

### ExtensionParamsGetContextRegistry
*Type:* FUNCTION
Gets the context registry used by the extension params.

**Parameters**

- `params` (ExtensionParams*) - the params

**Returns**

- `context_registry` (HContextRegistry) - the context registry

### ExtensionParamsGetFloat
*Type:* FUNCTION
Gets a float from the extension callback parameters.
Supported parameters:

Parameter
Description

EXTENSION_PARAM_DT
Current engine update delta in seconds, before collection-proxy time scaling. Zero outside the extension update callback.

**Parameters**

- `params` (const ExtensionParams*) - valid parameters for the current callback
- `param` (ExtensionParam) - parameter to read, for example <code>EXTENSION_PARAM_DT</code>
- `out_value` (float*) - output value; left unchanged if the parameter is unsupported

**Returns**

- `result` (bool) - true if the parameter is supported, otherwise false

### ExtensionParamsGetUserData
*Type:* FUNCTION
Returns the pointer associated with this extension by ExtensionSetUserData
during Initialize, Update, Finalize, pre/post-render and event callbacks.
Nested callback delivery restores the outer callback's pointer on return.
Returns null if no pointer was set or outside an extension callback.
The extension owns the memory; do not retain the borrowed parameters.

**Parameters**

- `params` (const ExtensionParams*) - valid callback parameters

**Returns**

- `user_data` (void*) - this extension's user data, or null

### ExtensionParamsInitialize
*Type:* FUNCTION
Initializes an extension params struct
NOTE: this is an opaque struct, do not use it's members directly!

**Parameters**

- `app_params` (ExtensionParams*) - the params

### ExtensionParamsSetContext
*Type:* FUNCTION
Sets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistrySet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (ExtensionParams) - the params
- `name` (const char*) - the context name
- `context` (void*) - the context

**Returns**

- `result` (int) - 0 if successful

### ExtensionRegister
*Type:* FUNCTION
Extension declaration helper. Internal function. Use DM_DECLARE_EXTENSION

**Notes**

- Deprecated. Use the three-argument declaration and setters instead.

**Parameters**

- `desc` (void*) - A persistent buffer of at least 128 bytes.
- `desc_size` (const char*) - size of buffer holding desc. in bytes
- `name` (const char*) - extension name. Copied for the process lifetime, retaining at most 15 bytes plus NUL.
- `app_initialize` (FExtensionAppInitialize) - app-init function. May be null
- `app_finalize` (FExtensionAppFinalize) - app-final function. May be null
- `initialize` (FExtensionInitialize) - init function. May not be 0
- `finalize` (FExtensionFinalize) - finalize function. May not be 0
- `update` (FExtensionUpdate) - update function. May be null
- `on_event` (FExtensionOnEvent) - event callback function. May be null

### ExtensionRegisterDesc
*Type:* FUNCTION
Internal function used by the three-argument DM_DECLARE_EXTENSION macro.
The descriptor storage and name must remain valid for the process lifetime.

**Parameters**

- `desc` (void*) - aligned descriptor buffer
- `desc_size` (uint32_t) - descriptor buffer size in bytes
- `name` (const char*) - extension name
- `register_fn` (FExtensionRegister) - configuration callback
- `unregister_fn` (FExtensionUnregister) - cleanup callback, or null

### ExtensionRegisteriOSUIApplicationDelegate
*Type:* FUNCTION
Register an iOS application delegate for process-level callbacks such as launch
and remote notification registration. Multiple delegates are supported (Max 32).
Use application:willFinishLaunchingWithOptions: and
application:didFinishLaunchingWithOptions: for launch. The older
applicationDidFinishLaunching: callback is not synthesized.
Defold uses the UIScene lifecycle. Application activity, URL and user activity
callbacks are not forwarded from scenes; use ExtensionRegisteriOSUISceneDelegate.
The game window is created after application launch. Use scene connection to
access it, and scene connection options for cold-launch URLs and user activities.
application:supportedInterfaceOrientationsForWindow: can override the game's
orientation settings, including on iOS 27 and later. The last nonzero mask
containing only valid UIInterfaceOrientationMask bits in delegate dispatch
order is used. Invalid masks are ignored. The application, scene, and root
view controller share this policy, including during full-screen presentations.
The game's default mask comes from the DefoldSupportedInterfaceOrientations
Info.plist array, with DefoldSupportedInterfaceOrientations~ipad taking
precedence on iPad. If neither contains usable orientations, Defold falls back
to UISupportedInterfaceOrientations~ipad on iPad, then
UISupportedInterfaceOrientations. Arrays contain UIKit orientation names such
as UIInterfaceOrientationPortrait. The default policy excludes upside-down
portrait on iPhone. If no array is usable, all device-supported orientations
are allowed. The built-in manifest keeps the UIKit arrays broad and uses the
Defold array for the game's orientation settings.
UIKit may ignore orientation restrictions, including on iPhone Duo's inner
display. Games must still handle window size changes.
Register before scene connection to affect the initial orientation.
To update the policy after scene connection, call
setNeedsUpdateOfSupportedInterfaceOrientations on the root view controller
(iOS 16+) or attemptRotationToDeviceOrientation (iOS 15).

**Notes**

- Register before UIApplicationMain to receive launch callbacks. Registration
does not retain the delegate; keep it alive until it is unregistered.
This function is only available on iOS. [icon:ios]

**Parameters**

- `delegate` (void*) - An id<UIApplicationDelegate>.

### ExtensionRegisteriOSUISceneDelegate
*Type:* FUNCTION
Register an iOS scene observer. Multiple delegates are supported (Max 32).
Defold owns the single game window and its scene configuration. Registered
observers receive scene connection/disconnection, activation/deactivation,
foreground/background, openURLContexts, continueUserActivity,
willContinueUserActivityWithType, didFailToContinueUserActivityWithType:error:
and didUpdateUserActivity callbacks. Other optional delegate methods are not
forwarded. No legacy UIApplicationDelegate callbacks are synthesized.
Register before UIApplicationMain (for example in a static constructor) to
receive the initial scene connection. Extension app-initialize is too late.
Cold-launch URLs, user activities and notification responses are available in
UISceneConnectionOptions. Scene connection may precede Lua initialization;
extensions must retain any data they need to deliver to Lua later.

**Notes**

- Register and unregister on the main thread. Registration does not retain
the delegate; keep it alive until unregistering. Each event retains a snapshot
of its observers, so unregistering during delivery affects subsequent events.
Duplicate registrations are ignored. Late registration does not replay events.
This function is only available on iOS. [icon:ios]

**Parameters**

- `delegate` (void*) - An id<UISceneDelegate>.

**Examples**

```
// myextension_ios.mm
@interface MySceneDelegate : NSObject
- (void)scene:(UIScene*)scene willConnectToSession:(UISceneSession*)session options:(UISceneConnectionOptions*)options;
- (void)scene:(UIScene*)scene openURLContexts:(NSSet*)contexts;
@end

struct MySceneDelegateRegistration
{
    MySceneDelegate* m_Delegate;
    MySceneDelegateRegistration()
    {
        m_Delegate = [[MySceneDelegate alloc] init];
        dmExtension::RegisteriOSUISceneDelegate(m_Delegate);
    }
    ~MySceneDelegateRegistration()
    {
        dmExtension::UnregisteriOSUISceneDelegate(m_Delegate);
        [m_Delegate release];
    }
};
MySceneDelegateRegistration g_MySceneDelegateRegistration;

```

### ExtensionResult
*Type:* ENUM
Result enumeration.

**Members**

- `EXTENSION_RESULT_OK`
- `EXTENSION_RESULT_INIT_ERROR`

### ExtensionSetAppFinalizeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionAppFinalize) - callback, or null

### ExtensionSetAppInitializeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionAppInitialize) - callback, or null

### ExtensionSetEventFn
*Type:* FUNCTION
Call only from the register callback. One handler receives all generic
events; use the callback's event_id to select events. No event-name argument
or per-event registration is needed. Passing null clears it.
Registration resets on engine reboot; no event is replayed to a late receiver.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionEventCallback) - callback, or null

### ExtensionSetFinalizeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionFinalize) - callback, or null

### ExtensionSetInitializeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionInitialize) - callback, or null

### ExtensionSetPostRenderFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.
Delivery requires successful AppInitialize, or no AppInitialize callback, and
stops before AppFinalize. It does not require an Initialize callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionCallback) - callback, or null

### ExtensionSetPreRenderFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.
Delivery requires successful AppInitialize, or no AppInitialize callback, and
stops before AppFinalize. It does not require an Initialize callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionCallback) - callback, or null

### ExtensionSetUpdateFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.
Updates begin after successful engine initialization and stop before Finalize,
even when no Initialize or Finalize callback is configured.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionUpdate) - callback, or null

### ExtensionSetUserData
*Type:* FUNCTION
Call only from the register callback. The engine borrows this pointer;
it does not allocate, copy or free the memory. Passing null clears it.
Retrieve it from callback parameters with ExtensionParamsGetUserData or
ExtensionAppParamsGetUserData, and from the unregister callback with
ExtensionGetUserData. Keep it valid through all callbacks, then release
it in unregister. If registration fails, release it before returning because
unregister is not called. The pointer resets to null before each registration
and after unregister, including engine reboot.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle
- `user_data` (void*) - extension-owned pointer, or null

### ExtensionUnregisteriOSUIApplicationDelegate
*Type:* FUNCTION
Deregister a previously registered iOS application delegate.
This function is only available on iOS.

**Parameters**

- `delegate` (void*) - An id<UIApplicationDelegate>.

### ExtensionUnregisteriOSUISceneDelegate
*Type:* FUNCTION
Deregister a previously registered iOS scene observer on the main thread.
This function is only available on iOS.

**Parameters**

- `delegate` (void*) - An id<UISceneDelegate>.

### FCallback
*Type:* TYPEDEF
Callback typedef for functions passed to RegisterCallback().

**Parameters**

- `params` (Params)

**Returns**

- `return` (Result)

### FEventCallback
*Type:* TYPEDEF
Synchronous delivery on the engine thread, after successful AppInitialize (or
when it is omitted) until that extension's AppFinalize begins. Engine Initialize is not required:
window events and cleanup after a failed initialization may have partial contexts.
Engine-owned registry entries are cleared as their contexts are destroyed;
Lua and resource-factory parameters can be null during application finalization.
Event dispatch is not thread-safe. Publish events only on the engine thread.
Callbacks run synchronously on the calling thread; dispatch
does not marshal calls from worker threads. Nested dispatch on the same
engine thread is supported.
One catch-all callback receives every generic event. Parameters and data are
borrowed for this call only. Inspect event_id to choose which events to handle;
no per-event registration is required. Payload-free events pass null data and
data_size zero. Receivers interpret data according to the event's documented
payload type and size. Delivery order between extensions is unspecified.
All events are broadcasts; every eligible handler is called
and events cannot be consumed. Extensions can publish custom events through
BroadcastEvent. Ignore ids you do not recognize.
Built-in engine event definitions are available in
.

**Parameters**

- `params` (Params*) - callback parameters; available contexts depend on lifecycle phase
- `event_id` (dmhash_t) - event name hash
- `data` (const void*) - immutable borrowed payload, or null
- `data_size` (uint32_t) - payload size in bytes; zero for payload-free events

### FExtensionAppFinalize
*Type:* TYPEDEF
Callback when the app is being finalized

**Parameters**

- `params` (ExtensionAppParams)

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK if all went ok

### FExtensionAppInitialize
*Type:* TYPEDEF
Callback when the app is being initialized. Called before FExtensionInitialize

**Notes**

- There is no guarantuee of initialization order. If an extension requires another extension to be initialized,
      that should be handled in [ref:FExtensionInitialize].

**Parameters**

- `params` (ExtensionAppParams)

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK if all went ok

### FExtensionCallback
*Type:* TYPEDEF
Callback typedef for functions passed to RegisterCallback().

**Parameters**

- `params` (ExtensionParams)

**Returns**

- `return` (ExtensionResult)

### FExtensionEventCallback
*Type:* TYPEDEF
Synchronous delivery on the engine thread, after successful AppInitialize (or
when it is omitted) until that extension's AppFinalize begins. Engine Initialize is not required:
window events and cleanup after a failed initialization may have partial contexts.
Engine-owned registry entries are cleared as their contexts are destroyed;
Lua and resource-factory parameters can be null during application finalization.
Event dispatch is not thread-safe. Publish events only on the engine thread.
Callbacks run synchronously on the calling thread; dispatch
does not marshal calls from worker threads. Nested dispatch on the same
engine thread is supported.
One catch-all callback receives every generic event. Parameters and data are
borrowed for this call only. Inspect event_id to choose which events to handle;
no per-event registration is required. Payload-free events pass null data and
data_size zero. Receivers interpret data according to the event's documented
payload type and size. Delivery order between extensions is unspecified.
All events are broadcasts; every eligible handler is called
and events cannot be consumed. Extensions can publish custom events through
ExtensionBroadcastEvent. Ignore ids you do not recognize.
Built-in engine event definitions are available in
.

**Parameters**

- `params` (ExtensionParams*) - callback parameters; available contexts depend on lifecycle phase
- `event_id` (dmhash_t) - event name hash
- `data` (const void*) - immutable borrowed payload, or null
- `data_size` (uint32_t) - payload size in bytes; zero for payload-free events

### FExtensionFinalize
*Type:* TYPEDEF
Calls for the finalization of an extension

**Notes**

- All extensions will be called with `FExtensionFinalize` before moving on to the next step, the [ref:FExtensionAppFinalize]

**Parameters**

- `params` (ExtensionParams)

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK if all went ok

### FExtensionInitialize
*Type:* TYPEDEF
Callback after all extensions have been called with FExtensionAppInitialize

**Parameters**

- `params` (ExtensionParams)

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK if all went ok

### FExtensionOnEvent
*Type:* TYPEDEF
Receives an event from the engine

**Notes**

- Deprecated. Use FExtensionEventCallback with ExtensionSetEventFn. A warning is logged once per registered legacy handler.

**Parameters**

- `params` (ExtensionParams)
- `event` (ExtensionEvent) - The current event

### FExtensionRegister
*Type:* TYPEDEF
Called before any AppInitialize on each engine creation. Set the extension's
lifecycle callbacks through the ExtensionSet*Fn functions. Callbacks not
set are optional. An update-only extension does not need an Initialize callback.
If registration fails, release any partially created state
before returning; unregister is called only after successful registration.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK on success

### FExtensionUnregister
*Type:* TYPEDEF
Called after all AppFinalize callbacks for each successfully registered extension,
including when a later initialization callback failed. The handle remains
valid for this call. Release registration-owned state here.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK on success

### FExtensionUpdate
*Type:* TYPEDEF
Updates an extension. Called for each game frame.

**Parameters**

- `params` (ExtensionParams)

**Returns**

- `result` (ExtensionResult) - EXTENSION_RESULT_OK if all went ok

### FRegister
*Type:* TYPEDEF
Called before any AppInitialize on each engine creation. Set the extension's
lifecycle callbacks through the Set*Fn functions. Callbacks not
set are optional. An update-only extension does not need an Initialize callback.
If registration fails, release any partially created state
before returning; unregister is called only after successful registration.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle

**Returns**

- `result` (Result) - RESULT_OK on success

### FUnregister
*Type:* TYPEDEF
Called after all AppFinalize callbacks for each successfully registered extension,
including when a later initialization callback failed. The handle remains
valid for this call. Release registration-owned state here.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle

**Returns**

- `result` (Result) - RESULT_OK on success

### GetUserData
*Type:* FUNCTION
Use during register or unregister to retrieve the pointer associated with
this extension by SetUserData. The extension owns the memory.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle

**Returns**

- `user_data` (void*) - this extension's user data, or null

### HExtension
*Type:* TYPEDEF
Opaque extension configuration handle. Borrowed during the register and
unregister callbacks; do not retain it. Configure callbacks only in register.

### HExtension
*Type:* TYPEDEF
Opaque extension configuration handle. Borrowed during the register and
unregister callbacks; do not retain it. Configure callbacks only in register.

### Param
*Type:* ENUM
Parameters available through ParamsGetFloat.

**Members**

- `PARAM_DT` - engine update delta time

### Params
*Type:* STRUCT
Parameters for an extension's engine lifecycle, update, render and event callbacks.

**Members**

- `m_ConfigFile` (HConfigFile) - The game project settings (including overrides and plugins)
- `m_ResourceFactory` (HResourceFactory) - The game resource factory / repository
- `m_L` (lua_State*) - The Lua state.

### ParamsFinalize
*Type:* FUNCTION
Finalizes an extension  params struct (deallocates internal memory)

**Parameters**

- `app_params` (Params*) - the params

### ParamsGetContext
*Type:* FUNCTION
Gets a context using a specified name hash

**Notes**

- Deprecated. Use [ref:ContextRegistryGetByHash] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (Params) - the params
- `name_hash` (dmhash_t) - the context name hash

**Returns**

- `context` (void*) - The context, if it exists

### ParamsGetContextByName
*Type:* FUNCTION
Gets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistryGet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (Params) - the params
- `name` (const char*) - the context name

**Returns**

- `context` (void*) - The context, if it exists

### ParamsGetContextRegistry
*Type:* FUNCTION
Gets the context registry used by the extension params.

**Parameters**

- `params` (Params*) - the params

**Returns**

- `context_registry` (HContextRegistry) - the context registry

### ParamsGetFloat
*Type:* FUNCTION
Gets a float from the extension callback parameters.
Supported parameters:

Parameter
Description

PARAM_DT
Current engine update delta in seconds, before collection-proxy time scaling. Zero outside the extension update callback.

**Parameters**

- `params` (const Params*) - valid parameters for the current callback
- `param` (Param) - parameter to read, for example <code>PARAM_DT</code>
- `out_value` (float*) - output value; left unchanged if the parameter is unsupported

**Returns**

- `result` (bool) - true if the parameter is supported, otherwise false

### ParamsGetUserData
*Type:* FUNCTION
Returns the pointer associated with this extension by SetUserData
during Initialize, Update, Finalize, pre/post-render and event callbacks.
Nested callback delivery restores the outer callback's pointer on return.
Returns null if no pointer was set or outside an extension callback.
The extension owns the memory; do not retain the borrowed parameters.

**Parameters**

- `params` (const Params*) - valid callback parameters

**Returns**

- `user_data` (void*) - this extension's user data, or null

### ParamsInitialize
*Type:* FUNCTION
Initializes an extension params struct
NOTE: this is an opaque struct, do not use it's members directly!

**Parameters**

- `app_params` (Params*) - the params

### ParamsSetContext
*Type:* FUNCTION
Sets a context using a specified name

**Notes**

- Deprecated. Use [ref:ContextRegistrySet] on [ref:HContextRegistry] instead.

**Parameters**

- `params` (Params) - the params
- `name` (const char*) - the context name
- `context` (void*) - the context

**Returns**

- `result` (int) - 0 if successful

### RegisterCallback
*Type:* FUNCTION
Generated from ExtensionRegisterCallback

### RegisteriOSUIApplicationDelegate
*Type:* FUNCTION
Register an iOS application delegate for process-level callbacks such as launch
and remote notification registration. Multiple delegates are supported (Max 32).
Use application:willFinishLaunchingWithOptions: and
application:didFinishLaunchingWithOptions: for launch. The older
applicationDidFinishLaunching: callback is not synthesized.
Defold uses the UIScene lifecycle. Application activity, URL and user activity
callbacks are not forwarded from scenes; use RegisteriOSUISceneDelegate.
The game window is created after application launch. Use scene connection to
access it, and scene connection options for cold-launch URLs and user activities.
application:supportedInterfaceOrientationsForWindow: can override the game's
orientation settings, including on iOS 27 and later. The last nonzero mask
containing only valid UIInterfaceOrientationMask bits in delegate dispatch
order is used. Invalid masks are ignored. The application, scene, and root
view controller share this policy, including during full-screen presentations.
The game's default mask comes from the DefoldSupportedInterfaceOrientations
Info.plist array, with DefoldSupportedInterfaceOrientations~ipad taking
precedence on iPad. If neither contains usable orientations, Defold falls back
to UISupportedInterfaceOrientations~ipad on iPad, then
UISupportedInterfaceOrientations. Arrays contain UIKit orientation names such
as UIInterfaceOrientationPortrait. The default policy excludes upside-down
portrait on iPhone. If no array is usable, all device-supported orientations
are allowed. The built-in manifest keeps the UIKit arrays broad and uses the
Defold array for the game's orientation settings.
UIKit may ignore orientation restrictions, including on iPhone Duo's inner
display. Games must still handle window size changes.
Register before scene connection to affect the initial orientation.
To update the policy after scene connection, call
setNeedsUpdateOfSupportedInterfaceOrientations on the root view controller
(iOS 16+) or attemptRotationToDeviceOrientation (iOS 15).

**Notes**

- Register before UIApplicationMain to receive launch callbacks. Registration
does not retain the delegate; keep it alive until it is unregistered.
This function is only available on iOS. [icon:ios]

**Parameters**

- `delegate` (void*) - An id<UIApplicationDelegate>.

### RegisteriOSUISceneDelegate
*Type:* FUNCTION
Register an iOS scene observer. Multiple delegates are supported (Max 32).
Defold owns the single game window and its scene configuration. Registered
observers receive scene connection/disconnection, activation/deactivation,
foreground/background, openURLContexts, continueUserActivity,
willContinueUserActivityWithType, didFailToContinueUserActivityWithType:error:
and didUpdateUserActivity callbacks. Other optional delegate methods are not
forwarded. No legacy UIApplicationDelegate callbacks are synthesized.
Register before UIApplicationMain (for example in a static constructor) to
receive the initial scene connection. Extension app-initialize is too late.
Cold-launch URLs, user activities and notification responses are available in
UISceneConnectionOptions. Scene connection may precede Lua initialization;
extensions must retain any data they need to deliver to Lua later.

**Notes**

- Register and unregister on the main thread. Registration does not retain
the delegate; keep it alive until unregistering. Each event retains a snapshot
of its observers, so unregistering during delivery affects subsequent events.
Duplicate registrations are ignored. Late registration does not replay events.
This function is only available on iOS. [icon:ios]

**Parameters**

- `delegate` (void*) - An id<UISceneDelegate>.

**Examples**

```
// myextension_ios.mm
@interface MySceneDelegate : NSObject
- (void)scene:(UIScene*)scene willConnectToSession:(UISceneSession*)session options:(UISceneConnectionOptions*)options;
- (void)scene:(UIScene*)scene openURLContexts:(NSSet*)contexts;
@end

struct MySceneDelegateRegistration
{
    MySceneDelegate* m_Delegate;
    MySceneDelegateRegistration()
    {
        m_Delegate = [[MySceneDelegate alloc] init];
        dmExtension::RegisteriOSUISceneDelegate(m_Delegate);
    }
    ~MySceneDelegateRegistration()
    {
        dmExtension::UnregisteriOSUISceneDelegate(m_Delegate);
        [m_Delegate release];
    }
};
MySceneDelegateRegistration g_MySceneDelegateRegistration;

```

### Result
*Type:* ENUM
Result enumeration.

**Members**

- `RESULT_OK`
- `RESULT_INIT_ERROR`

### SetAppFinalizeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionAppFinalize) - callback, or null

### SetAppInitializeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionAppInitialize) - callback, or null

### SetEventFn
*Type:* FUNCTION
Call only from the register callback. One handler receives all generic
events; use the callback's event_id to select events. No event-name argument
or per-event registration is needed. Passing null clears it.
Registration resets on engine reboot; no event is replayed to a late receiver.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FEventCallback) - callback, or null

### SetFinalizeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionFinalize) - callback, or null

### SetInitializeFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionInitialize) - callback, or null

### SetPostRenderFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.
Delivery requires successful AppInitialize, or no AppInitialize callback, and
stops before AppFinalize. It does not require an Initialize callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FCallback) - callback, or null

### SetPreRenderFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.
Delivery requires successful AppInitialize, or no AppInitialize callback, and
stops before AppFinalize. It does not require an Initialize callback.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FCallback) - callback, or null

### SetUpdateFn
*Type:* FUNCTION
Call only from the register callback. Passing null clears the callback.
Updates begin after successful engine initialization and stop before Finalize,
even when no Initialize or Finalize callback is configured.

**Parameters**

- `extension` (HExtension) - extension configuration handle
- `fn` (FExtensionUpdate) - callback, or null

### SetUserData
*Type:* FUNCTION
Call only from the register callback. The engine borrows this pointer;
it does not allocate, copy or free the memory. Passing null clears it.
Retrieve it from callback parameters with ParamsGetUserData or
AppParamsGetUserData, and from the unregister callback with
GetUserData. Keep it valid through all callbacks, then release
it in unregister. If registration fails, release it before returning because
unregister is not called. The pointer resets to null before each registration
and after unregister, including engine reboot.

**Parameters**

- `extension` (HExtension) - borrowed extension configuration handle
- `user_data` (void*) - extension-owned pointer, or null

### UnregisteriOSUIApplicationDelegate
*Type:* FUNCTION
Deregister a previously registered iOS application delegate.
This function is only available on iOS.

**Parameters**

- `delegate` (void*) - An id<UIApplicationDelegate>.

### UnregisteriOSUISceneDelegate
*Type:* FUNCTION
Deregister a previously registered iOS scene observer on the main thread.
This function is only available on iOS.

**Parameters**

- `delegate` (void*) - An id<UISceneDelegate>.
