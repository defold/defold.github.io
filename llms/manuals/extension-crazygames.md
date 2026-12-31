# Defold CrazyGames SDK extension API documentation

This extension provides a CrazyGames SDK integration for Defold. [CrazyGames](https://www.crazygames.com/) is a popular browser games platform. Submit your own games via [developer.crazygames.com](https://developer.crazygames.com/).

## Installation
To use CrazyGames SDK in your Defold project, add a version of the CrazyGames SDK extension to your `game.project` dependencies from the list of available [Releases](https://github.com/defold/extension-crazygames/releases). Find the version you want, copy the URL to ZIP archive of the release and add it to the project dependencies.

Select `Project->Fetch Libraries` once you have added the version to `game.project` to download the version and make it available in your project.

## Environment

The CrazyGames SDK is available when its environment is `"local"` or `"crazygames"`. On other domains it reports `"disabled"`; avoid calling SDK functionality there.

```lua
local environment = crazygames.get_environment()
if environment == "local" or environment == "crazygames" then
    -- CrazyGames SDK calls are safe here
end
```

## Modules

The SDK has the following modules:

* [`ad`](https://defold.com/llms/manuals/extension-crazygames/ad.md) - display video ads, detect adblockers
* [`banner`](https://defold.com/llms/manuals/extension-crazygames/banner.md) - display banners
* [`game`](https://defold.com/llms/manuals/extension-crazygames/game.md) - various game events
* [`user`](https://defold.com/llms/manuals/extension-crazygames/user.md) - for interacting with the currently logged in user
* [`data`](https://defold.com/llms/manuals/extension-crazygames/data.md) - store user data that persists across devices

The `user` module also has support for Xsolla token creation to perform [in-game purchases](https://defold.com/llms/manuals/extension-crazygames/in-game-purchases.md).

## Example

[Refer to the example project](https://github.com/defold/extension-crazygames/blob/master/example/crazygames.gui_script) to see a complete example of how the integration works.

## Quality Assurance Tool

You can use the CrazyGames QATool to test your SDK implementation. You can use the [standalone version](https://developer.crazygames.com/qatool) without creating a submission. With the QATool you can:

* Run your game as it would on CrazyGames.
* Try out the main different resolutions that are used on the site.
* Test all the SDK features that you implemented and get feedback about it.

## Source code

The source code is available on [GitHub](https://github.com/defold/extension-crazygames)
## API reference
[API Reference - crazygames](https://defold.com/llms/apis/extension-crazygames_crazygames.md)