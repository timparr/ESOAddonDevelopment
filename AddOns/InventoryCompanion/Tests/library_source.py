"""LibTimsUtilities' real source, for the offline tests of an addon that uses it."""
from pathlib import Path
import subprocess

mas_root = Path(__file__).resolve().parents[3]


def addon_folder(name: str, given: Path | None) -> Path:
    """The folder that was given, or else the one in the addon's release profile. It must hold the addon."""
    if given is None:
        command = (
            "$ErrorActionPreference = 'Stop'; "
            f". '{mas_root / 'Release Tools' / 'AddonProfile.ps1'}'; "
            f"$p = Get-AddonProfile -Name {name}; "
            "[Console]::Write($p.CheckoutPath)"
        )
        try:
            given = Path(subprocess.check_output(
                ["pwsh", "-NoProfile", "-Command", command], cwd=mas_root, text=True
            ).strip())
        except (OSError, subprocess.CalledProcessError) as error:
            raise SystemExit(f"Could not resolve {name} checkout from the MAS profile: {error}") from error
    folder = given.expanduser().resolve()
    if not (folder / f"{name}.txt").is_file():
        raise SystemExit(f"{name} checkout or manifest was not found: {folder}")
    return folder


class LibrarySource:
    """The library's files, in the order of its manifest.

    Left out: its start-up file and its own tests, which need its saved data, and the icon picker, which
    needs stand-ins for its controls. A test that has those loads `picker_files` itself. The file with the
    library's old names is left out too, so that a test fails when the addon uses one.
    """

    def __init__(self, root: Path):
        manifest = root / "LibTimsUtilities.txt"
        if not manifest.is_file():
            raise SystemExit(f"LibTimsUtilities checkout or manifest was not found: {root}")
        names = [line.strip() for line in manifest.read_text(encoding="utf-8-sig").splitlines()]
        names = [name for name in names if name.endswith(".lua") and not name.startswith(("#", "-", ";"))]
        missing = [name for name in names if not (root / name).is_file()]
        if missing:
            raise SystemExit(f"LibTimsUtilities files are missing in {root}: {', '.join(missing)}")
        sources = {name: (root / name).read_text(encoding="utf-8-sig") for name in names}
        self.root = root
        self.picker_files = {name: text for name, text in sources.items() if Path(name).name.startswith("Icon")}
        self.files = {name: text for name, text in sources.items()
            if name not in self.picker_files and name not in ("LibTimsUtilities.lua", "OldNames.lua") and not name.endswith("Tests.lua")}
        if not self.files:
            raise SystemExit(f"The LibTimsUtilities manifest lists no source files: {manifest}")

    def load(self, runtime) -> None:
        """Load the library into a Lua runtime. Its event registrations are swallowed while it loads."""
        runtime.execute("""
        LibTimsUtilities = { Name = 'LibTimsUtilities' }
        TestEventManager = EVENT_MANAGER
        EVENT_MANAGER = { RegisterForEvent = function() end }
        """)
        for name, text in self.files.items():
            runtime.execute(text, name="LibTimsUtilities/" + name)
        runtime.execute("EVENT_MANAGER, TestEventManager = TestEventManager, nil")
        if runtime.eval("LibTimsUtilities.Messages == nil"):
            raise SystemExit(f"LibTimsUtilities in {self.root} is too old: it doesn't have its groups, such as Messages. "
                "Name a newer checkout with --library-root.")
