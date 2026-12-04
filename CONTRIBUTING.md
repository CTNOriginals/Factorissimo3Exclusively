# Contribution Guidelines

First of all, thanks for taking the time and effort to read these guidelines and support the project, we appreciate all the help we can get and value any work that is put in.

## Set up

Create a new issue (from the [contribution issue template](https://github.com/CTNOriginals/Factorissimo3Exclusively/blob/stable/.github/ISSUE_TEMPLATE/contribution.md)) explaining your idea and how you are going to go about it.
You are expected to update this issue throughout your development to keep everyone informed of the state of your contribution,
think for example of an update where you had to pivot from one strategy to another as you realised it might be a better approach.
You may also create sub-issues under that initial contribution issue that further explain your process.

You will first have to create a fork of this repository,
make sure you fork the [dev branch](https://github.com/CTNOriginals/Factorissimo3Exclusively/tree/dev), this is the branch that is the most up to date out of all and the only one allowed to merge back into.
GitHub only copies the `stable` branch by default, so untick that option when forking.

### Development environment

```bash
git clone --recursive --branch dev https://github.com/<your-username>/Factorissimo3Exclusively.git
```

- Copy `.env.example` to `.env` and fill in the paths
- Run `make help` to see the available commands

Requires `make`, `git` and `awk`. `make package` uses `zip`, or the `tar.exe` that comes with Windows when `zip` is missing.

## Commits

Commits should be done for each group of changes you make,
all the changes in the commit have to be related to each other in a clear way and should not require a description as to why it relates to one another.

Prefer more commits over fewer, so make sure to commit often.
Keep the amount of changed files in one single commit as low as possible.

Always add a clear title to the commit that describes the change nicely and is not too generic, so it can be found in a huge list of other commits that may or may not be generic.
The title of the commit should be no longer than 40 characters at most (with some edge cases of course).

Every title has a type and a scope, written as `type(scope): lowercase subject`, for example `docs(readme): mid-game screenshot`.
The scope is the part of the project that the commit changes, like `readme`, `inputs` or `make`.

| Type     | Used for                                      |
| -------- | --------------------------------------------- |
| `feat`   | A new feature                                 |
| `func`   | New or changed behaviour of the mod           |
| `fix`    | A bug fix                                     |
| `refac`  | Restructuring that does not change behaviour  |
| `create` | Adding a new file or part of the project      |
| `edit`   | Changing existing content, like the map       |
| `docs`   | Documentation and the changelog               |
| `test`   | Tests                                         |
| `revert` | Undoing an earlier commit                     |
| `misc`   | Anything else                                 |

Describe the changes you make to the project clearly and in a concise way in the description of each commit you push.
Try to include issue references in the description that point to related issues once it also comes up in the description, for example: "The bug that was not a feature #123 has been patched".

## Style/Structure Guide

If you are unsure on how to style something, try to look around for some other code that may relate to what you are doing and try to copy the style it applies.

### Layout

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

### Editing the map

The map editor only opens scenarios from the user scenarios folder, and saving writes its loaded copy of the scripts back there. So the map is edited in a copy, and only the map files are brought back into the scenario folder in `src`:

1. `make edit` deploys the mod and copies the scenario to the user scenarios folder
2. Open and save it in the map editor
3. `make pull` copies the saved map back into the scenario folder

Inside the editor, these commands set up the map:

- `/setup-floor` builds the main factory floor with its power pole and input combinators, after clearing the area
- `/setup-inputs` places an input combinator behind every wall gap of the floor or factory you are standing in

### Configuration

The feed rates and spawn point are in [`shared/config.lua`](src/shared/config.lua). It is read every time a game is loaded, and an update of the mod replaces your changes.

## Tests

The tests in `tests/headless` run the scenario headless with [factorio-headless](https://github.com/CTNOriginals/factorio-headless), the `.factorio-headless` submodule. Its settings for this mod are in `factorio-headless.json`. It needs [Go](https://go.dev/dl/) 1.27.1 or newer, and `FACTORIO_HEADLESS_DATA` in `.env`: a folder outside the project where the runs write their config, logs and mods.

- `make test` runs all the tests.
- `make headless` opens its shell, to run single tests like `test floor --without space-age` or a local server with `server`.

`sandbox_destroy` needs Blueprint Sandboxes and flib in the mods folder, run it with `test sandbox_destroy --with blueprint-sandboxes,flib`.

## Changelog

Changes go into the entry at the top of `src/changelog.txt`, which has `Version: $(VERSION)` until it is released. Builds fill in the current version. Leave the placeholder in place, releasing replaces it.

## Pull Request (PR)

Once you are done making changes to your fork of the project and made everything nice and tidy again, you are ready to finally submit your PR and receive the praise you have been looking forward to.

When you create the PR, make sure to merge it back into the [dev branch](https://github.com/CTNOriginals/Factorissimo3Exclusively/tree/dev).

After you submit the pull request, someone will have to review it, in this process it is very likely they will have further questions about the changes you made, so keep an eye on your PR.

## Releasing

Only for maintainers. Merge into `stable`, check it out, pull, and run one of:

| Command              | Releases                                       |
| -------------------- | ---------------------------------------------- |
| `make release-patch` | The last patch number plus the commits since it |
| `make release-minor` | The next minor version                         |
| `make release-major` | The next major version                         |

That heads the unreleased entry with the version and date, commits and tags it, starts the next entry, pushes `stable` with the tag and publishes the GitHub release. It needs `gh`, logged in.

GitHub writes the release notes from the pull requests merged since the previous release, so open a pull request for anything that should be listed in them.

Merge `stable` back into `dev` right afterwards. A changelog line added on `dev` before that is merged into the released entry without a conflict.

If the push or the publishing failed, the version is already committed and tagged, so do not run it again: push `stable` with the tag, then run `make release`, which publishes the latest tag.
