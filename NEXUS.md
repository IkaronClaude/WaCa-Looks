# Nexus Mods page - WaCa Looks

<!-- Paste-ready text for the Nexus Mods upload form. Replace the TODO links once the pages exist. -->

**Name:** WaCa Looks
**Version:** 1.0.0
**Category:** Character Customization
**Summary (short description, max 350 characters):**
More choices in the game's own character creator: any colour (hex), extra palette swatches, new pattern and marking
shapes, combined markings, PNG pattern packs, look presets - and a name you type yourself. Saved with each save; the
game's save stays clean.

---

## Description

**WaCa Looks** adds to the game's own character creator - no extra menus to learn.

### Your name
- **Type your own name** on the name screen. The game's name list stays as your *online* name; your typed name is
  what you see in the game. Works with a controller (Steam's on-screen keyboard).
- **Your own warrior suffix** at the warrior ceremony.
- No more doubled names from the game's generator ("Blazeblaze").

### Your colours
- **Any colour**: every colour picker (fur, pattern, markings) gets a hex box - type any `#RRGGBB`.
- **Extra swatches** in the palettes.
- Per-part colours from the settings file - a darker tail, lighter ears, any colour for paw pads, inner ears, nose
  and whiskers.

### Your pattern
- **New shapes in the game's own pattern / markings grids**, starting with **Colourpoint** - pick them like any other.
- **Two markings combined**, any game pattern in either slot, **PNG pattern packs**, whole-look presets.
- **Customise online cat**: a checkbox shows the cat other players see, so you can choose that look too.

### Saved with each save
Every choice is kept in a small file next to that save and loaded with it. The game's own save only gets the game's
values - it stays loadable without the mod, and online play shows your cat with the game's look.

### For creators
Looks and pattern packs are plain files - an ini file per look, a folder of PNG masks per pack. Put them in your own
mod's `looks` folder and they appear in everyone's creator automatically. See the README on GitHub.

## Requirements
- **UE4SS for Warrior Cats** - https://www.nexusmods.com/warriorcatsclansoftheforest/mods/2
- **WaCa Core** - TODO: Nexus link

## Installation
**Updating to a new version:** the zip brings its own `config` files and replaces yours. Before you
extract it, copy `Wrc\Binaries\Win64\ue4ss\Mods\WaCaLooks\config` somewhere safe, and afterwards copy back the lines you had
changed. Your saves, and each save's mod data next to them, are never touched.

1. Install UE4SS for Warrior Cats and WaCa Core (see their pages).
2. Extract this zip into the game's folder: Steam > right-click the game > Manage > Browse local files. After
   extracting, `Wrc\Binaries\Win64\ue4ss\Mods\WaCaLooks` exists.
3. Start the game - it turns itself on. Settings: `config\*.ini` in that folder.

**Updating from the old all-in-one "WaCa ModKit" (0.7 or older):** remove it first (see WaCa Core's page). Your saves
keep their names and looks. Its `appearance.ini`, `palette.ini`, `creator.ini`, `names.ini`, `roster.ini` and its
`looks` / `patterns` / `rosters` folders are this mod's - copy yours over.

**Uninstall:** delete `ue4ss\Mods\WaCaLooks`. Your saves are fine - the game shows its own look and names again.

Vortex: untested - install manually.

## Compatibility
- Tested with the Steam version of the game, October 2026 build.
- **MothColorPicker** changes the same colour pickers - using both together is untested. Please report in the
  comments if you try it.
- Only what you see changes: the save, online play and other players see the game's own values.

## Source code & contributing
Open source (Apache 2.0): https://github.com/IkaronClaude/WaCa-Looks

**Contributions are very welcome** - new looks, pattern packs, bug reports, pull requests. Made a look you like? Share
it as your own mod, or send it in to be included. Questions and ideas: GitHub issues or the comments here.

## AI disclosure
Much of this mod's code and documentation was written with AI assistance (Claude, by Anthropic), directed,
play-tested and released by the author. No AI-generated art: the included look is made from the game's own masks.

## Permissions
Open source under the Apache License 2.0: use it, modify it, include it in modpacks, upload changed versions - keep
the licence and credit, and say what you changed.

## Credits
- UE4SS (RE-UE4SS team), CaptainJackalope (UE4SS for Warrior Cats on Nexus).

## Changelog
- 1.0.0 - first release as its own mod (from the all-in-one WaCa ModKit 0.7).
