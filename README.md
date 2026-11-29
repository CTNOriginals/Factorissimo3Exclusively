# Factorissimo 3 Exclusively

A scenario that starts you on a [Factorissimo 3](https://mods.factorio.com/mod/factorissimo-2-notnotmelon) factory floor with nothing outside of it.

Inspired by [this video](https://www.youtube.com/watch?v=maxsZF-rsb4).

Screenshots of the scenario, at the start and early in the game (click for full size):

[![The empty factory floor at the start](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/preview/factory-floor.jpg)](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/factory-floor.png) [![The factory floor early in the game](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/preview/early-game.jpg)](https://raw.githubusercontent.com/CTNOriginals/Factorissimo3Exclusively/stable/screenshots/early-game.png)

## Features

- Start on a floor that copies the biggest factory building, with nothing else in the world
- Factories built on that floor need no recursion research, since it is not a real factory. Deeper nesting follows Factorissimo's rules
- Resources come in through the gaps in the walls, chosen with the combinator just outside each gap
- Items are fed onto belts, fluids into pipes
- A picker that only offers the basic resources, anything else is cleared from the combinators
- Uranium ore needs sulfuric acid, like mining it does: picking it builds pipes around the combinator to deliver it to
- Oil processing and uranium processing, which normally need the resource mined, are researched by storing it instead
- Crude oil and uranium ore become available once those technologies can be researched

## Usage

1. Start a new game from the **Factorissimo 3 Exclusively** scenario
2. Place a belt or pipe on a gap in the factory wall
3. Open the combinator just outside that gap and pick an ore or fluid

Switch the combinator off or clear it to stop the input.

For uranium ore, also deliver sulfuric acid: pipes are built around the combinator, with a pipe to ground on each side facing the factory. Connect to either one with a pipe to ground inside the wall. Every ore that comes in uses 1 acid.

### Research

Mining crude oil and uranium ore is impossible in here, so the technologies that need it ask for the resource to be stored instead. The goal and its progress are shown in the top left while the technology is available:

| Technology         | Goal                                    |
| ------------------ | --------------------------------------- |
| Oil processing     | Store 50,000 crude oil in storage tanks |
| Uranium processing | Store 500 uranium ore in chests         |

The research screen still shows the vanilla requirement, since that text can only be changed for every game.

## Optional mods

- [Personal Transformer2](https://mods.factorio.com/mod/PersonalTransformer2) charges armor from the power network you stand in, on the main floor and inside factories. Portable solar panels do not work in here, so this is the way to power armor. It unlocks with chemical science.

## Configuration

The allowed resources, feed rates, fluid costs, research goals and spawn point are in [`shared/config.lua`](https://github.com/CTNOriginals/Factorissimo3Exclusively/blob/stable/src/shared/config.lua). A game keeps the scripts it was started with, so changes only apply to new games.

## Development

```bash
git clone --recursive https://github.com/CTNOriginals/Factorissimo3Exclusively.git
```

- Copy `.env.example` to `.env` and fill in the paths
- Run `make help` to see the available commands

Requires `make`, `git` and `awk`. `make package` uses `zip`, or the `tar.exe` that comes with Windows when `zip` is missing.

### Editing the map

The map editor only opens scenarios from the user scenarios folder, and saving writes its loaded copy of the scripts back there. So the map is edited in a copy, and only the map files are brought back into `src`:

1. `make edit` copies the scenario to the user scenarios folder
2. Open and save it in the map editor
3. `make pull` copies the saved map back into `src`

Inside the editor, these commands set up the map:

- `/setup-floor` builds the main factory floor with its power pole and input combinators, after clearing the area
- `/setup-inputs` places an input combinator behind every wall gap of the floor or factory you are standing in

## Known issues

- The main floor imitates a factory but is not one: it follows the lights and greenhouse upgrades, but does not get the construction robots Factorissimo gives its factories.
- Solar panels only work after the greenhouse upgrade, which only exists with Space Age, like inside Factorissimo's factories. Factories built on the floor then get a quarter of the planet's solar power instead of half. This includes portable solar panels in armor, see Optional mods above.
- Not tested with Space Age. It may work, but other planets and space platforms are untested.
- Not tested in multiplayer.
- Inputs always feed normal quality resources.
- Splitters on a wall gap are not fed, use a belt, underground belt or loader instead.
- Two uranium inputs only a few tiles apart can end up sharing their sulfuric acid, since the pipes behind them connect.
- A combinator without a resource is only picked up again when its window is closed, so a resource set on it some other way (by a script or a logistic group edit) is not fed until then.

## AI disclosure

This project was built together with an AI assistant, as one long, continuous back and forth rather than a single generated result. The idea, the design of each feature and the project structure are my own: I decided what to build and how it should play, and the AI wrote most of the code to those directions. Every change was reviewed and tested in game by me, and many were sent back with fixes or a different approach. The map itself, the balancing and the decisions on what to keep were done by hand.

The AI also did not work from scratch. The project structure, the make tooling (including the log filter) and the code style all come from my own [Color Coded Combinators](https://github.com/CTNOriginals/ColorCodedCombinators) mod, and the code here was written to follow it. That way this project builds on my own earlier work rather than on code taken from others.

## License

BSD 3-Clause, see [LICENSE.md](https://github.com/CTNOriginals/Factorissimo3Exclusively/blob/stable/LICENSE.md)
