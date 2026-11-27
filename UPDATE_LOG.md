# DST Skin Mod Update Log

Historical record of completed official DST skin syncs and workflow updates. For the active update procedure and current baseline, see [AI_UPDATE_GUIDE.md](./AI_UPDATE_GUIDE.md).

### 2026-04-03: Added `backpack_invisible`

Official definition:

- `base_prefab`: `backpack`
- `type`: `item`
- `rarity`: `Classy` (Woven)
- `skin_tags`: `INVISIBLE`, `BACKPACK`, `CRAFTABLE`
- `release_group`: `179`
- `init_fn`: calls `backpack_init_fn(inst, "backpack_invisible", skin_custom)` -- standard backpack init, no custom functions table
- No `assets` block in official (uses databundle-only assets)
- No `build_name_override` in official
- No `granted_items`, no `ghost_skin`, no `share_bigportrait_name`

What was done:

1. `scripts/prefabskins.lua`: added `"backpack_invisible"` to the `backpack` category list (alphabetical order between `backpack_hound` and `backpack_koalefant`).
2. `scripts/prefabs/skinprefabs.lua`: added mirror `CreatePrefabSkin("backpack_invisible", ...)` entry matching official shape.
3. `scripts/prefabs/kleiskinprefabs.lua`: added custom `CreatePrefabSkin("custom_backpack_invisible", ...)` entry with `assets`, `build_name_override`, and custom-prefixed `init_fn`.
4. `anim/dynamic/custom_backpack_invisible.dyn`: copied from official `data/anim/dynamic/backpack_invisible.dyn` (renamed only, no patching needed for `.dyn`).
5. `anim/dynamic/custom_backpack_invisible.zip`: extracted from official `anim_dynamic.zip`, then `build.bin` patched to change internal name from `backpack_invisible` to `custom_backpack_invisible`.

Asset origin:

- `.dyn`: `F:\...\data\anim\dynamic\backpack_invisible.dyn` (27,078 bytes, copied verbatim)
- `.zip`: `F:\...\data\databundles\anim_dynamic.zip` -> `anim/dynamic/backpack_invisible.zip` (1,006 bytes original -> 1,015 bytes after build.bin patch)

Verification: `compare_missing_skins.ps1` reports `MISSING_PREFAB_SKINS=0` after the change.

### 2026-04-17: Added 28 prefab skins + 3 clothing skins (release_group 180)

New entries added in this batch:

**Simple item skins (3):**

- `beebox_insect` — `base_prefab: beebox`, `rarity: Loyal`, own assets
- `magician_chest_shadow_resurrected` — `base_prefab: magician_chest`, `rarity: Resurrected`, reuses `magician_chest_shadow` build
- `researchlab2_science_resurrected` — `base_prefab: researchlab2`, `rarity: Resurrected`, reuses `researchlab2_science` build

**WX-78 base character skin (1):**

- `wx78_ancient` — `type: base`, `rarity: Elegant (Woven)`, `ghost_skin: ghost_wx78_build`, `feet_cuff_size: 3`, own assets

**WX-78 drone delivery Gothic/Jewelbox (8):**

- `wx78_dronedelivery_gothic`, `wx78_dronedelivery_item_gothic` (reuses gothic build)
- `wx78_dronedeliverysmall_gothic` (with `granted_items`), `wx78_dronedeliverysmall_item_gothic` (reuses small gothic build)
- `wx78_dronedelivery_jewelbox`, `wx78_dronedelivery_item_jewelbox` (reuses jewelbox build)
- `wx78_dronedeliverysmall_jewelbox` (with `granted_items`), `wx78_dronedeliverysmall_item_jewelbox` (reuses small jewelbox build)

**WX-78 drone scout Gothic/Jewelbox (2):**

- `wx78_dronescout_gothic`, `wx78_dronescout_jewelbox`

**WX-78 drone zap Gothic/Jewelbox (6):**

