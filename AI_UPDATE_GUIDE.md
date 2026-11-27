# DST Skin Mod AI Update Guide

Self-contained operational reference for maintaining `E:\Desktop\skin` across official *Don't Starve Together* updates. Full historical update logs live in [UPDATE_LOG.md](./UPDATE_LOG.md).

## Project Architecture

This mod is a skin-system injector, not a simple content pack:

- Remaps official skins into a local `custom_` namespace (`wilson_formal` -> `custom_wilson_formal`).
- Strips `custom_` at display/icon/ownership boundaries (`skinloader\skinloader.lua`) so local skins reuse official strings, icons, rarities, and pass ownership checks.
- Hooks `CreatePrefabSkin`, `SpawnPrefab`, `Sim:ReskinEntity`, and `AnimState:GetSkinBuild` so local builds render at runtime.
- Loads custom clothing/misc curios in `localskinmain.lua` (`_ModdedCurios`) and activates custom prefab skins via `PrefabFiles = { "kleiskinprefabs" }`.

## Official Data Locations

Default paths used by all helper scripts:

- `F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\scripts.zip`
- `F:\SteamLibrary\steamapps\common\Don't Starve Together\data\databundles\anim_dynamic.zip`
- `F:\SteamLibrary\steamapps\common\Don't Starve Together\data\anim\dynamic\`

If DST is installed elsewhere, pass `-OfficialScriptsZip <path>` (and optionally `-ModRoot <path>`) to any `.ps1` script in `tools\`, or `--anim-zip` / `--dyn-dir` / `--mod-root` to `tools\sync_skin_assets.py`.

## Repository File Map

- **Core runtime**: `modmain.lua`, `localskinmain.lua`, `skinloader\skinloader.lua`, `scripts\prefabsPostInit\*.lua`
- **Active data files (keep synced)**:
  - `scripts\prefabskins.lua` — prefab category map (official names, no `custom_` prefix)
  - `scripts\prefabs\skinprefabs.lua` — near-official mirror layer
  - `scripts\prefabs\kleiskinprefabs.lua` — active runtime `custom_` prefab skin layer
  - `scripts\prefabskin.lua` — `*_init_fn` / `*_clear_fn` helpers
  - `scripts\clothing_curios.lua` — active `custom_` clothing curios (`body`, `hand`, `legs`, `feet`)
  - `scripts\misc_curios.lua` — loading/emoji curios (not tracked by clothing diff tools)
- **Assets**: `anim\dynamic\custom_*.zip` and `anim\dynamic\custom_*.dyn`
- **Tracked workflow & tools (keep synced with workflow changes)**:
  - `AI_UPDATE_GUIDE.md`, `UPDATE_LOG.md`
  - `tools\_skin_common.ps1` — shared PowerShell constants & helpers (single source of truth for `$TrackedSemanticFields`)
  - `tools\compare_missing_skins.ps1` — normalized prefab (combined + custom layer) & clothing key coverage
  - `tools\compare_skin_definitions.ps1` — mirror field values/field-name sets, custom-layer coverage & metadata parity, `skin_sound` parity, `prefabskin.lua` helper coverage
  - `tools\compare_skin_categories.ps1` — `PREFAB_SKINS` category membership diff
  - `tools\compare_clothing_definitions.ps1` — clothing rendering field diff against official `scripts/clothing.lua`
  - `tools\sync_skin_assets.py` — detects updated official dynamic assets (`--check-updated`) and extracts/patches `.zip` + copies `.dyn` in memory (`sync`)
  - `tools\patch_build_name.py` — single-zip `build.bin` internal build-name patcher
  - `tools\validate_skin_update.ps1` — unified pre-commit validator (runs all comparisons, table/Lua balance checks, duplicate baseline, asset refs, zip build names, reverse refs, version & Git preflight)
- **Legacy initial-import files (not part of the skin sync workflow)**: `scripts\clothing.lua`, `scripts\skins_defs_data.lua`, `scripts\register_skin.lua` have remained untouched since initial import; do not edit them unless intentionally refactoring engine hooks.
- **Local-only ignored notes (never stage)**: `CLAUDE_GUIDE.md`, `blog.md`.

## Mirror Layer vs Active Custom Layer

Every newly supported official prefab skin must be added to **both** layers:

| Aspect | Mirror (`skinprefabs.lua`) | Active Custom (`kleiskinprefabs.lua`) |
| :--- | :--- | :--- |
| Skin ID | Official ID (`armor_rocky_spikey`) | `custom_` prefixed (`custom_armor_rocky_spikey`) |
| `assets` block | **Omitted** in this repo's mirror | Included for skins with local animation files, and also for item/stagehand/wall reuse entries (`fence*_item`, `stagehand_*`, `wall_*item`) pointing at the reused `custom_` files; `_p`/certain variants omit `assets`. Always match neighboring entries of the same prefab family. |
| `build_name_override` | Preserve official field verbatim when present | Set to the `custom_` runtime build name (or reused `custom_` build) |
| `init_fn` | Match official signature verbatim (usually `function(inst, skin_custom) xxx_init_fn(inst, "<name>", skin_custom) end`) | Usually `function(inst) xxx_init_fn(inst, "custom_<build>") end`; preserve extra official args such as `Vector3(...)` offsets |
| `granted_items` | Official IDs | `custom_`-prefixed IDs |
| `release_group` | Official numeric literal (e.g. `187`) | Shared variable `groupid` |

### Special Adaptation Rules

- **Character ghosts (`ghost_skin`)**: Do not blindly prefix. Standard character ghosts keep official builds (e.g. `ghost_wilson_build`); special/transform ghosts (e.g. `custom_ghost_wormwood_build`, Woodie transformations) use `custom_`. Always check neighboring skins for that character.
- **Portraits & sounds**: `share_bigportrait_name`, `fx_prefab` (e.g. `cane_chess_fx`), and `skin_sound` event paths stay official (no `custom_` prefix). Copy `skin_sound` tables into **both** mirror and custom layers.
- **Clothing (`clothing_curios.lua`)**: Valid clothing types are `body`, `hand`, `legs`, `feet` (`loading`/`emoji` belong to `misc_curios.lua`). Preserve official symbol fields (`symbol_overrides*`, `symbol_hides`, `symbol_in_base_hides`, `symbol_overrides_by_character`, `torso_tuck`, `legs_cuff_size`, `feet_cuff_size`, `has_leg_boot`, `has_nub`) and local character `affinity`. Verify every used clothing field is forwarded by `registerClothing` in `skinloader\skinloader.lua`.
- **Assets (`.zip` vs `.dyn`)**:
  - `.zip` contains `build.bin` (`BILD` magic, 4-byte LE name length at `0x10`, ASCII name at `0x14`). When runtime uses `custom_<name>`, patch `build.bin` via `tools\sync_skin_assets.py` (or `tools\patch_build_name.py`).
  - `.dyn` stores animation data only (no build name) — copy verbatim and rename with `custom_` prefix.
  - On Windows, always invoke **`python`** (never `python3`, which often hits the MS Store stub and exits 49).

## Current Known Diff State

Last checked: 2026-11-27

- official prefab skin count (normalized): `1816`
- mod prefab skin count (normalized): `1816` (`1790` active `custom_` entries + `26` documented exclusions: 19 `*_none` placeholders + 7 non-player/legacy entries in `tools\_skin_common.ps1`)
- official clothing key count: `1152` (`1121` clothing definitions)
- mod clothing key count (normalized): `1149` (residual: the 5 structural official constants `CLOTHING`, `CLOTHING_SFX`, `CLOTHING_SYMBOLS`, `footstep_layered`, `HIDE_SYMBOLS`)
- official `scripts.zip` timestamp: `2026-11-27 19:06:20`
- current update release group: `187`
- `skin_sound` coverage (official / mirror / custom): `25 / 25 / 25`
- version: `V6.6.0` (see [UPDATE_LOG.md](./UPDATE_LOG.md) for full batch history)

## Repository Caveats

- **Historical duplicates (16-name baseline)**: `skinprefabs.lua` and `kleiskinprefabs.lua` still retain 16 duplicated `CreatePrefabSkin` names (listed in `tools\_skin_common.ps1`). The validator allows this baseline and fails on any new duplicate. Before editing an existing skin, search both official and `custom_` names globally and update every duplicate consistently.
- **Tracked semantic fields**: Defined once in `$TrackedSemanticFields` inside `tools\_skin_common.ps1`. If official DST adds a new behaviour-bearing prefab field, add it there (the complete field-name-set check in `compare_skin_definitions.ps1` will alert you immediately).
- **Custom-layer intentional exceptions**: Upgraded chest skins remap `base_prefab` to `chestupgrade_stacksize_fx` / `chestupgrade_stacksize_taller_fx` (handled by `scripts\prefabsPostInit\*.lua`); `wall_ruins_thulecite` omits `wall_ruins_thulecite2` in `granted_items`. Both baselines are encoded in `tools\_skin_common.ps1` and `tools\compare_skin_definitions.ps1`.
- **Prefix helpers in Lua**: Use `start_with_that_prefix()` / `trip_that_prefix()` from `modmain.lua` rather than manual string slicing.

## Standard 6-Phase Update Procedure

### Phase 1: Detect Official Changes

1. Confirm official `scripts.zip`, `anim_dynamic.zip`, and `data\anim\dynamic\` exist; record timestamps and byte sizes of `scripts.zip` and `anim_dynamic.zip`.
2. Run all four comparison tools (or `validate_skin_update.ps1 -Fast`) to detect missing prefab/clothing names, changed existing definitions, category moves, missing `prefabskin.lua` helpers, and changed clothing rendering fields.
3. Run `python .\tools\sync_skin_assets.py --check-updated` to detect existing skins whose official `.zip`/`.dyn` assets were hotfixed since `Last checked`.
4. Reverse-search every newly added skin ID across **all** `.lua` files in `scripts.zip` (especially `prefabskins.lua`, `skinprefabs.lua`, `prefabskin.lua`, `clothing.lua`, `skin_affinity_info.lua`, and relevant `scripts/prefabs/*.lua`) to catch parent `granted_items`, variant links, FX prefabs, and `INV_IMAGE` icon hooks.

### Phase 2: Inspect & Classify

For every new or changed entry, inspect the exact official block in `scripts.zip` and determine:

1. Prefab skin vs clothing skin; base vs item.
2. Own dynamic assets vs build reuse (`build_name_override`); check neighboring entries in `kleiskinprefabs.lua` to match local `assets` and formatting conventions.
3. Required `init_fn` / `clear_fn` in `scripts\prefabskin.lua` and whether new base prefabs have special skin hooks (`GetSkinBuild`, `ChangeImageName`, follow FX, etc.) that need review against `skinloader\skinloader.lua`.
4. Special ghost rules (`ghost_skin`) or `registerClothing` field forwarding (for clothing updates).

### Phase 3: Apply Data & Helper Changes

1. Update `scripts\prefabskins.lua` (category membership, official naming).
2. Update mirror `scripts\prefabs\skinprefabs.lua` (official shape, alphabetical slot).
3. Update active `scripts\prefabs\kleiskinprefabs.lua` (`custom_` prefix, custom build/grant references, `groupid`).
4. Update `scripts\clothing_curios.lua` (and `skinloader\skinloader.lua` `registerClothing` if a new clothing field appeared).
5. Update `scripts\prefabskin.lua` for any new or changed official `*_init_fn` / `*_clear_fn` helpers.
6. Update every existing skin affected by reverse references (e.g. `granted_items`, tags, `init_fn` offsets) in **both** mirror and custom layers.

### Phase 4: Sync & Patch Animation Assets

Use `tools\sync_skin_assets.py` (no `7z` or `_tmp\` needed):

```powershell
# Preview or sync new & refreshed official assets (extracts + patches build.bin + copies .dyn)
python .\tools\sync_skin_assets.py sync <official_skin_id_1> <official_skin_id_2>
```

Use `--zip-only` when `.dyn` is already identical, or `python .\tools\patch_build_name.py <src.zip> <out.zip> <custom_name>` for standalone zip patching.

### Phase 5: Validate

1. While iterating, run fast validation (skips re-scanning unchanged zips):
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\validate_skin_update.ps1 -Fast -SkinId <id1,id2,...>
   ```
2. Before version bump/staging, run the full validator (verifies all 2,600+ dynamic zips) and confirm only the version-bump check remains if `modinfo.lua` has not been bumped yet.

### Phase 6: Version, Docs, Git Preflight & Cleanup

1. Bump `modinfo.lua` **and** `README.md` (`V<major>.<minor>.<patch>`: minor bump for new official content batches, patch bump for focused fixes).
2. Update `Current Known Diff State` in `AI_UPDATE_GUIDE.md` and append the batch record to [UPDATE_LOG.md](./UPDATE_LOG.md).
3. Inspect `git status --short`, stage only intended public mod files/assets, and verify `git diff --cached --name-only` contains no ignored local notes or temporary files.
4. Re-run the full validator **after staging** (`validate_skin_update.ps1 -SkinId <id1,id2,...>`) and confirm it ends with **`VALIDATION_OK`** (`failures=0`).
5. Remove any disposable scratch files in `_tmp\` or `__pycache__\` if created during ad-hoc investigation.

## High-Risk Mistakes

- Treating `MISSING_PREFAB_SKINS=0` as proof that existing definitions, helpers, or existing `.zip`/`.dyn` assets did not change.
- Updating only the mirror (`skinprefabs.lua`) or only the custom layer (`kleiskinprefabs.lua`), or forgetting reverse references like `granted_items`.
- Copying official `.zip` without patching `build.bin`, or using `python3` instead of `python` on Windows.
- Blindly prefixing `ghost_skin`, `share_bigportrait_name`, `fx_prefab`, or `skin_sound` event paths with `custom_`.
- Bumping `modinfo.lua` without syncing `README.md`, or staging ignored local notes (`CLAUDE_GUIDE.md`, `blog.md`).

## Command Reference (Windows / PowerShell)

```powershell
# 1. Coverage & individual comparisons (all accept -OfficialScriptsZip and -ModRoot)
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\compare_missing_skins.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\compare_skin_definitions.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\compare_skin_categories.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\compare_clothing_definitions.ps1

# 2. Detect existing official dynamic assets updated since Last checked
python .\tools\sync_skin_assets.py --check-updated

# 3. Extract, patch build.bin, and copy .dyn for new or refreshed skins
python .\tools\sync_skin_assets.py sync armor_rocky_spikey firepit_baker

# 4. Fast validation during iteration / Full validation before & after staging
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\validate_skin_update.ps1 -Fast -SkinId armor_rocky_spikey,firepit_baker
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\validate_skin_update.ps1 -SkinId armor_rocky_spikey,firepit_baker

# 5. Git preflight
git diff --check
git diff --cached --check
git status --short
git diff --cached --name-only
```

## Final Verification Checklist

- [ ] `compare_missing_skins.ps1`: `MISSING_PREFAB_SKINS=0`, `MISSING_CUSTOM_PREFAB_SKINS=0`, `MISSING_CLOTHING_KEYS=5` (only the 5 structural constants).
- [ ] `compare_skin_definitions.ps1`: `DEFINITIONS_OK` (mirror values & field sets, custom-layer coverage & metadata parity, `skin_sound` parity, `prefabskin.lua` helpers).
- [ ] `compare_skin_categories.ps1`: `CATEGORIES_OK`; `compare_clothing_definitions.ps1`: `CLOTHING_OK`.
- [ ] `sync_skin_assets.py --check-updated`: `ASSETS_UP_TO_DATE`.
- [ ] Reverse references & new prefab Lua hooks manually reviewed (including `init_fn` extra args and `registerClothing` forwarding).
- [ ] `modinfo.lua` and `README.md` versions match; `AI_UPDATE_GUIDE.md` baseline and `UPDATE_LOG.md` updated.
- [ ] Only public files staged; full `validate_skin_update.ps1` after staging ends with **`VALIDATION_OK`**.
