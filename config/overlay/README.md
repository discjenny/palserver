# Server Config Overlay

Everything under this folder is copied to the PalServer root by:

`.\scripts\Deploy-All.ps1`

Use server-root-relative paths.

Example:

`config/overlay/Pal/Saved/Config/WindowsServer/PalWorldSettings.ini`

Notes:
- Existing target files/folders are backed up before overwrite.
- Keep only files you intentionally want to enforce on deploy.