- `wx78_dronezap_gothic`, `wx78_dronezap_gothic_overlay`
- `wx78_dronezap_jewelbox`, `wx78_dronezap_jewelbox_overlay`
- `wx78_dronezapremote_gothic` (reuses `dronezap_gothic` build, with `granted_items`)
- `wx78_dronezapremote_jewelbox` (reuses `dronezap_jewelbox` build, with `granted_items`)

**WX-78 module remover Gothic/Jewelbox (2):**

- `wx78_moduleremover_gothic`, `wx78_moduleremover_jewelbox`

**WX-78 scanner Gothic/Jewelbox (6):**

- `wx78_scanner_gothic` (with `granted_items`), `wx78_scanner_gothic_item` (reuses gothic build)
- `wx78_scanner_jewelbox` (with `granted_items`), `wx78_scanner_jewelbox_item` (reuses jewelbox build)
- `wx78_scanner_succeeded_gothic` (reuses gothic build), `wx78_scanner_succeeded_jewelbox` (reuses jewelbox build)

**WX-78 ancient clothing (3):**

- `body_wx78_ancient` — `type: body`, `symbol_overrides: arm_upper, torso, torso_pelvis`, `torso_tuck: untucked`
- `feet_wx78_ancient` — `type: feet`, `symbol_overrides: foot`, `feet_cuff_size: 2`
- `hand_wx78_ancient` — `type: hand`, `symbol_overrides: arm_lower_cuff, hand`

New prefab categories added to `prefabskins.lua` (8):

- `wx78_drone_delivery`, `wx78_drone_delivery_item`, `wx78_drone_delivery_small`, `wx78_drone_delivery_small_item`
- `wx78_drone_scout`, `wx78_drone_zap`, `wx78_drone_zap_remote`, `wx78_moduleremover`

Asset files added (38 total = 19 .dyn + 19 .zip):

- `.dyn`: copied from official `data/anim/dynamic/`, renamed with `custom_` prefix
- `.zip`: extracted from official `anim_dynamic.zip`, `build.bin` patched to `custom_` prefix

Verification: `compare_missing_skins.ps1` reports `MISSING_PREFAB_SKINS=0` and `MISSING_CLOTHING_KEYS=5` (all 5 are structural constants).

### 2026-05-05: Added 5 prefab skins (release_group 181)

Normalized diff before update:

- `OFFICIAL_PREFAB_SKINS=1667`
- `MOD_PREFAB_SKINS_NORMALIZED=1662`
- `MISSING_PREFAB_SKINS=5`

New prefab skins added:

- `hat_ice_pengulls` -- `base_prefab: icehat`, `rarity: Loyal`, `skin_tags: ICEHAT, CRAFTABLE`
- `wx78_shadowdrone_debuffer_gothic` -- `base_prefab: wx78_shadowdrone_debuffer`, `rarity: Distinguished (Woven)`, `skin_tags: WX78SHADOWDRONEDEBUFFER, GOTHIC, CRAFTABLE`
- `wx78_shadowdrone_debuffer_jewelbox` -- `base_prefab: wx78_shadowdrone_debuffer`, `rarity: Distinguished (Woven)`, `skin_tags: WX78SHADOWDRONEDEBUFFER, JEWELBOX, CRAFTABLE`
- `wx78_shadowdrone_harvester_gothic` -- `base_prefab: wx78_shadowdrone_harvester`, `rarity: Distinguished (Woven)`, `skin_tags: WX78SHADOWDRONEHARVESTER, GOTHIC, CRAFTABLE`
- `wx78_shadowdrone_harvester_jewelbox` -- `base_prefab: wx78_shadowdrone_harvester`, `rarity: Distinguished (Woven)`, `skin_tags: WX78SHADOWDRONEHARVESTER, JEWELBOX, CRAFTABLE`

What was done:

1. `scripts/prefabskins.lua`: added `hat_ice_pengulls` to `icehat`, plus new `wx78_shadowdrone_debuffer` and `wx78_shadowdrone_harvester` categories.
2. `scripts/prefabs/skinprefabs.lua`: added official-shaped mirror entries for all 5 skins.
3. `scripts/prefabs/kleiskinprefabs.lua`: added `custom_` runtime entries for all 5 skins with `assets` and `build_name_override`.
4. `scripts/prefabskin.lua`: added the official WX-78 drone helper functions required by the new `shadowdrone` entries and the existing release_group 180 drone entries.
5. `anim/dynamic/custom_*.dyn`: copied from official `data/anim/dynamic/`, renamed only.
6. `anim/dynamic/custom_*.zip`: extracted from official `anim_dynamic.zip`, then `build.bin` patched from official build name to `custom_` build name.

