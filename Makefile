-include .env
include ./.make/main.mk

# MOD_SRC is the mod as it ships, with the scenario in its scenarios folder
MOD_SRC:=src
SCENARIO_NAME?=$(PROJECT_NAME)
SCENARIO_SRC:=$(MOD_SRC)/scenarios/$(SCENARIO_NAME)

# Only the paths set in .env are passed to factorio, so it (or a launcher) uses its own defaults for the rest.
# This is evaluated before the defaults below are filled in.
FACTORIO_ARGS:=$(strip \
	$(if $(FACTORIO_CONFIG),--config "$(FACTORIO_CONFIG)") \
	$(if $(FACTORIO_MOD_DIR),--mod-directory "$(FACTORIO_MOD_DIR)"))

# Paths that are not set in .env resolve from FACTORIO_DIR, like a standalone factorio install
FACTORIO_EXE?=$(FACTORIO_DIR)/bin/x64/factorio.exe
FACTORIO_MOD_DIR?=$(FACTORIO_DIR)/mods
FACTORIO_LOG?=$(FACTORIO_DIR)/factorio-current.log

PROJECT_DEST:=$(FACTORIO_MOD_DIR)/$(PROJECT_NAME)

# Fails the targets that need a factorio install when FACTORIO_DIR is not set
.PHONY: require-factorio-dir
require-factorio-dir:
	@test -n "$(FACTORIO_DIR)" || { echo "FACTORIO_DIR is not set, copy .env.example to .env and fill it in"; exit 1; }

run play deploy log edit pull: require-factorio-dir

# Copies the mod of the project in $(2) into $(1), with version $(3).
# The unreleased changelog entry has the version placeholder too, which factorio cannot parse unfilled.
define copy-mod
	rm -rf "$(1)"
	mkdir -p "$(1)"
	cp -r "$(2)/$(MOD_SRC)/." "$(2)/LICENSE.md" "$(2)/README.md" "$(1)"
	sed -i 's/\$$(VERSION)/$(3)/' "$(1)/info.json"
	awk -v entry="Version: $(3)" '$$0 == "Version: $$(VERSION)" { $$0 = entry } { print }' "$(2)/$(MOD_SRC)/changelog.txt" > "$(1)/changelog.txt"
endef

# Runs factorio with the arguments in $(1), followed by FACTORIO_RUN_ARGS for anything extra,
# e.g. make run FACTORIO_RUN_ARGS="--load-game path/to/save.zip"
define run-factorio
	"$(FACTORIO_EXE)" $(strip $(FACTORIO_ARGS) $(1) $(FACTORIO_RUN_ARGS))
endef

run: ##@run Run factorio
	$(call run-factorio)

play: deploy ##@run Deploy the mod and start a new game from its scenario
	$(call run-factorio,--load-scenario "$(PROJECT_NAME)/$(SCENARIO_NAME)")

deploy: ##@run Deploy the mod to the factorio mods folder
	@echo Deploying $(PROJECT_NAME) \($(VERSION)\) to $(PROJECT_DEST)
	$(call copy-mod,$(PROJECT_DEST),.,$(VERSION))

log: ##@run Follow the factorio log and print only the lines logged by this mod
	@tail -n +1 -F "$(FACTORIO_LOG)" 2>/dev/null | \
		awk -v info="$(PROJECT_DEST)/info.json" -f scripts/mod-log.awk

# The map editor only opens scenarios from the user scenarios folder and saves
# its loaded copy of every file back there, so the map is edited in that copy
# and only the map files are pulled back into src.
SCENARIO_EDIT_DIR:=$(FACTORIO_DIR)/scenarios/$(SCENARIO_NAME)
MAP_FILES:=blueprint.zip script.dat

edit: deploy ##@map Deploy the mod and copy the scenario to the user scenarios folder to open it in the map editor
	@echo Copying $(SCENARIO_NAME) to $(SCENARIO_EDIT_DIR)
	rm -rf "$(SCENARIO_EDIT_DIR)"
	mkdir -p "$(SCENARIO_EDIT_DIR)"
	cp -r $(SCENARIO_SRC)/. "$(SCENARIO_EDIT_DIR)"

pull: ##@map Copy the map saved by the map editor back into src, leaving the scripts alone
	@echo Pulling the map from $(SCENARIO_EDIT_DIR)
	$(foreach file,$(MAP_FILES),cp "$(SCENARIO_EDIT_DIR)/$(file)" "$(SCENARIO_SRC)/$(file)";)

PACKAGE_DIR:=build
PACKAGE_NAME:=$(PROJECT_NAME)_$(VERSION)

# zip is not part of Git for Windows, so the tar.exe that ships with Windows is used when zip is missing.
# It writes a zip from the .zip extension, with the forward slashes in paths that factorio needs.
WINDOWS_TAR?=/c/Windows/System32/tar.exe

