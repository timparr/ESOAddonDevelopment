# ESO API in VS Code

Preserved from the former IC `Project\DevDocs\DeveloperSetup.md`; the rest of
that guide was obsolete and was intentionally removed.

The workspace configures Lua Language Server for Lua 5.1 and loads local ESO API definitions from the ignored `generated-eso-api/luals` directory in the MAS root (`C:\Git\ESOAddonDevelopment`). Each add-on's `.vscode/settings.json` points `Lua.workspace.library` at that folder. These generated files are editor-only and must never be added to an add-on manifest.

The API definitions are generated with the community [ESO-LuaLS-Generator](https://github.com/Hydra9268/ESO-LuaLS-Generator) from [UESP ESO API exports](https://esoapi.uesp.net/current/index.html). For a new development machine:

1. Install the VS Code **Lua** extension (Lua Language Server) and Python 3.12.
2. Clone the generator to `%USERPROFILE%\Documents\ESO-LuaLS-Generator`:

   ```powershell
   git clone https://github.com/Hydra9268/ESO-LuaLS-Generator.git "$env:USERPROFILE\Documents\ESO-LuaLS-Generator"
   ```

3. From the MAS root, generate and install the local definitions:

   ```powershell
   & ".\AddOns\InventoryCompanion\DevDocs\UpdateESOApiLibrary.ps1"
   ```

Reload the VS Code window after initial generation or after updating the API.

To refresh the generator and its bundled UESP exports later:

```powershell
git -C "$env:USERPROFILE\Documents\ESO-LuaLS-Generator" pull --ff-only
& ".\AddOns\InventoryCompanion\DevDocs\UpdateESOApiLibrary.ps1"
```