Asset files added (10 total = 5 .dyn + 5 .zip):

- `custom_hat_ice_pengulls`
- `custom_wx78_shadowdrone_debuffer_gothic`
- `custom_wx78_shadowdrone_debuffer_jewelbox`
- `custom_wx78_shadowdrone_harvester_gothic`
- `custom_wx78_shadowdrone_harvester_jewelbox`

Verification:

- `compare_missing_skins.ps1` reports `MISSING_PREFAB_SKINS=0`.
- `MISSING_CLOTHING_KEYS=5` remains unchanged and still only contains structural constants.
- Static asset scan found `missing=0` for all `DYNAMIC_ANIM` and `PKGREF` references in `kleiskinprefabs.lua`.
- Each new `.zip` was checked after patching to confirm the internal `build.bin` name matches the `custom_` build name.

### 2026-06-12: Added 50 prefab skins + 18 clothing skins (release_group 182)

Official update source:

- `F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\scripts.zip`
- `F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\anim_dynamic.zip`
- Local official resource timestamp: `2026-06-12 19:45`

Added prefab coverage:

- rose furniture/building/tool skins such as `axe_rose`, `fence_rose`, `wall_stone_rose`, `decor_*_rose`, and table/chair rose variants
- new item skins such as `beehat_ninja`, `panflute_insect`, and `succulent_potted_kleimug`
- Eets skins: `eets_e_basic`, `eets_e_basic_builder`
- character skins: `*_hazard`, `*_western`, and `*_20s` entries added by the June 2026 update

Added clothing coverage:

- `body_oni_001` through `body_oni_005`
- `body_walter_20s`, `body_winona_20s`, `feet_winona_20s`, `hand_winona_20s`
- `body_waxwell_western`, `hand_waxwell_western`, `legs_waxwell_western`
- `body_wolfgang_western`, `legs_wolfgang_western`
- `body_wurt_western`, `hand_wurt_western`, `legs_wurt_western`
- `legs_oni`

What was done:

1. `scripts/prefabskins.lua`: updated the affected official category lists.
2. `scripts/prefabs/skinprefabs.lua`: added official-shaped mirror entries for all 50 prefab skins.
3. `scripts/prefabs/kleiskinprefabs.lua`: added `custom_` runtime entries for all 50 prefab skins.
4. `scripts/clothing_curios.lua`: added `custom_` clothing entries for all 18 real clothing skins.
5. `scripts/prefabskin.lua`: added the official `critter_eets_init_fn` helper required by `eets_e_basic`.
6. `anim/dynamic/custom_*.dyn`: copied from official `data/anim/dynamic/`, renamed only.
7. `anim/dynamic/custom_*.zip`: extracted from official `anim_dynamic.zip`, then `build.bin` was patched by updating the BILD name length and internal build name to the `custom_` build name.

Verification:

- `compare_missing_skins.ps1` reports `MISSING_PREFAB_SKINS=0`.
- `MISSING_CLOTHING_KEYS=5` remains unchanged and still only contains structural constants.
- Static asset scans for `kleiskinprefabs.lua` and `clothing_curios.lua` both report `missing_refs=0`.
- All 76 newly copied `.zip` files were checked after patching; each internal `build.bin` name matches the `custom_` filename stem.

### 2026-06-28: Added minigolf/cawnival skins (release_group 183)

Added 12 prefab skins:

- `backpack_minigolf`
- `minisign_cawnival`, `minisign_cawnival_drawn`, `minisign_cawnival_item`
- `mushroom_light_cawnival`
- `researchlab4_minigolf_green`, `researchlab4_minigolf_purple`, `researchlab4_minigolf_red`
- `tophat_minigolf_green`, `tophat_minigolf_purple`, `tophat_minigolf_red`
- `torch_cawnival`

