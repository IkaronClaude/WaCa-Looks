# WaCa Looks

Your cat, your way - more choices in **Warrior Cats: Clans of the Forest**'s own character creator, and a name you
type yourself.

## In the character creator
- **Your own name**: a text box on the name screen (top right). The game's name list stays as your *online* name; the
  typed name is what you see in the game. Enter on the name list moves into the box (Steam's on-screen keyboard opens
  on a controller); Tab / the left stick click leave it. The warrior ceremony gets the same box for your own warrior
  **suffix** - your name shows right after the ceremony picks the game's new warrior name (the HUD included).
- **Any colour**: the colour pickers (fur, pattern, markings) get a hex box showing the selected swatch - type any
  `#RRGGBB` and press Enter. Extra swatches in the palettes (`config/palette.ini`).
- **More shapes in the game's own grids**: looks like the included **Colourpoint** are entries of the pattern /
  markings grids after the game's own, coloured with the game's colour pickers. Look mods add theirs the same way.
- **Customise online cat** (checkbox, or F8): the preview shows the cat other players see - the game's values only.
- **A WaCa panel** for what the grids can't offer: PNG pattern packs, whole-look presets, and (`creator.ini
  PanelShapes = 1`) any game pattern / marking as either row's shape - two markings combined. Arrows or F5 / F6 / F7.

## Without the creator (config files)
- `config/appearance.ini`: any colour for every part of the coat (fur, pattern, markings, paw pads, inner ears, nose,
  whiskers), per-part colours (`Tail.Fur = #3E2B22`, or `Tail.Fur = Pattern` to follow a coat colour), any of the
  game's 23 patterns and 20 markings in either mask slot (`MarkingsMask = game:M12_Mask`), PNG pattern packs, look
  presets (`Look = Name`), and the shape apart from the stats (`BodyValue`, `FaceValue`, `FurValue`, `EyeValue`,
  `WhiskerValue`, `TailIdx`, `EarIdx`) - your cat can look different from the body its stats came from.
- `config/names.ini`: a free-form name (`Prefix = Moss` gives Mosskit, Mosspaw, Moss<warrior suffix>; an own
  warrior `Suffix`).
- **No more doubled names** from the game's generator ("Blazeblaze" gets another suffix; the same cat always gets
  the same name).
- **Fixed cats for specific roles** (`config/roster.ini` + `rosters/`, see `rosters/Example.ini`): pin a cat - by its name
  in the world (`[Cat.Troutwing]`), a story role, or a clan's generated cat by rank - to a name, the game's own look
  values and extra colours / masks. A story pack brings its own as `contentoster.ini` (no listing needed).

## Saved with your save
Everything chosen goes into a small file next to the game's save (`%LOCALAPPDATA%\Wrc\Saved\SaveGames\
WrcGame.<save>-<character slot>.WaCaModKit.ini` - the name is kept from the all-in-one WaCa ModKit, so older saves keep
their looks), written when the game saves and loaded with that save; it wins over `names.ini` / `appearance.ini` (the
defaults for saves without their own). A cat made in the creator records which cat the file is for; a file
made for another cat is not used. The game's own save only ever gets the game's own values (a custom colour is
saved as the nearest game colour), so it stays loadable without the mod, and online play shows the game's look.

## Making looks and pattern packs (no code)
- A **look** is an ini file: `looks/<Name>.ini`, or in your own mod `<YourMod>/looks/<File>.ini` - every enabled mod's
  looks are offered automatically (`creator.ini AutoLooks = 0` turns that off). With `Row = Pattern` / `Row = Markings`
  it is an entry in that grid (`Label =`, `Icon = /Game/...`, `Fallback =` the game shape the save keeps) - see
  `looks/Colourpoint.ini`.
- A **pattern pack** is a folder of PNG masks: `patterns/README.txt`.

## Install
**Updating to a new version:** the zip brings its own `config` files and replaces yours. Before you
extract it, copy `Wrc\Binaries\Win64\ue4ss\Mods\WaCaLooks\config` somewhere safe, and afterwards copy back the lines you had
changed. Your saves, and each save's mod data next to them, are never touched.

Needs **UE4SS for Warrior Cats** ([Nexus](https://www.nexusmods.com/warriorcatsclansoftheforest/mods/2)) and
**[WaCa Core](https://github.com/IkaronClaude/WaCa-Core)**. Extract the zip into the game's folder so that
`Wrc\Binaries\Win64\ue4ss\Mods\WaCaLooks` exists - it turns itself on. Uninstall: delete that folder (the game shows its
own look and names again; your saves are fine).

Coming from the all-in-one WaCa ModKit 0.7? Its `appearance.ini`, `palette.ini`, `creator.ini`, `names.ini`,
`roster.ini` and its `looks` / `patterns` / `rosters` folders are this mod's - copy yours over.

### MothColorPicker
[MothColorPicker](https://www.nexusmods.com/warriorcatsclansoftheforest/mods/4) adds a colour wheel to the same
pickers. Both change the creator's colours - using both at once is untested; if you try, please report how it went.

## Contributing
Looks, pattern packs, bug reports and pull requests are very welcome - see [CONTRIBUTING.md](CONTRIBUTING.md).

## AI disclosure
Much of this code and documentation was written with AI assistance (Claude, by Anthropic), directed, play-tested and
released by the author. The included look and patterns are made from the game's own masks - no AI-generated art.

## License
Apache License 2.0 (see LICENSE).
