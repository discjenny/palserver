# Repository Guidelines

## Project Structure & Module Organization
This repo is the control plane for a Windows Palworld dedicated server.
Current baseline: UE4SS experimental/prerelease channel (not legacy 3.0.1 stable layout).

- `scripts/`: deployment, launch, and firewall automation.
- `config/overlay/`: server-root-relative config files merged into production.
- `mods/workshop/`: official Palworld mod packages (`Info.json` required).
- `mods/ue4ss-runtime/package/`: UE4SS proxy DLL + `ue4ss/` runtime tree (`MemberVariableLayout.ini` required).
- `mods/ue4ss/`: UE4SS Lua/BP mods and managed `mods.txt`.
- `mods/paldefender/package/`: PalDefender binaries and config.

## Modding Reality
- There is no official full Palworld gameplay SDK/editor mod kit currently published.
- Official support is primarily dedicated-server operations plus server mod loading (`Info.json`/`PalModSettings.ini` flow).
- Custom gameplay/server behavior in this repo is implemented with community tooling (UE4SS, PalDefender API, schema/tooling projects).
- Keep local references fresh with `.\scripts\Sync-DevReferenceDocs.ps1`; snapshots live in `docs/dev-reference/upstream/`.

## Script Reference
- `scripts/Deploy-All.ps1`: orchestrates all deploy steps; supports skip flags and optional continue-on-error.
- `scripts/Deploy-UE4SSRuntime.ps1`: deploys UE4SS runtime to `Pal\Binaries\Win64`; backs up replaced files and removes legacy layout files.
- `scripts/Deploy-UE4SSMods.ps1`: copies repo UE4SS mods into `Pal\Binaries\Win64\ue4ss\Mods` and overlays `mods.txt`.
- `scripts/Deploy-PalDefender.ps1`: deploys `d3d9.dll`/`PalDefender.dll` package content with timestamped backups.
- `scripts/Deploy-PalServerMods.ps1`: copies workshop mods and rewrites `Mods\PalModSettings.ini` (`ActiveModList=` entries).
- `scripts/Start-PalServerLocalOnly.ps1`: launches server without `-publiclobby`; defaults to `127.0.0.1:8211`.
- `scripts/Set-PalServerLoopbackOnly.ps1`: creates inbound UDP block rule for the server port (requires admin PowerShell).
- `scripts/Sync-DevReferenceDocs.ps1`: downloads current official/community reference pages into `docs/dev-reference/upstream/` and writes `manifest.json`.

## Build, Test, and Development Commands
- `.\scripts\Deploy-All.ps1`: full deploy from repo to server install.
- `.\scripts\Deploy-All.ps1 -SkipUE4SSMods -SkipOfficialMods`: runtime/config-only iteration.
- `.\scripts\Start-PalServerLocalOnly.ps1`: local-only server start.
- `.\scripts\Set-PalServerLoopbackOnly.ps1 -Port 8211`: optional network hardening.
- `.\scripts\Sync-DevReferenceDocs.ps1`: refresh local docs snapshots for agent reference.

## Coding Style & Naming Conventions
- Use PowerShell `Verb-Noun` naming and 4-space indentation.
- Keep scripts idempotent and backup-aware before overwrite/delete.
- Prefer ASCII in scripts/docs; use clear parameter names (`-PalServerRoot`, `-Skip...`).

## Testing Guidelines
1. Validate syntax for edited scripts.
2. Run targeted deploy script first.
3. Run one full deploy and boot test; verify UE4SS/PalDefender startup logs.

## Commit & Pull Request Guidelines
- Use focused imperative commits (example: `fix ue4ss runtime layout deploy`).
- In PRs, include changed scripts, validation commands, and rollback notes.

## Security & Configuration Tips
- Do not commit real API tokens, bearer tokens, or private keys.
- Verify hashes and provenance for binary mod/runtime updates.
- Keep server private by default (no `-publiclobby`, no port forwarding).

## Sources
- Palworld dedicated server docs: https://tech.palworldgame.com/dedicated-server-guide
- UE4SS docs: https://docs.ue4ss.com/
- UE4SS releases/prereleases (experimental): https://github.com/UE4SS-RE/RE-UE4SS/releases
- UE4SS Palworld experimental release (includes MemberVariableLayout.ini): https://github.com/Okaetsu/RE-UE4SS/releases/tag/experimental-palworld
- PalDefender repo/wiki: https://github.com/Ultimeit/PalDefender
- PalDefender releases: https://github.com/Ultimeit/palguard/releases