Added 12 minigolf clothing entries and their custom animation assets. Updated `modinfo.lua` from `V6.0.2` to `V6.1.0`.

### 2026-07-17: Added minigolf walrus hats and strengthened validation (release_group 183)

Normalized diff before update:

- `OFFICIAL_PREFAB_SKINS=1732`
- `MOD_PREFAB_SKINS_NORMALIZED=1729`
- `MISSING_PREFAB_SKINS=3`

Added:

- `walrushat_minigolf_green`
- `walrushat_minigolf_purple`
- `walrushat_minigolf_red`

Reverse-reference review also found that the existing `tophat_minigolf_green`, `tophat_minigolf_purple`, and `tophat_minigolf_red` definitions now grant the corresponding walrus hats. Both mirror and custom layers were updated.

The update also corrected malformed category table starts in `scripts/prefabskins.lua`, added six custom animation files, and changed the mod version from `V6.1.0` to `V6.2.0`.

Verification after update:

- normalized prefab coverage: `1732 / 1732`, missing `0`
- clothing residual: the same five non-actionable structural keys
- malformed `PREFAB_SKINS` table starts: `0`
- missing asset references: `0`
- incorrect new internal build names: `0`
- referenced mirror blocks matching official key fields: `6 / 6`

### 2026-08-11: Checked official data and hardened validator

Official source files were checked again. Their timestamps remain `2026-07-10 18:42:21`, and the normalized comparison still reports no missing prefab skin names.

No skin definitions, clothing entries, animation assets, or mod version changes were needed in this check. The validation script was adjusted to pass the repository path to Git as a temporary `safe.directory` value, so it works in environments where the workspace and current user have different Git ownership metadata. The global Git configuration is not changed.

### 2026-08-30: Added release group 184 skins and synchronized existing WX-78 tags

Official update source:

- scripts.zip: 56,175,396 bytes, timestamp 2026-08-14 22:10:55
- anim_dynamic.zip: 16,849,160 bytes, timestamp 2026-08-14 22:10:55

Normalized diff before update:

- OFFICIAL_PREFAB_SKINS=1736
- MOD_PREFAB_SKINS_NORMALIZED=1732
- MISSING_PREFAB_SKINS=4
- nine new real clothing entries beyond the five structural constants

Added prefab skins:

- parasol_polkadot
- pitchfork_fork
- shovel_spoon
- waterballoon_insect

Added clothing entries:

- body_onepiece_beach, body_onepiece2_beach, body_onepiece3_beach
- body_sailor_beach, body_sailor2_beach, body_sailor3_beach
- body_skirt_beach, body_skirt2_beach, body_skirt3_beach

The full semantic comparison also found four changed existing definitions. The official update added GOTHIC or JEWELBOX skin tags to:

- wx78_dronedeliverysmall_gothic
- wx78_dronedeliverysmall_jewelbox
- wx78_dronezapremote_gothic
- wx78_dronezapremote_jewelbox

All runtime-relevant historical duplicates were updated consistently in both mirror and custom layers.

Asset files added: 26 total (13 .dyn and 13 .zip). Every copied .zip had its internal build.bin name patched to the matching custom_ name. modinfo.lua was updated from V6.2.0 to V6.3.0.

Verification after update:

- normalized prefab coverage: 1736 / 1736, missing 0
- clothing residual: the same five non-actionable structural keys
- full semantic mirror comparison: all 1736 official definitions matched
- missing asset references: 0
- dynamic zip internal build-name mismatches: 0
- duplicate definitions: only the documented 16-name historical baseline
- git diff --check: passed
- unified validator: VALIDATION_OK

### 2026-10-04: Added `wagdrone_rolling_fire` (release_group 185)

Official update source:

- scripts.zip: 56,140,139 bytes, timestamp 2026-10-04 15:29:50
- anim_dynamic.zip: 16,855,265 bytes, timestamp 2026-10-04 15:29:50

Normalized diff before update:

