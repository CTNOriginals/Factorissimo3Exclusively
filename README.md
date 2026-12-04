# Factorissimo 3 Exclusively

A scenario that starts you on a [Factorissimo 3](https://mods.factorio.com/mod/factorissimo-2-notnotmelon) factory floor with nothing outside of it.

Inspired by [this video](https://www.youtube.com/watch?v=maxsZF-rsb4).

Screenshots of the scenario, at the start, early in the game and mid-game (click for full size):

[![The empty factory floor at the start](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/preview/factory-floor.jpg)](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/factory-floor.png) [![The factory floor early in the game](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/preview/early-game.jpg)](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/early-game.png) [![The factory floor mid-game](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/preview/mid-game.jpg)](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/mid-game.png)

## Features

- Start on a floor that copies the biggest factory building, with nothing else in the world
- Factories built on that floor need no recursion research, since it is not a real factory. Deeper nesting follows Factorissimo's rules
- Resources come in through the gaps in the walls, chosen with the combinator just outside each gap
- Items are fed onto belts, fluids into pipes
- A picker that only offers what the planet you are on gives, anything else is cleared from the combinators
- Resources unlock with the building that would harvest them
- Uranium ore needs sulfuric acid, like mining it does: picking it builds pipes around the combinator to deliver it to
- Research that normally needs something mined, like oil processing, is done as soon as its resource unlocks
- With Space Age, every planet has a floor of its own with its own resources, and space platforms work as usual

## Usage

1. Start a new game from the **Factorissimo 3 Exclusively** scenario
2. Place a belt or pipe on a gap in the factory wall
3. Open the combinator just outside that gap and pick an ore or fluid

Switch the combinator off or clear it to stop the input.

For uranium ore, also deliver sulfuric acid: pipes are built around the combinator, with a pipe to ground on each side facing the factory. Connect to either one with a pipe to ground inside the wall. Every ore that comes in uses 1 acid.

### Unlocking resources

The list is worked out from the game's prototypes, per planet, so resources that other mods add follow the same rules. A planet gives its resource deposits and the fluids of its tiles, plus what its trees, rocks, fish and plants give that cannot be made from the rest. A few exceptions are listed at the top of [`runtime/inputs/sources.lua`](https://github.com/CTNOriginals/Factorissimo3Exclusively/blob/stable/src/runtime/inputs/sources.lua).

| Resource                                       | Unlocks with                                                         |
| ---------------------------------------------- | -------------------------------------------------------------------- |
| Iron ore, copper ore, coal, stone, wood, fish  | Available from the start, since they can be gathered by hand         |
| Water                                          | The offshore pump (steam power)                                      |
| Crude oil                                      | The pumpjack (oil gathering)                                         |
| Uranium ore                                    | The electric mining drill together with uranium mining               |

Mining is impossible in here, so a technology that asks for something to be mined is researched as soon as the resource unlocks and its prerequisites are done, like oil processing and uranium processing.

### Space Age

A planet gets its floor when you first get there, with nothing outside of it, like the one you start on. The lights and greenhouse upgrades apply to every floor, except that Fulgora keeps its day and night, so lightning still powers it. Space platforms are left as the game makes them.

| Planet   | Inputs                                                                                                  |
| -------- | ------------------------------------------------------------------------------------------------------- |
| Nauvis   | The table above, and biter eggs                                                                         |
| Vulcanus | Coal, calcite, tungsten ore, stone, iron ore, copper ore, carbon, sulfur, sulfuric acid, lava           |
| Gleba    | Stone, wood, iron ore, copper ore, yumako, jellynut, water, and pentapod eggs                           |
| Fulgora  | Scrap, heavy oil                                                                                        |
| Aquilo   | Ice, lithium, crude oil, lithium brine, fluorine, ammoniacal solution                                   |

Pumpjacks and offshore pumps unlock the fluids like on Nauvis. No floor has enemies, so:

- Biter eggs are an input once biter egg handling is researched. It normally asks for a captured nest, and is researched as soon as its prerequisites are.
- Pentapod eggs are an input once the biochamber is researched.

Eggs still hatch, also on a belt that backs up, and what comes out can kill you. A floor is too small to get away from it, so respawning on a floor removes the enemies there, including a nest left by a captive spawner that rotted.

## Updating

Update the mod and load your game: the scripts run from the mod, and the game is brought up to date on loading. If something seems to have been missed, an admin can run `/f3e-resync` to do that again.

Games started on version 0.4.9 or earlier keep working, but a save keeps its own copy of the scripts it was started with, so they do not get new features.

## Optional mods

- [Personal Transformer2](https://mods.factorio.com/mod/PersonalTransformer2) charges armor from the power network you stand in, on the main floor and inside factories. Portable solar panels do not work in here, so this is the way to power armor. It unlocks with chemical science.

## Known issues

- The main floor imitates a factory but is not one: it follows the lights and greenhouse upgrades, but does not get the construction robots Factorissimo gives its factories.
- Solar panels only work after the greenhouse upgrade, which only exists with Space Age, like inside Factorissimo's factories. Factories built on the floor then get a quarter of the planet's solar power instead of half. This includes portable solar panels in armor, see Optional mods above.
- Space Age is covered by the headless tests, but has not been played through by hand.
- On Aquilo the floor freezes like the planet around it would, so buildings on it need heat.
- On Fulgora lightning strikes the floor as it does outside, so what you build needs lightning protection like any base there. Only the floor pole and the input combinators are left alone.
- Inputs always feed normal quality resources.
- Fluid resources that take a fluid to mine are fed for free. The base game has none.
- The unlocked resources are updated when research changes, so a recipe that another script enables on its own is only picked up with the next research.
- Splitters on a wall gap are not fed, use a belt, underground belt or loader instead.
- Two uranium inputs only a few tiles apart can end up sharing their sulfuric acid, since the pipes behind them connect.
- A combinator without a resource is only picked up again when its window is closed, so a resource set on it some other way (by a script or a logistic group edit) is not fed until then.

## AI disclosure

This project was built together with an AI assistant, as one long, continuous back and forth rather than a single generated result. The idea, the design of each feature and the project structure are my own: I decided what to build and how it should play, and the AI wrote most of the code to those directions. Every change was reviewed and tested in game by me, and many were sent back with fixes or a different approach. The map itself, the balancing and the decisions on what to keep were done by hand.

The AI also did not work from scratch. The project structure, the make tooling (including the log filter) and the code style all come from my own [Color Coded Combinators](https://github.com/CTNOriginals/ColorCodedCombinators) mod, and the code here was written to follow it. That way this project builds on my own earlier work rather than on code taken from others.

## License

BSD 3-Clause, see [LICENSE.md](https://github.com/CTNOriginals/Factorissimo3Exclusively/blob/stable/LICENSE.md)