# Zips the directory $(1) in PACKAGE_DIR into $(1).zip and removes the directory
define zip-package
	rm -f "$(PACKAGE_DIR)/$(1).zip"
	cd "$(PACKAGE_DIR)" && if command -v zip >/dev/null; then \
		zip -qr "$(1).zip" "$(1)"; \
	else \
		"$(WINDOWS_TAR)" -a -cf "$(1).zip" "$(1)"; \
	fi
	rm -rf "$(PACKAGE_DIR)/$(1)"
endef

package: ##@release Build the mod zip for the mod portal into build/
	@echo Packaging $(PACKAGE_NAME)
	$(call copy-mod,$(PACKAGE_DIR)/$(PACKAGE_NAME),.,$(VERSION))
	$(call zip-package,$(PACKAGE_NAME))

# The release is always the latest tag, packaged from the files of that tag,
# so commits made after it are left out and it can be run from any commit.
RELEASE_NAME:=$(PROJECT_NAME)_$(LAST_VERSION)
RELEASE_SRC:=$(PACKAGE_DIR)/release-src
GH?=gh
# The tag released before the latest one, where the release notes start. Empty for the first release.
PREVIOUS_TAG=$(shell git describe --match "v*" --exclude "*-*" --tags --abbrev=0 "$(LAST_TAG)^" 2>/dev/null)

release: ##@release Publish the latest tag as a GitHub release, packaged from that tag (requires gh)
	@echo Releasing $(LAST_TAG)
	rm -rf "$(RELEASE_SRC)"
	mkdir -p "$(RELEASE_SRC)"
	git archive "$(LAST_TAG)" | tar -x -C "$(RELEASE_SRC)"
	$(call copy-mod,$(PACKAGE_DIR)/$(RELEASE_NAME),$(RELEASE_SRC),$(LAST_VERSION))
	$(call zip-package,$(RELEASE_NAME))
	rm -rf "$(RELEASE_SRC)"
	"$(GH)" release create "$(LAST_TAG)" "$(PACKAGE_DIR)/$(RELEASE_NAME).zip" --verify-tag --title "$(LAST_TAG)" \
		--generate-notes $(if $(PREVIOUS_TAG),--notes-start-tag "$(PREVIOUS_TAG)")

RELEASE_BRANCH?=stable
CHANGELOG:=$(MOD_SRC)/changelog.txt

# Releases the unreleased changelog entry as version $(1). The entry is headed with the version
# in a commit of its own, which is tagged, so the tag holds the real version. The next unreleased
# entry is started in a commit after it. Everything is checked before anything is changed.
define cut-release
	@test "$$(git branch --show-current)" = "$(RELEASE_BRANCH)" || { echo "Releases are made from $(RELEASE_BRANCH)"; exit 1; }
	@test -z "$$(git status --porcelain --untracked-files=no)" || { echo "Commit or discard your changes first"; exit 1; }
	git fetch origin
	@test "$$(git rev-parse HEAD)" = "$$(git rev-parse "origin/$(RELEASE_BRANCH)")" || { echo "$(RELEASE_BRANCH) differs from origin/$(RELEASE_BRANCH), pull or push first"; exit 1; }
	@if git rev-parse -q --verify "refs/tags/v$(1)" >/dev/null; then echo "v$(1) already exists"; exit 1; fi
	@awk -v version="$(1)" -f scripts/changelog-stamp.awk "$(CHANGELOG)" >/dev/null
	@"$(GH)" auth status >/dev/null || { echo "$(GH) is needed to publish, and has to be logged in"; exit 1; }
	@echo Releasing v$(1)
	awk -v version="$(1)" -v date="$$(date +%Y-%m-%d)" -f scripts/changelog-stamp.awk "$(CHANGELOG)" > "$(CHANGELOG).tmp"
	mv "$(CHANGELOG).tmp" "$(CHANGELOG)"
	git commit -m "docs(changelog): $(1)" "$(CHANGELOG)"
	git tag "v$(1)"
	{ head -n 1 "$(CHANGELOG)" && echo 'Version: $$(VERSION)' && cat "$(CHANGELOG)"; } > "$(CHANGELOG).tmp"
	mv "$(CHANGELOG).tmp" "$(CHANGELOG)"
	git commit -m "docs(changelog): start the next entry" "$(CHANGELOG)"
	git push --atomic origin "$(RELEASE_BRANCH)" "v$(1)" || { echo "Nothing was published. Once the push works: git push --atomic origin $(RELEASE_BRANCH) v$(1) && make release"; exit 1; }
	$(MAKE) release
	@echo "Released v$(1). Merge $(RELEASE_BRANCH) back into dev."
endef

.PHONY: release-patch release-minor release-major

release-patch: ##@release Date and tag the unreleased changelog entry as a patch, then publish it
	$(call cut-release,$(VERSION))

release-minor: ##@release Date and tag the unreleased changelog entry as a minor version, then publish it
	$(call cut-release,$(MAJOR).$(NEXT_MINOR).0)

release-major: ##@release Date and tag the unreleased changelog entry as a major version, then publish it
	$(call cut-release,$(NEXT_MAJOR).0.0)