- OFFICIAL_PREFAB_SKINS=1737
- MOD_PREFAB_SKINS_NORMALIZED=1736
- MISSING_PREFAB_SKINS=1
- clothing residual unchanged at the five structural constants

Added prefab skin:

- `wagdrone_rolling_fire` -- `base_prefab: wagdrone_rolling`, `type: item`, `rarity: Loyal`, `skin_tags: WAGDRONE_ROLLING`, `release_group: 185`, no `assets` and no `build_name_override` in official

Reverse-reference review found only its own definition plus the `wagdrone_rolling` category entry in official `prefabskins.lua`. No existing definition, granted item, variant link, or helper changed, so the existing `wagdrone_rolling_init_fn` in `scripts/prefabskin.lua` was reused as-is. A full semantic comparison of all 1737 official blocks against the mirror over the tracked behaviour fields reported 0 field mismatches, and the category map comparison reported 0 differences outside the new member. (The one field that comparison does not cover is noted at the end of this entry.)

What was done:

1. `scripts/prefabskins.lua`: added `"wagdrone_rolling_fire"` to the `wagdrone_rolling` category list between `wagdrone_rolling_fancy` and `wagdrone_rolling_spikey`.
2. `scripts/prefabs/skinprefabs.lua`: added the official-shaped mirror entry with `release_group = 185`.
3. `scripts/prefabs/kleiskinprefabs.lua`: added the `custom_wagdrone_rolling_fire` runtime entry with `assets`, a custom-prefixed `build_name_override`, and `groupid`, matching the neighboring `wagdrone_rolling` entries.
4. `anim/dynamic/custom_wagdrone_rolling_fire.dyn`: copied from official `data/anim/dynamic/wagdrone_rolling_fire.dyn` (278,328 bytes, byte-for-byte identical, renamed only).
5. `anim/dynamic/custom_wagdrone_rolling_fire.zip`: extracted from official `anim_dynamic.zip` -> `anim/dynamic/wagdrone_rolling_fire.zip`, then `build.bin` patched from `wagdrone_rolling_fire` to `custom_wagdrone_rolling_fire`.

Asset files added: 2 total (1 `.dyn` + 1 `.zip`). `modinfo.lua` was updated from `V6.3.0` to `V6.4.0`.

Verification after update:

- normalized prefab coverage: 1737 / 1737, missing 0
- clothing residual: the same five non-actionable structural keys
- full semantic mirror comparison over the validator's tracked behaviour fields: all 1737 official definitions matched, 0 field mismatches
- category map: 369 / 369 categories, 0 differences
- missing asset references: 0 (5128 DYNAMIC_ANIM/PKGREF references)
- dynamic zip internal build-name mismatches: 0 (2564 zips)
- duplicate definitions: only the documented 16-name historical baseline
- git diff --check: passed
- unified validator: VALIDATION_OK

Known pre-existing gap confirmed during this check, and then repaired in the follow-up entry below: the mirror blocks `wx78_scanner_catcoon` and `wx78_scanner_catcoon_item` omitted the official `skin_sound` field. Official `skinprefabs.lua` contains 25 `skin_sound` occurrences, the mirror 23 -- and the mirror already had 23 at HEAD, so the omission predates this update. Because `skin_sound` was not part of the field list the comparison used, "0 field mismatches" above means "0 mismatches among the tracked fields", not byte-level equality with official.

### 2026-10-04 (follow-up): Repaired the `skin_sound` gap and promoted the comparison tools

Found while reviewing the `wagdrone_rolling_fire` update. A comparison of the complete top-level field-name sets -- not just the fields the tools were told to diff -- showed that `skin_sound` was the single field the mirror was missing anywhere: official `scripts/prefabskins.lua` declared it on 25 definitions, while the mirror and the custom layer each declared it on 23.

Affected definitions:

- `wx78_scanner_catcoon`
- `wx78_scanner_catcoon_item`

Both carried `skin_sound = { ["genericuse"] = { ["deactivate"] = "WX_rework/scanner/deactivate_catcoon", ["locked_on"] = "WX_rework/scanner/locked_on_catcoon", }, }` in official. The omission was pre-existing (`git show HEAD:` also had 23) and did not break loading; the effect was limited to the scanner falling back to its default deactivate and locked-on sounds.

