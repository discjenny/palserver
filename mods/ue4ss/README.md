# UE4SS Mod Drop Folder

Put each UE4SS mod in its own subfolder here.

Example:

`mods/ue4ss/PalZones/`

`mods/ue4ss/mods.txt` is treated as source-of-truth and is copied to the target UE4SS mods directory on deploy.

Deploy to the server with:

```powershell
.\scripts\Deploy-UE4SSMods.ps1
```

Default target path:

`C:\Program Files (x86)\Steam\steamapps\common\PalServer\Pal\Binaries\Win64\ue4ss\Mods`
