# UE4SS Runtime Drop Folder

Put UE4SS runtime package files in:

`mods/ue4ss-runtime/package`

Required layout:
- `dwmapi.dll` (proxy DLL in Win64 root)
- `ue4ss\...` (UE4SS.dll, settings, Mods, etc.)

Deploy with:

```powershell
.\scripts\Deploy-UE4SSRuntime.ps1
```