What was done:

1. `scripts/prefabs/skinprefabs.lua`: added the official `skin_sound` table verbatim to both blocks, at the official field position (after `skin_tags`, before `release_group`).
2. `scripts/prefabs/kleiskinprefabs.lua`: added the same `skin_sound` table to `custom_wx78_scanner_catcoon` and `custom_wx78_scanner_catcoon_item`. The mirror entry alone changes nothing at runtime, because the custom layer is the active definition layer. The custom layer keeps its alphabetical field order, so the field sits between `release_group` and `skin_tags`. Sound event paths are not build names and are copied unchanged -- no `custom_` prefixing.
3. `tools\validate_skin_update.ps1`: added `skin_sound` to `$semanticFields`.
4. Added `tools\compare_skin_definitions.ps1`: compares every official definition against the mirror for name coverage, tracked field values, complete top-level field-name sets, and custom-layer `skin_sound` coverage.
5. Added `tools\compare_skin_categories.ps1`: compares the category -> members mapping, which name coverage alone cannot see.
6. Added `tools\patch_build_name.py`: the `build.bin` patching procedure from this guide, as a runnable script.
7. `modinfo.lua` was updated from `V6.4.0` to `V6.4.1` (patch bump: a focused fix, not a new content batch).

Verification after the repair:

- name coverage: 1737 / 1737, no mirror-only names
- tracked field values: 15 / 15 fields match across all 1737 definitions
- complete field-name sets: identical for all 1737 definitions, no official-only or mirror-only field
- `skin_sound` coverage: official 25, mirror 25, custom 25, no definition lacking a `custom_` counterpart
- category map: 369 / 369, 0 differences
- negative test: dropping one `skin_sound` line from each layer of a throwaway copy made all three guards fail and exit 1, confirming the checks are not vacuous
- `tools\compare_skin_definitions.ps1`: `DEFINITIONS_OK`
- `tools\compare_skin_categories.ps1`: `CATEGORIES_OK`
- unified validator: `VALIDATION_OK`

### 2026-10-24: Added release group 186 skins and synchronized existing clothing

Official update source:

- scripts.zip: 56,553,298 bytes, timestamp 2026-10-23 21:22:24
- anim_dynamic.zip: 17,292,074 bytes, timestamp 2026-10-23 21:22:24

Normalized diff before update:

- OFFICIAL_PREFAB_SKINS=1803
- MOD_PREFAB_SKINS_NORMALIZED=1737
- MISSING_PREFAB_SKINS=66
- OFFICIAL_CLOTHING_KEYS=1152
- MOD_CLOTHING_KEYS_NORMALIZED=1133
- MISSING_CLOTHING_KEYS=21 (16 real outfits plus the five structural constants)

Added 66 prefab definitions to both the official mirror and the active custom layer:

- Shadow equipment: six amulets, two voidcloth armours, beargervest, boat and boat item, walking plank, firesuppressor, hivehat, krampus sack, mast and mast item, piggyback, steering wheel and its item, thurible, and two voidcloth hats.
- Chess equipment and structures: ruins armour, cane, both firepits, six dock woodposts and their six item variants, endtable, fire/ice/green/orange/star/moon staffs, gemsocket, both research labs, ruins bat, ruins hat, sculpting table, spear, telebase, telestaff, tent, and thurible.
- Character skins: `walter_pirate`, `wanda_pirate`, `wanda_survivor`, `wanda_victorian`, `wanda_whiterabbit`, and `wormwood_pirate`.
- Other items: `walterhat_pirate`, `wardrobe_insect`, and `winterhat_bearger`.

Added 16 clothing entries:

- `body_walter_pirate`, `feet_walter_pirate`, `legs_walter_pirate`
- `body_wanda_pirate`, `feet_wanda_pirate`, `hand_wanda_pirate`
- `body_wanda_survivor`, `feet_wanda_survivor`, `hand_wanda_survivor`
- `body_wanda_victorian`, `feet_wanda_victorian`, `hand_wanda_victorian`
- `body_wanda_whiterabbit`, `feet_wanda_whiterabbit`
- `body_wormwood_pirate`, `hand_wormwood_pirate`

