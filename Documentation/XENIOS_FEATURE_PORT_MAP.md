# XeniOS native feature port map

## Source baseline

This map is based on the pinned upstream revision
`76d9d58c216d521abc9317c9d6d707f7b8f9bc27` in
`xenios-jp/XeniOS`. Keep upstream copyright headers and BSD-3-Clause terms
when modifying or redistributing its source.

## Important discovery

The pinned iOS host already contains a substantially more complete native
launcher than our SwiftUI prototype. It has a discovered-game library, file
import coordinator, per-game actions, cover-art cache, and a real installed
content manager for title updates and DLC. We should not recreate these systems
as disconnected SwiftUI placeholders. The first integration should customize
or extend the existing native host.

## Feature mapping

| X360-iOS prototype feature | Existing XeniOS native implementation | Port decision |
| --- | --- | --- |
| Game shelf / library | `ios_game_library.h/.mm`, `ios_game_library_store.h/.mm`, `ios_main_view_controller.mm` | Use native discovery and library store as the source of truth. |
| Import game / folder | `ios_document_import_coordinator.h/.mm`, `ios_file_transfer.h/.mm` | Use the native document picker and background copy flow. |
| Game cards / cover art | `ios_game_art.h/.mm`, `ios_game_tile_cell.h/.mm` | Use title-ID keyed cache and upstream art lookup rather than the prototype's Wikipedia guess. |
| Per-game controls / actions | `ios_game_actions_view_controller.h/.mm`, touch UI controllers | Connect to native actions and actual touch-layout support; do not label a static control legend as active input. |
| Per-game settings | Native settings hub and game actions controller | Reuse existing configuration path; do not keep informational-only settings as if they affect emulation. |
| Import DLC | `ios_game_content_view_controller.h/.mm`, `ios_content_management.h/.mm` | Use the actual title-ID based DLC/title-update importer and installed-content list. |
| Storage management | `ios_storage_view_controller.h/.mm`, `ios_storage.h/.mm` | Reuse native storage accounting and cleanup UI. |

## DLC behavior confirmed in the pinned source

The native content manager documents the standard layout:

```text
Documents/content/0000000000000000/{TITLE_ID}/{TYPE_ID}/{package}
```

- `00000002` identifies DLC.
- `000B0000` identifies title updates.
- DLC remains a package file, with an optional sibling `.data` directory.
- Title updates are stored as extracted folders.
- The importer reads package metadata, determines the title ID, copies or links
  content into the title-specific destination, and refreshes the library.
- The game content sheet lists installed DLC and title updates and supports
  removal.

Relevant declarations include `IOSSelectedContentPackage`,
`xe_read_selected_content_package`,
`xe_copy_content_package_into_root`, `xe_link_content_package_into_root`,
`xe_list_installed_content`, and `XeniaGameContentImporter`.

This is materially beyond our current prototype, which only notices a
`00000002` path marker and labels an imported item. Our scanner does not parse
and install the package. The native installer should own this workflow; do not
copy a marker-only import into the native content directory.

## Safe implementation sequence

1. Build the pinned upstream app on macOS and verify its current launcher.
2. Make a minimal native-host customization branch before moving large UI
   components. Preserve upstream copyright and license notices.
3. Identify the narrowest supported extension points in
   `ios_main_view_controller.mm` and the game action/content controllers.
4. Add our X360-iOS branding and library presentation only after preserving
   native game discovery, launch, cover caching, settings, touch controls,
   and content management.
5. Test imports with harmless, legally obtained sample packages and verify the
   displayed title ID and installed-content listing before claiming success.
6. Validate on a supported physical device. A successful compile alone does
   not prove that a game boots or that DLC works in a title.

## Not done

- No XeniOS source has been copied into this repository.
- No upstream native UI has been changed.
- No DLC has been imported or installed by X360-iOS.
- No native build or physical-device test has been run from this environment.
