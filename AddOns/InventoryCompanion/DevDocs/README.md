# Developer tools: Summary icon textures

The Group icon picker uses ESO texture paths from
[`Tracking\IconPickerCatalog.lua`](<../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/IconPickerCatalog.lua>).
Group and currency icons in the Summary Panel and the picker preview use
[`Tracking\IconTextureBounds.lua`](<../../../../../Users/timpa/OneDrive/Documents/Elder Scrolls Online/live/AddOns/InventoryCompanion_DEV/Tracking/IconTextureBounds.lua>) to
remove transparent padding. Saved selections remain texture paths. This does
not apply automatically to unrelated UI textures or bank/bag location icons.

## Adding a picker or Summary icon

1. Identify the ESO texture path and, for picker choices, agree its category.
   Add it to the relevant category in the runtime catalog. Keep any associated
   reviewed icon/category record consistent; an icon may belong to more than
   one category.
2. Obtain the actual DDS file from the installed ESO client as described below.
   Add it under `esoui\art` in the selected source directory, preserving the
   texture's relative path. The DDS is an input to the generator, not an addon
   asset to ship.
3. Regenerate and check the bounds using the commands below. The generator
   requires the **entire selected source set**, not just the new image: every
   catalog path, all armory choices and every entry already in the generated
   table. Keep this source set outside the addon, or re-extract missing files.
   It also includes any other DDS files present under that source root, so
   do not point it at a full unfiltered ESO extraction.
4. Run the focused tests below and check the icon in-game in both the picker
   preview and Summary Panel. The automatic bounds include faint pixels and
   shadows; if these make the artwork look too small, inspect the actual image
   and consider an explicit visual override in `Tracking\IconPicker.lua`.
   Such overrides can trim faint artwork: document the decision and verify it
   visually. Never hand-edit the generated bounds table.

## Extracting DDS sources

ESO stores textures in its installed MNF/DAT archives. The
[EsoExtractData documentation](https://en.uesp.net/wiki/ESO_Mod:EsoExtractData)
describes the Windows extractor and its download. Use a trusted copy and a
scratch output directory outside the addon; do not extract all ESO data.
The installed client and depot archives are separate, and a texture may be
in either one.

For example, find a known filename in the client archive without exporting its
subfiles, then extract that named texture:

```powershell
$extractor = 'C:\path\to\EsoExtractData.exe'
$game = 'C:\Program Files (x86)\Zenimax Online\The Elder Scrolls Online'
$sources = 'C:\path\to\selected-texture-sources'
New-Item -ItemType Directory -Force -Path $sources | Out-Null
& $extractor "$game\game\client\game.mnf" $sources -k -z "$sources\client-file-table.csv" --noparsegr2
Select-String -LiteralPath "$sources\client-file-table.csv" -SimpleMatch 'bank_tabicon_gold_up.dds'
& $extractor "$game\game\client\game.mnf" $sources -n 'bank_tabicon_gold_up.dds' --noparsegr2 --noriffconvert
```

For textures not found there, repeat with `$game\depot\eso.mnf` and a distinct
file-table name. `-n` matches a substring, so inspect the extracted paths and
remove unrelated matches from the selected source directory. Use the
extractor's `-f` option with the file index from its table to select an exact
entry when needed. The extractor reads the installed archives; do not modify
game files or live SavedVariables.

## Generate and verify

From the MAS root, with Python and Pillow available:

```powershell
python .\AddOns\InventoryCompanion\DevDocs\GenerateIconTextureBounds.py --textures-directory 'C:\path\to\selected-texture-sources'
python .\AddOns\InventoryCompanion\DevDocs\GenerateIconTextureBounds.py --textures-directory 'C:\path\to\selected-texture-sources' --check
python .\AddOns\InventoryCompanion\Tests\IconTextureBoundsGeneratorTests.py
python .\AddOns\InventoryCompanion\Tests\Run-RuleTests.py --test-filter 'icon picker|Icon picker|summary texture|Summary crops'
```

If Pillow is missing, install it with `python -m pip install Pillow`. The
generator reports missing required sources and does not write a partial table.
Its `--check` mode verifies that the current generated table matches the
selected DDS inputs. Offline checks cannot establish the in-game appearance.
