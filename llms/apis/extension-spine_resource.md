# extension-spine

**Namespace:** `resource`
**Language:** Lua
**Type:** Extension

Functions for creating Spine resources dynamically

## API

### resource.create_spinescene
*Type:* FUNCTION
Creates a spinescene resource (.spinescenec) from runtime data. Creates a Spine scene resource dynamically at runtime. This allows loading Spine animations from data rather than pre-built assets. The atlas path must reference a compiled `.texturesetc` resource. The created spinescene is tracked for cleanup when the collection unloads; internal intermediate JSON is removed automatically.

**Parameters**

- `path` (string) - The target resource path. Must end with .spinescenec
- `options` (table) - Table with fields
  - `spine_data` (string) - JSON bytes of the Spine skeleton
  - `atlas_path` (string) - Path to the compiled atlas resource (.texturesetc)

**Examples**

```
function init(self)
    -- Load Spine JSON data
    local json = sys.load_resource("/data/character.spinejson")

    -- Create spinescene dynamically
    local scene = resource.create_spinescene("/dyn/character.spinescenec", {
        spine_data = json,
        atlas_path = "/textures/character.a.texturesetc"
    })

    go.set("/gui#swap", "spine_scene", scene, { key = "spineboy" })
  -- It's posisble to set from gui component itself as well:
  -- gui.set(msg.url(), "spine_scene", scene, { key = "spineboy" })
end

```
