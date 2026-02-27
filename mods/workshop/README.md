# Mod Drop Folder

Put each mod in its own subfolder here.

Example:

`mods/workshop/MyPvPBalanceMod/Info.json`

Expected:
- `Info.json` at mod folder root
- `PackageName` populated in `Info.json`
- Server-compatible install rules

Then deploy with:

```powershell
.\scripts\Deploy-PalServerMods.ps1
```
