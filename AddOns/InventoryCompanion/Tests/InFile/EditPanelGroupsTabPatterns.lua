-- Run-RuleTests.py adds this to the end of Tracking/EditPanelGroupsTabPatterns.lua, so that it reaches that file's locals.
function this.RunGroupMarkerAcceptanceTests()
    local originalDrafts, originalGroup, originalProfile = draftMarkers, draftGroupName, draftProfile
    local results = {}
    local function Run(name, callback)
        local ok, err = pcall(callback)
        results[#results + 1] = (ok and "PASS " or "FAIL ") .. "Acceptance editor: " .. name
            .. (ok and "" or ": " .. tostring(err))
    end
    ClearMarkerDrafts()
    Run("add, replace, deduplicate, move and delete markers", function()
        local key = "acceptance"
        SaveMarkerChange(key, nil, nil, 1, "include")
        SaveMarkerChange(key, nil, nil, 2, "include")
        SaveMarkerChange(key, 1, "include", 2, "exclude")
        local conditions = this.GetRuntimeRules()[key].markerConditions
        assert(#conditions.include == 0 and #conditions.exclude == 1 and conditions.exclude[1] == 2)
        SaveMarkerChange(key, 2, "exclude", 2, "include")
        conditions = this.GetRuntimeRules()[key].markerConditions
        assert(#conditions.include == 1 and conditions.include[1] == 2 and #conditions.exclude == 0)
        SaveMarkerChange(key, 2, "include", nil, nil)
        assert(this.GetRuntimeRules()[key].markerConditions == nil)
    end)
    Run("drafts stay unsaved and clear on group/profile departure and close", function()
        local before = this.CopySavedValue(this.GetSettingsProfile())
        local profile = this.GetSettingsProfile()
        local draft = AddMarkerDraft("acceptance", profile)
        assert(#draftMarkers == 1 and draft.isExclusion == false)
        ClearDepartedMarkerDrafts("acceptance", profile)
        assert(#draftMarkers == 1)
        RemoveMarkerDraft(draft)
        assert(#draftMarkers == 0)
        AddMarkerDraft("acceptance", profile)
        ClearDepartedMarkerDrafts("another", profile)
        assert(#draftMarkers == 0)
        AddMarkerDraft("acceptance", profile)
        ClearDepartedMarkerDrafts("acceptance", {})
        assert(#draftMarkers == 0)
        AddMarkerDraft("acceptance", profile)
        ClearMarkerDrafts()
        assert(#draftMarkers == 0 and draftGroupName == nil and draftProfile == nil)
        assert(LibTimsUtilities.ValuesEqual(before, profile), "Draft changed saved profile")
    end)
    draftMarkers, draftGroupName, draftProfile = originalDrafts, originalGroup, originalProfile
    return results
end
