# Palworld Server Mod Development Guide

Last validated against upstream snapshots on 2026-02-27.

This guide is for this repository's workflow on a Windows dedicated server.

## 1) What is officially supported vs community tooling

- Officially documented by Pocketpair:
  - Dedicated server mod loading and packaging flow (`Mods/Workshop`, `Info.json`, `PalModSettings.ini`, `ActiveModList`, restart to deploy).
  - Server operations APIs (RCON and REST), not full gameplay hook docs.
- Community-driven development surface:
  - UE4SS runtime for Lua/C++ hooks, reflection, and dumpers.
  - PalworldModdingKit (`localcc/PalworldModdingKit`) for Unreal-side mod authoring.
  - Schema/data projects (for discovery and compatibility work).

Practical reality: most custom server behavior mods are built with community tooling, then deployed through the official server mod loading pipeline.

## 2) Repo-first architecture

- `mods/workshop/`: official server mod packages (`Info.json` required at mod root).
- `mods/ue4ss-runtime/package/`: UE4SS runtime payload (proxy DLL + `ue4ss/` tree).
- `mods/ue4ss/`: UE4SS Lua/BP mods and managed `mods.txt`.
- `mods/paldefender/package/`: PalDefender binaries/config (optional admin stack).
- `scripts/`: deploy/start/hardening automation.

Use this split:
- Official package deployment and activation: `mods/workshop` + `Deploy-PalServerMods.ps1`.
- Runtime hooks and script logic: `mods/ue4ss` + `Deploy-UE4SSMods.ps1`.

## 3) End-to-end development loop

1. Build your mod logic.
2. Put packaged server mod content under `mods/workshop/<mod-folder>/Info.json`.
3. Put UE4SS hook scripts under `mods/ue4ss/<YourMod>/scripts/main.lua` if used.
4. Update `mods/ue4ss/mods.txt` if using UE4SS Lua mods.
5. Deploy with one command:

```powershell
.\scripts\Deploy-All.ps1
```

6. Start local-only test server:

```powershell
.\scripts\Start-PalServerLocalOnly.ps1
```

7. Validate logs, iterate, redeploy, restart.

Fast iteration examples:

```powershell
.\scripts\Deploy-UE4SSMods.ps1
.\scripts\Deploy-PalServerMods.ps1
.\scripts\Deploy-All.ps1 -SkipUE4SSMods -SkipOfficialMods
```

## 4) Official package requirements (server mods)

For each mod folder in `mods/workshop/`:
- `Info.json` must exist at mod root.
- `PackageName` in `Info.json` is what gets written to `ActiveModList`.
- Server-compatible install rules must include `IsServer=true`.

This repo's `Deploy-PalServerMods.ps1` does the following:
- Copies each mod folder into `PalServer\Mods\Workshop\`.
- Parses each `Info.json` and collects unique `PackageName` values.
- Rewrites `PalServer\Mods\PalModSettings.ini` with:
  - `[PalModSettings]`
  - `bGlobalEnableMod=true`
  - one `ActiveModList=<PackageName>` per mod.
- Warns if `InstallRules.IsServer=true` is missing.

`Info.json` note:
- Use the official/community schema for your exact rule structure.
- At minimum, ensure `PackageName` is correct and the mod declares server support.

## 5) UE4SS hook development (where variables/hooks are exposed)

UE4SS is where most runtime hook access comes from.

Minimal Lua mod layout:

```text
mods/ue4ss/MyServerLuaMod/
  scripts/
    main.lua
mods/ue4ss/mods.txt
```

`mods.txt` entry format:

```text
MyServerLuaMod : 1
```

Example `main.lua` skeleton:

```lua
print("[MyServerLuaMod] loaded")

-- Replace with a real UFunction path discovered from dumps/live inspection.
local FUNCTION_PATH = "/Script/Engine.PlayerController:ClientRestart"

local pre_id, post_id = RegisterHook(FUNCTION_PATH, function(Context, ...)
    print("[MyServerLuaMod] hook fired: " .. FUNCTION_PATH)
end)
```

Important UE4SS hook caveats:
- The target `UFunction` must already exist in memory when you register the hook.
- `RegisterHook` does not support delegate functions.

## 6) Discovering variables/functions/hooks in practice

Use UE4SS discovery tooling instead of guesswork:

1. Use UE4SS dumpers to generate reflected class/function data.
2. Use Live View to inspect loaded objects at runtime.
3. Identify candidate `UFunction` paths and property names.
4. Add targeted hooks and log parameters.
5. Keep a compatibility matrix per Palworld patch (hook paths can shift after updates).

Tip:
- Keep mod logic in readable source form during development. Obfuscation makes debugging and version migration significantly harder.

## 7) Using PalworldModdingKit (localcc) in this workflow

`localcc/PalworldModdingKit` is a community Unreal modding kit and is commonly used to author gameplay content.

Recommended usage in this repo:
- Use PalworldModdingKit for authoring/building content.
- Package output into a server-compatible mod folder with `Info.json`.
- Drop that package into `mods/workshop/<mod-folder>/`.
- Use this repo's deploy scripts for deterministic server rollout.

Treat PalworldModdingKit and related wiki docs as community resources that may move quickly across game versions.

## 8) Validation checklist

1. Script syntax and structure are valid.
2. `Info.json` parses and has `PackageName`.
3. Server install rules include `IsServer=true`.
4. `Deploy-All.ps1` completes without fatal errors.
5. `PalModSettings.ini` contains expected `ActiveModList` lines.
6. UE4SS runtime is present (`Pal\Binaries\Win64\ue4ss\UE4SS.dll` and `MemberVariableLayout.ini`).
7. UE4SS mod appears in `Pal\Binaries\Win64\ue4ss\Mods\mods.txt`.
8. Server boots and logs confirm expected mod behavior.

## 9) Common failure modes

- Mod copied but not activated:
  - `PackageName` mismatch or missing `ActiveModList` entry.
- "Works locally, not on dedicated server":
  - Mod lacks `IsServer=true` rule.
- Hook never fires:
  - Wrong `UFunction` path or function not yet loaded in memory.
- Breakage after game update:
  - UE4SS/runtime mismatch; refresh runtime and re-validate hook paths.
- Hard-to-debug production issues:
  - Obfuscated Lua without source map/version pinning.

## 10) References

- Official dedicated server/mod docs:
  - https://tech.palworldgame.com/dedicated-server-guide
  - https://tech.palworldgame.com/settings-and-operation/mod
- Official server APIs:
  - https://tech.palworldgame.com/api/rest-api/palwold-rest-api
- UE4SS docs:
  - https://docs.ue4ss.com/
  - https://docs.ue4ss.com/dev/guides/creating-a-lua-mod.html
  - https://docs.ue4ss.com/dev/lua-api/global-functions/registerhook.html
  - https://docs.ue4ss.com/dev/feature-overview/dumpers.html
  - https://docs.ue4ss.com/dev/feature-overview/live-view.html
- Community resources:
  - https://github.com/localcc/PalworldModdingKit
  - https://pwmodding.wiki/docs/developers/palworld-modding-kit/installation
  - https://okaetsu.github.io/PalSchema/docs/gettingstarted