Existing definitions and runtime adaptations:

1. Updated `coldfirepit_an.init_fn` in both layers to pass the official `Vector3(0, 0, 0)` offset. The new chess firepits use `Vector3(0, -30, 0)`.
2. Compared new IDs against every Lua source in official scripts.zip. Skin-definition grants connect the new boat/walking plank, cane/orange staff, spear/fire and ice staffs, and star/moon staff entries. Those custom-layer references use custom IDs; the `cane_chess_fx` prefab references keep their official names. No existing prefab definition other than `coldfirepit_an` changed among the tracked fields.
3. Preserved the shared builds for boat, mast, steering wheel, dock item variants, gemsocket, moonstaff and walking plank. Included all eight Wanda age builds, three Wormwood growth builds and the Wormwood pirate ghost build in addition to the new base builds. Walter and Wanda keep the official shared ghost builds; Wormwood uses the custom pirate ghost build. Wanda cuff-size maps use the custom runtime build keys.
4. Added official thurible, voidcloth armour and voidcloth hat init/clear helpers. Synchronized cane trail placement, affinity and owner tracking. Also filled the existing waterballoon and Eets clear-helper omissions found in the full helper comparison; unrelated helpers for unsupported future equipment were left out.
5. Added `symbol_overrides_old` forwarding to `skinloader/skinloader.lua` so Wanda's four new body outfits retain their official old-form symbol overrides. New clothing entries also declare their character affinity.
6. Compared rendering fields for all existing clothing entries. Added official `symbol_hides = { "skirt", }` to the three `body_onepiece*_beach` and three `body_sailor*_beach` outfits. Updated `body_wathgrithr_ancient` and `hand_winona_20s` symbol lists and per-character overrides.

Assets:

- Added 82 `.dyn` / `.zip` pairs (164 files). Every new dynamic zip has its internal build name patched to the matching custom name.
- Refreshed five existing `.dyn` files: the three onepiece beach outfits, `body_wathgrithr_ancient`, and `hand_winona_20s`.
- Refreshed and patched two existing `.zip` files: `body_wathgrithr_ancient` and `hand_winona_20s`. The other affected clothing zips and `coldfirepit_an` assets already matched official content.

Version: `V6.4.1` -> `V6.5.0`.

Verification is static source/data and resource validation; no regression tests were written and no in-game rendering run was performed:

- normalized prefab coverage: 1803 / 1803, missing 0
- clothing residual: only the same five structural constants
- tracked prefab fields and complete top-level field-name sets: all 1803 mirror definitions match official
- category map: 372 / 372, no differences
- clothing rendering field comparison: no differences after the eight existing definitions were synchronized
- asset references: all 5292 references exist
- internal dynamic zip build names: all 2646 match their filenames
- duplicate prefab definitions: only the documented 16-name historical baseline
- definition comparison: `DEFINITIONS_OK`; category comparison: `CATEGORIES_OK`
- unified validator: `VALIDATION_OK`; Git whitespace preflight: passed

Workflow follow-up before committing this batch:

- Promoted the clothing rendering-field comparison to `tools/compare_clothing_definitions.ps1`. It compares all 1121 official clothing definitions and ignores only intentional inventory metadata and build remapping differences.
- Included the prefab, category and clothing comparisons in `validate_skin_update.ps1`, making the README's single validation command cover all three. Helper logic and clothing field forwarding remain manual review steps.
- Added staged whitespace validation: checking only `git diff --check` misses changes after they have been staged.
- Added an explicit scratch cleanup phase; the temporary comparison scripts from the previous update are now superseded by tracked tools.

### 2026-11-27: Added release group 187 skins, `stagehand_chess`, and refreshed existing assets

Official update source:

- `scripts.zip`: 57,421,257 bytes, timestamp `2026-11-27 19:06:20`
- `anim_dynamic.zip`: 17,355,834 bytes, timestamp `2026-11-27 19:06:20`

Normalized diff before update:

