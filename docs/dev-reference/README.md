# Palworld Modding Dev Reference

This folder is a local reference pack for agents working in this repo.

## Quick Answer: SDK / Modding Kit Status
- There is no official full gameplay SDK or Unreal editor mod kit published by Pocketpair.
- Official support exists for server mod packaging/loading (`Info.json`, `PalModSettings.ini`) and server operations docs.
- Most custom gameplay/server behavior is currently built with community tooling (UE4SS, PalDefender API, schema projects).

## Recommended Stack For This Repo
1. Use official server mod packaging for stable deploy behavior.
2. Build custom UE4SS Lua mods in `mods/ue4ss/` (clear source, no obfuscation).
3. Use PalDefender REST API only for controlled admin automation.
4. Treat community schema/dev-kit repos as references, not hard runtime dependencies.

## Local Downloads
Run this from repo root to pull/update upstream references:

```powershell
.\scripts\Sync-DevReferenceDocs.ps1
```

Downloaded pages are saved in:
- `docs/dev-reference/upstream/`
- `docs/dev-reference/upstream/manifest.json`

## Sources
- Official Palworld server docs: https://tech.palworldgame.com/dedicated-server-guide
- Official Palworld mod loading docs: https://tech.palworldgame.com/settings-and-operation/mod
- Official Palworld REST API docs: https://tech.palworldgame.com/api/rest-api/palwold-rest-api
- UE4SS docs: https://docs.ue4ss.com/
- UE4SS releases: https://github.com/UE4SS-RE/RE-UE4SS/releases
- UE4SS Palworld experimental branch (community): https://github.com/Okaetsu/RE-UE4SS/releases/tag/experimental-palworld
- PalDefender repo/wiki: https://github.com/Ultimeit/PalDefender
- PalDefender releases: https://github.com/Ultimeit/palguard/releases
- PalSchema docs (community): https://okaetsu.github.io/PalSchema/docs/gettingstarted
- PalworldModdingKit repo (community): https://github.com/localcc/PalworldModdingKit
