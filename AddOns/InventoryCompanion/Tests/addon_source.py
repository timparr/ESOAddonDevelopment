"""InventoryCompanion's own source, from a folder or from a commit, for the offline tests and checks."""
from pathlib import Path
import subprocess

MANIFESTS = ("InventoryCompanion.txt", "InventoryCompanion_DEV.txt")  # Older versions have the second.
OLD_DATABASE = "Tracking/ItemDatabase.lua"
# The files that hold what Tracking/ItemDatabase.lua held before it was divided. Only those in the manifest count.
DATABASE_PARTS = {"Core/SettingsChecks.lua", "Core/SettingsUpgrade.lua", "Core/CurrentSettings.lua",
    "Tracking/Groups.lua", "Tracking/GroupEditing.lua", "Tracking/ListsAndUndo.lua",
    "Tracking/ItemMatching.lua", "Tracking/Notifications.lua", OLD_DATABASE,
    "Tracking/CurrencyChoices.lua"}  # Not from ItemDatabase, but Notifications needs it while it loads.
# The same for Tracking/CurrencyPanel.lua, which kept its name.
CURRENCY_PARTS = {"Tracking/CurrencyChoices.lua", "Tracking/Notifications.lua", "Tracking/CurrencyPanel.lua"}
# The same for Banking/BankTransfers.lua.
TRANSFER_PARTS = {"Banking/TransferState.lua", "Banking/GuildBankTransfers.lua", "Banking/ChestMerging.lua",
    "Banking/ItemMenuTransfers.lua", "Banking/GroupTransfers.lua", "Banking/BankTransfers.lua"}
OLD_AUTOCATEGORY = "Tracking/AutoCategoryIntegration.lua"
# The same for that file. Two of them also hold the last functions of ItemDatabase.lua.
AUTOCATEGORY_PARTS = {"Tracking/AutoCategoryState.lua", "Tracking/AutoCategoryGroups.lua", "Tracking/AutoCategoryOrder.lua",
    "Tracking/AutoCategorySync.lua", "Tracking/AutoCategoryReports.lua", "Tracking/AutoCategoryWindows.lua", OLD_AUTOCATEGORY}
OLD_GROUPS_TAB = "Tracking/EditPanelGroupsTab.lua"
# The same for that file, which kept its name.
GROUPS_TAB_PARTS = {"Tracking/EditPanelGroupsTabPatterns.lua", OLD_GROUPS_TAB}


class AddonSource:
    def __init__(self, root: Path, commit: str | None = None):
        self.root, self.commit = root, commit
        names = ([path.name for path in root.iterdir()] if commit is None else subprocess.check_output(
            ["git", "ls-tree", "--name-only", commit], cwd=root, text=True).splitlines())
        self.manifest = next((name for name in MANIFESTS if name in names), None)
        if self.manifest is None:
            raise SystemExit(f"InventoryCompanion's manifest was not found: {root} {commit or ''}")
        lines = [line.strip() for line in self.read(self.manifest).splitlines()]
        self.files = [line.replace("\\", "/") for line in lines
            if line.endswith(".lua") and not line.startswith(("#", "-", ";"))]
        self.database_files = [name for name in self.files if name in DATABASE_PARTS]
        if not self.database_files:
            raise SystemExit(f"The manifest lists neither {OLD_DATABASE} nor the files that replaced it: {root} {commit or ''}")

    def read(self, name: str) -> str:
        if self.commit is None:
            return (self.root / name).read_text(encoding="utf-8-sig")
        return subprocess.check_output(
            ["git", "--no-pager", "show", f"{self.commit}:{name}"], cwd=self.root).decode("utf-8-sig")

    def with_successors(self, names) -> list[str]:
        """The same list, with the files that replaced them in the place of ItemDatabase.lua, AutoCategoryIntegration.lua
        and EditPanelGroupsTab.lua."""
        successors = {OLD_DATABASE: self.database_files,
            OLD_AUTOCATEGORY: [name for name in self.files if name in AUTOCATEGORY_PARTS],
            OLD_GROUPS_TAB: [name for name in self.files if name in GROUPS_TAB_PARTS]}
        result = []
        for name in names:
            result.extend(successors.get(name.replace("\\", "/"), [name]))
        return result

    def joined(self, names) -> str:
        """Several files as one text. Each keeps its locals to itself, as in the game."""
        return "\n".join(f"do\n{self.read(name)}\nend" for name in names)

    def database_text(self, leave_out=()) -> str:
        return self.joined(name for name in self.database_files if name not in leave_out)

    def currency_text(self) -> str:
        return self.joined(name for name in self.files if name in CURRENCY_PARTS)

    def autocategory_text(self) -> str:
        return self.joined(name for name in self.files if name in AUTOCATEGORY_PARTS)

    def transfer_text(self) -> str:
        return self.joined(name for name in self.files if name in TRANSFER_PARTS)