- `OFFICIAL_PREFAB_SKINS=1816`
- `MOD_PREFAB_SKINS_NORMALIZED=1803`
- `MISSING_PREFAB_SKINS=13`
- `OFFICIAL_CLOTHING_KEYS=1152`
- `MOD_CLOTHING_KEYS_NORMALIZED=1149`
- `MISSING_CLOTHING_KEYS=5` (only the five structural constants; clothing rendering fields unchanged)

Added 13 prefab definitions to both the official mirror (`scripts/prefabs/skinprefabs.lua`) and the active custom layer (`scripts/prefabs/kleiskinprefabs.lua`), and updated `scripts/prefabskins.lua` (including 4 new categories: `armor_rocky`, `bat_bosscorpsehat`, `king_cane`, `queen_torch`):

- New equipment categories (4, release group 187): `armor_rocky_spikey`, `hatbat_bosscorpse_vampire`, `king_cane_scorpion`, `queen_torch_lotus`
- Hallowed structures and items (7, release group 187): `fence_hallowed`, `fence_hallowed_item`, `fence_gate_hallowed`, `fencegate_hallowed_item`, `pighouse_hallowed`, `wall_hay_hallowed`, `wall_hay_halloweditem`
- Firepit (1, release group 187): `firepit_baker` (uses `Vector3(0, -30, 0)` in `firepit_init_fn`)
- Chess stagehand (1, release group 186): `stagehand_chess` (reuses `endtable_chess` build)

Existing definitions and helper updates:

1. Updated `endtable_chess` in both layers to add `granted_items = { "stagehand_chess", }` (custom layer: `{ "custom_stagehand_chess", }`).
2. Added the 4 official init/clear helper pairs (`armor_rocky`, `bat_bosscorpsehat`, `king_cane`, `queen_torch`) to `scripts/prefabskin.lua`, and synchronized the official `waterballoon_init_fn` / `waterballoon_clear_fn` base build fix (`"swap_waterballoon"` -> `"waterballoon"`). Verified `king_cane_init_fn` gem icon naming (`build_name .. "_" .. inst.gem`) works with `skinloader.lua`'s `inv_replica.SetImage` prefix stripping.

Assets:

- Added 9 new `.dyn` / `.zip` pairs (18 files): `armor_rocky_spikey`, `fence_gate_hallowed`, `fence_hallowed`, `firepit_baker`, `hatbat_bosscorpse_vampire`, `king_cane_scorpion`, `pighouse_hallowed`, `queen_torch_lotus`, `wall_hay_hallowed`. Every new `.zip` had its internal `build.bin` patched to the matching `custom_` name.
- Refreshed 16 existing skins whose official dynamic assets changed after 2026-10-23: both `.dyn` and patched `.zip` for `body_wormwood_pirate`, `tent_chess`, `researchlab_chess`, `reskin_tool_bouquet`, `reskin_tool_brush`, `reskin_tool_toilet`, `reskin_tool_wand`, `wanda_western`, `wanda_western_old`, `wanda_western_young`, `decor_phonograph_cawnival`, `decor_phonograph_fantasy`, `decor_phonograph_handmade`, `decor_phonograph_rose` (14 pairs); patched `.zip` only for `decor_phonograph_hallowed` and `decor_phonograph_western` (whose `.dyn` files were already byte-identical).

Version: `V6.5.0` -> `V6.6.0`.

Verification (static source/data and asset validation; no in-game run performed):

- normalized prefab coverage: 1816 / 1816, missing 0
- clothing residual: only the same five structural constants; clothing rendering fields: 1121 / 1121, `CLOTHING_OK`
- tracked prefab fields and complete top-level field-name sets: all 1816 mirror definitions match official; `skin_sound`: 25 / 25 / 25; `DEFINITIONS_OK`
- category map: 376 / 376, `CATEGORIES_OK`
- asset references: all 5310 references exist
- internal dynamic zip build names: all 2655 match their filenames
- duplicate prefab definitions: only the documented 16-name historical baseline
- unified validator: `VALIDATION_OK`; Git unstaged and staged whitespace preflight: passed
