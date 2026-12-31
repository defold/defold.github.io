# Fusion Defold Intro

## Overview
Photon Fusion Defold brings scalable multiplayer networking to Defold as a drop-in native extension. It is built on top of the same battle-tested infrastructure that powers thousands of live titles across every major platform. You get room-based matchmaking, efficient state replication with late join support, forecast physics prediction and flexible RPCs. And better, everything is designed from the ground up to feel native to Defold's workflow.

## Simple Connection and Matchmaking
Getting players into the same session is the first challenge when creating a multiplayer game. Fusion handles this end to end: game clients connect to Photon Cloud's global network of region clusters, and get matched into a room instance, all done directly in Lua. Rooms are configurable with max player counts, custom properties and lobby filtering, so you can build anything from a quick-match to a private lobby system.

You do not need to provision or maintain any servers. Photon manages hosting, scaling and region routing worldwide.

See [Connection & Matchmaking](https://defold.com/llms/manuals/extension-photon-fusion/connection.md) for the full API.

```lua
fusion.on_event(function(self, event_id, data)
	if event_id == fusion.EVENT_CONNECTED then
		fusion.join_or_create_room("lobby")
	end
end)

fusion.connect("player_123", "eu")
```

## Shared Authority Replication
In traditional client-server networking, one player hosts and every other player depends on that host's connection and hardware. Fusion uses a **shared authority** model instead: every client owns and simulates its own objects locally, while the Photon Fusion server code maintains a stateful cache of the world. When a new player joins mid-match, they receive the state snapshot automatically, no manual state transfer code required.

Replication works at the property level. Fusion tracks individual values (position, health, score) and only distributes what has actually changed since the last update, keeping bandwidth low while keeping **per-object full consistency**. For larger worlds and more complex cases, **Area of Interest** filtering lets you work with dynamic spatial regions so clients only receive updates for nearby objects, scaling gracefully to dozens or even hundreds of players.

If you need extra security, you can even deploy **custom server-side plugins** that validate state changes before they reach other clients — useful for competitive games or anti-cheat.

See [Replication](https://defold.com/llms/manuals/extension-photon-fusion/replication.md) for details.

## Engine-First Integration
Fusion was designed with Defold's idioms in mind. You write gameplay code in Lua, load collections, spawn game objects and react to messages and callbacks exactly as you would in a single-player project.

Spawning networked objects follows the same pattern: register an existing game object as networked or spawn it from Fusion using `fusion.spawn()` and it will be created on every client in the same room.

The [Quick Start Guide](https://defold.com/llms/manuals/extension-photon-fusion/quick-start-guide.md) walks through a full example in under 10 minutes.

```lua
local factory_url = "example:/game#playerfactory"
local position = vmath.vector3(100, 100, 0)
local rotation = vmath.quat_rotation_z(math.rad(45))
local map = 1
local owner_mode = fusion.OWNERMODE_PLAYERATTACHED
local options = {}
local id = fusion.spawn(factory_url, position, rotation, map, owner_mode, options)
```

## Where to Go Next
* [Installation](https://defold.com/llms/manuals/extension-photon-fusion/installation.md) — Requirements and installation
* [Quick Start Guide](https://defold.com/llms/manuals/extension-photon-fusion/quick-start-guide.md) — Build a multiplayer demo in 10 steps
* [Connection](https://defold.com/llms/manuals/extension-photon-fusion/connection.md) — Initialization, rooms and signals
* [Replication](https://defold.com/llms/manuals/extension-photon-fusion/replication.md) — Authority, replication modes and properties
* [Spawning](https://defold.com/llms/manuals/extension-photon-fusion/spawning.md) — Dynamic networked objects and sub-objects
* [RPCs](https://defold.com/llms/manuals/extension-photon-fusion/rpcs.md) — Remote procedure calls
* [Physics Replication](https://defold.com/llms/manuals/extension-photon-fusion/physics-replication.md) — Forecast smoothing for rigid bodies
* [Large Scenes](https://defold.com/llms/manuals/extension-photon-fusion/large-scenes.md) - pre-placed networked nodes

* [Fusion Core docs](https://doc.photonengine.com/fusion-core/v3/fusion-core-intro) - The official Fusion C++ SDK documentation.

## Example
[Refer to the example project](https://github.com/defold/game-platformer-fusion) to see a complete example of how the integration works.
## API reference
[API Reference - fusion](https://defold.com/llms/apis/extension-photon-fusion_fusion.md)