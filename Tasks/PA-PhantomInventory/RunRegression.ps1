param(
    [string]$AddonRoot = 'C:\Users\timpa\OneDrive\Documents\Elder Scrolls Online\live\AddOns\PersonalAssistant'
)

$env:PA_TEST_ADDON_ROOT = $AddonRoot
$env:PA_TEST_DIR = $PSScriptRoot
@'
import os
from pathlib import Path
from lupa.lua51 import LuaRuntime

root = Path(os.environ["PA_TEST_ADDON_ROOT"])
tests = Path(os.environ["PA_TEST_DIR"])
for name in ("FullPatchRegression.lua", "PrePickupLockRegression.lua"):
    lua = LuaRuntime(unpack_returned_tuples=True)
    env = lua.globals()
    env.EVENT_MANAGER_PATH = str(root / r"Utilities\EventManager.lua")
    env.COMMON_PATH = str(root / r"PersonalAssistantBanking\PABanking\PABankingCommon.lua")
    env.PA_BANKING_COMMON_PATH = env.COMMON_PATH
    env.BANKING_PATH = str(root / r"PersonalAssistantBanking\PABanking\PABanking.lua")
    print("Running", name, flush=True)
    lua.execute((tests / name).read_text(encoding="utf-8"))
'@ | python -
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
