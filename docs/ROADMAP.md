# Roadmap

KirokuVN is in its early planning stage. This roadmap describes the intended
direction and may change as the project evolves.

## v0.1 — Library & VNDB Sync (Desktop)

Goal: a usable Windows app to organize and launch a local visual novel
collection, with metadata from VNDB.

### Library management

- [ ] Add a game manually (select game folder and `.exe`)
- [ ] Edit and remove game entries
- [ ] Launch a game directly from the app
- [ ] Browse the collection (grid view with covers)
- [ ] Search, sort, and filter the library

### VNDB sync

- [ ] Search VNDB and link a local entry to a VN
- [ ] Fetch core metadata: title, developer, release date, estimated length,
      synopsis, cover image
- [ ] Game detail page showing the synced metadata
- [ ] Button to open the game's VNDB page in the browser
      (useful for checking the Releases tab for patches)
- [ ] Manual re-sync of metadata
- [ ] Cache metadata locally so the library works offline

## v0.2 — Richer Details

- [ ] Screenshot gallery with content filter (Safe / Suggestive / Explicit)
- [ ] Character list
- [ ] Play time tracking and play status (Playing / Completed / etc.)
- [ ] Automatic folder scanning to detect games

## v0.3 — Polish & First Public Release

- [ ] Installer / portable build
- [ ] Settings (language, library paths, content filter defaults)
- [ ] Documentation for users and contributors

## Future

- [ ] Android companion app
- [ ] Cross-device save data sync

## Out of Scope

- Distributing game files or patches
- Bypassing DRM
- Building a Windows x86 emulator from scratch
