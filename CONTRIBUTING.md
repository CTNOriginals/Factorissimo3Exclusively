# Contributing

How to set up, test, release and configure this mod.

## Setup

```bash
git clone --recursive https://github.com/CTNOriginals/Factorissimo3Exclusively.git
```

- Copy `.env.example` to `.env` and fill in the paths
- Run `make help` to see the available commands

Requires `make`, `git` and `awk`. `make package` uses `zip`, or the `tar.exe` that comes with Windows when `zip` is missing.

## Tests

The tests in `tests/headless` run the scenario headless with [factorio-headless](https://github.com/CTNOriginals/factorio-headless), the `.factorio-headless` submodule. Its settings for this mod are in `factorio-headless.json`. It needs [Go](https://go.dev/dl/) 1.27.1 or newer, and `FACTORIO_HEADLESS_DATA` in `.env`: a folder outside the project where the runs write their config, logs and mods.

- `make test` runs all the tests.
- `make headless` opens its shell, to run single tests like `test floor --without space-age` or a local server with `server`.

`sandbox_destroy` needs Blueprint Sandboxes and flib in the mods folder, run it with `test sandbox_destroy --with blueprint-sandboxes,flib`.

## Layout

`src` is the mod as it ships: a build copies it, adds the license and the readme, and fills in the version.

| Path                                         | Holds                                                                  |
| -------------------------------------------- | ---------------------------------------------------------------------- |
| `src/scenario.lua`, `src/runtime`, `src/shared` | All the code                                                        |
| `src/locale`                                 | The strings of the mod                                                 |
| `src/data.lua`, `src/data-final-fixes.lua`    | The prototypes, and what lightning leaves alone                        |
| `src/scenarios/factorissimo3-exclusively`    | The scenario: a loader, the map, the preview image and its own strings |

A save keeps a copy of the scenario's scripts and locale, which updating the mod leaves as they were. So the scenario's `control.lua` only runs `src/scenario.lua`, and all code lives outside of the scenario folder. Keep it that way, anything else in there is stuck in the games already started. Saved games require `scenario.lua` by its path, so it does not move or get renamed.

The scenario's `locale` folder only holds what is read from there: its name and description in the menu, and the messages of the freeplay script. Every other string goes in `src/locale`.

The mod's code must only run in games started from the scenario, so keep `src` itself without a `control.lua` or `migrations` folder. Its prototypes and locale are loaded in every game though, so give new names there a prefix, like the `f3e-` locale sections.

A change that needs a running game to be adjusted gets a step at the end of the list in `src/runtime/migrations/init.lua`. A step has to be safe to run twice. Steps run when the mod version changed, which also goes for the scenario map: it carries the storage it was saved with.

## Changelog

Changes go into the entry at the top of `src/changelog.txt`, which has `Version: $(VERSION)` until it is released. Builds fill in the current version. Leave the placeholder in place, releasing replaces it.

## Releasing

Merge into `stable`, check it out, pull, and run one of:

| Command              | Releases                                       |
| -------------------- | ---------------------------------------------- |
| `make release-patch` | The last patch number plus the commits since it |
| `make release-minor` | The next minor version                         |
| `make release-major` | The next major version                         |

That heads the unreleased entry with the version and date, commits and tags it, starts the next entry, pushes `stable` with the tag and publishes the GitHub release. It needs `gh`, logged in.

GitHub writes the release notes from the pull requests merged since the previous release, so open a pull request for anything that should be listed in them.

Merge `stable` back into `dev` right afterwards. A changelog line added on `dev` before that is merged into the released entry without a conflict.

If the push or the publishing failed, the version is already committed and tagged, so do not run it again: push `stable` with the tag, then run `make release`, which publishes the latest tag.

## Editing the map

The map editor only opens scenarios from the user scenarios folder, and saving writes its loaded copy of the scripts back there. So the map is edited in a copy, and only the map files are brought back into the scenario folder in `src`:

1. `make edit` deploys the mod and copies the scenario to the user scenarios folder
2. Open and save it in the map editor
3. `make pull` copies the saved map back into the scenario folder

Inside the editor, these commands set up the map:

- `/setup-floor` builds the main factory floor with its power pole and input combinators, after clearing the area
- `/setup-inputs` places an input combinator behind every wall gap of the floor or factory you are standing in

## Configuration

The feed rates and spawn point are in [`shared/config.lua`](src/shared/config.lua). It is read every time a game is loaded, and an update of the mod replaces your changes.
