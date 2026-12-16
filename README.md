# TTR-Beta
 
Code for my game [Teapot Tycoon Remastered](https://www.roblox.com/games/13462285447/Teapot-Tycoon-Remastered-version-1-25)

## Studio workflow

Open a local copy of the existing Teapot Tycoon Remastered place in Studio.
Run `rojo serve` from this repository and connect with the Studio plugin.
This project syncs the Server, Shared, and Client code trees. The map, plot
placeholders, UI, models, remotes, and other Studio dependencies come from
the local place. Use a disposable copy to verify a sync before updating any
shared place.

`rojo build -o TTR-code-check.rbxlx` validates the Rojo code tree. The output
requires the local place dependencies to run the game.
