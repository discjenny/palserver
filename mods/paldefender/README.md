# PalDefender Drop Folder

Put PalDefender package files in:

`mods/paldefender/package`

Use the same layout they should end up with under:

`C:\Program Files (x86)\Steam\steamapps\common\PalServer\Pal\Binaries\Win64`

Typical files include:

- `d3d9.dll`
- `PalDefender.dll`
- optional config/data files or folders from the release package

Deploy with:

```powershell
.\scripts\Deploy-PalDefender.ps1
```
