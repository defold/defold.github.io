# extension-odin

**Namespace:** `odin`
**Language:** Lua
**Type:** Extension

Functions and constants for interacting with ODIN Voice

## API

### odin.init
*Type:* FUNCTION
Initialize ODIN Voice and register the listener.

**Parameters**

- `listener` (function) - Called as listener(self, event, data, nil) on the Defold update thread.

**Returns**

- `boolean`

### odin.create_room
*Type:* FUNCTION
Start joining a room. Wait for the Joined room update before sending.

**Parameters**

- `room_id` (string) - Id of the room to join
- `user_id` (string) - Id of the user
- `access_key` (string) - The access key used when generating a token for room access. Will use odin.access_key if none is provided.

**Returns**

- `boolean`

### odin.close_room
*Type:* FUNCTION
Close/leave a previously created/joined room.

**Returns**

- `boolean`

### odin.send
*Type:* FUNCTION
Send a reliable message. True means the SDK accepted the command.

**Parameters**

- `data` (string) - Bytes to send, including binary strings.
- `target_peer_ids` (table) - Array of unsigned 32-bit peer IDs. Omit to send to all peers.

**Returns**

- `boolean`
