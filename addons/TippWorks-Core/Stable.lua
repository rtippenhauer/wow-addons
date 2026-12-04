local _, ns = ...
local TW = ns.TW

-- Beast Mastery second pet. Midnight's stable window lost the Animal Companion
-- slot (Dec 2026, Blizzard bug), so the second pet can't be set there. This
-- panel opens beside the stable for hunters and lists your pets (filter or
-- group them by family); click one to see its model, then "Make second pet"
-- puts it in that slot - the same C_StableInfo.SetPetSlot(pet, 6) the
-- community /run workaround uses.
local Print = TW.Printer("Pet")
local ROW_H, LIST_W, PREVIEW_W, ROWS = 22, 300, 230, 14
local win, rows, filterBox, familyBtn, groupBox, scroll, preview = nil, {}, nil, nil, nil, nil, nil
local pets, current, selected = {}, nil, nil
local sdb -- TW.db.stable: pos, family (filter), group (bool)

local function SecondSlot()
    local c = Constants and Constants.PetConsts_PostCata
    return type(c) == "table" and tonumber(c.EXTRA_PET_STABLE_SLOT_LUA_INDEX) or 6
end

local function AtStable()
    return C_StableInfo and C_StableInfo.IsAtStableMaster and TW.Safe(C_StableInfo.IsAtStableMaster) or (StableFrame and StableFrame:IsShown()) or false
end

-- Every pet: the second pet, the five Call Pet slots, then the stable.
local function Collect()
    wipe(pets)
    current = nil
    local second = SecondSlot()
    local function add(p, where, slot)
        slot = slot or type(p) == "table" and p.slotID
        if type(p) == "table" and slot and p.name then
            pets[#pets + 1] = { slot = slot, name = p.name, icon = p.icon, family = p.familyName or "?",
                spec = p.specialization, level = p.level, displayID = p.displayID, creatureID = p.creatureID,
                exotic = p.isExotic, where = where }
            return pets[#pets]
        end
    end
    local cur = C_StableInfo.GetStablePetInfo and TW.Safe(C_StableInfo.GetStablePetInfo, second)
    if type(cur) == "table" then current = add(cur, "second", second) end
    for _, p in ipairs(TW.Safe(C_StableInfo.GetActivePetList) or {}) do
        if p.slotID ~= second then add(p, "call") end
    end
    local stabled = TW.Safe(C_StableInfo.GetStabledPetList) or {}
    table.sort(stabled, function(a, b) return tostring(a.name) < tostring(b.name) end)
    for _, p in ipairs(stabled) do
        if p.slotID ~= second then add(p, "stable") end
    end
end

local function Families()
    local count, list = {}, {}
    for _, p in ipairs(pets) do
        if not count[p.family] then list[#list + 1] = p.family end
        count[p.family] = (count[p.family] or 0) + 1
    end
    table.sort(list)
    return list, count
end

local function SetSecond(slot, name)
    if InCombatLockdown() then Print("can't change pets in combat - try again after.") return end
    if not AtStable() then Print("open the stable (talk to a Stable Master) first.") return end
    if slot == SecondSlot() then Print((name or "that pet") .. " already is your second pet.") return end
    local ok, err = pcall(C_StableInfo.SetPetSlot, slot, SecondSlot())
    if ok then
        Print(("%s is now your second pet (Animal Companion)."):format(name or ("the pet in slot " .. slot)))
        TW.Log("PET", "second pet set: %s (from slot %d)", tostring(name), slot)
    else
        Print("the game refused: " .. tostring(err))
        TW.Log("PET", "SetPetSlot(%d, %d) failed: %s", slot, SecondSlot(), tostring(err))
    end
end

local function WhereText(p)
    if p.where == "second" then return "|cff33ff33your second pet|r" end
    if p.where == "call" then return ("Call Pet %d"):format(p.slot) end
    return ("stable slot %d"):format(p.slot)
end

-- The preview pane: the selected pet's model (drag to turn, wheel to zoom) and details.
local function ShowPreview()
    local p = selected
    preview:SetShown(p ~= nil)
    if not p then return end
    local m = preview.model
    m:ClearModel()
    if p.displayID and p.displayID > 0 then m:SetDisplayInfo(p.displayID)
    elseif p.creatureID and p.creatureID > 0 then m:SetCreature(p.creatureID) end
    m.facing = m.facing or 0.6
    m:SetFacing(m.facing)
    preview.name:SetText(p.name)
    preview.info:SetText(("%s%s%s\n%s"):format(p.family, p.spec and (" - " .. p.spec) or "",
        p.exotic and " |cffff8000(exotic)|r" or "", WhereText(p)))
    preview.set:SetEnabled(p.where ~= "second")
end

local function Refresh()
    if not win or not win:IsShown() then return end
    Collect()
    win.current:SetText("Second pet now: " .. (current and ("|cff33ff33" .. current.name .. "|r") or "|cff888888none|r"))
    local text = filterBox:GetText():lower()
    local fam = sdb.family
    local shown = {}
    for _, p in ipairs(pets) do
        local hay = (p.name .. " " .. p.family .. " " .. (p.spec or "")):lower()
        if (not fam or p.family == fam) and (text == "" or hay:find(text, 1, true)) then shown[#shown + 1] = p end
    end
    table.sort(shown, function(a, b)
        if sdb.group and a.family ~= b.family then return a.family < b.family end
        if (a.where == "stable") ~= (b.where == "stable") then return a.where ~= "stable" end
        return a.name < b.name
    end)
    -- With grouping, a header line starts each family.
    local entries = {}
    for _, p in ipairs(shown) do
        if sdb.group and (#entries == 0 or entries[#entries].family ~= p.family) then
            local n = 0
            for _, q in ipairs(shown) do if q.family == p.family then n = n + 1 end end
            entries[#entries + 1] = { header = true, family = p.family, n = n }
        end
        entries[#entries + 1] = p
    end
    familyBtn:SetText("Family: " .. (fam or "all"))
    FauxScrollFrame_Update(scroll, #entries, ROWS, ROW_H)
    local off = FauxScrollFrame_GetOffset(scroll)
    for i = 1, ROWS do
        local r, e = rows[i], entries[off + i]
        r.pet = e and not e.header and e or nil
        if not e then
            r:Hide()
        elseif e.header then
            r.icon:Hide()
            r.name:SetText(("|cffffd100%s|r |cff888888(%d)|r"):format(e.family, e.n))
            r.info:SetText("")
            r:UnlockHighlight()
            r:Show()
        else
            r.icon:Show()
            r.icon:SetTexture(e.icon or 132161)
            local tag = e.where == "second" and " |cff33ff33(second)|r" or e.where == "call" and (" |cff888888(Call %d)|r"):format(e.slot) or ""
            r.name:SetText(e.name .. tag)
            r.info:SetText(sdb.group and (e.spec or "") or e.family)
            if selected and selected.slot == e.slot then r:LockHighlight() else r:UnlockHighlight() end
            r:Show()
        end
    end
    win.empty:SetShown(#entries == 0)
    -- Keep the preview on the same pet (by slot) after a stable update.
    if selected then
        local again
        for _, p in ipairs(pets) do if p.slot == selected.slot then again = p end end
        selected = again
    end
    ShowPreview()
end

local function FamilyMenu(owner)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
    local list, count = Families()
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateButton(("All families (%d)"):format(#pets), function() sdb.family = nil; Refresh() end)
        root:CreateDivider()
        for _, f in ipairs(list) do
            root:CreateButton(("%s (%d)"):format(f, count[f]), function() sdb.family = f; Refresh() end)
        end
    end)
end

local function CreatePreview()
    preview = CreateFrame("Frame", nil, win)
    preview:SetPoint("TOPLEFT", LIST_W + 4, win.top - 34)
    preview:SetSize(PREVIEW_W - 12, 330)
    local bg = preview:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, 0.04)
    local m = CreateFrame("PlayerModel", nil, preview)
    m:SetPoint("TOPLEFT", 4, -4)
    m:SetSize(PREVIEW_W - 20, 230)
    m:EnableMouse(true)
    m:EnableMouseWheel(true)
    m:SetScript("OnMouseDown", function(self) self.dragX = GetCursorPosition() end)
    m:SetScript("OnMouseUp", function(self) self.dragX = nil end)
    m:SetScript("OnUpdate", function(self)
        if not self.dragX then return end
        local x = GetCursorPosition()
        self.facing = (self.facing or 0) + (x - self.dragX) / 80
        self.dragX = x
        self:SetFacing(self.facing)
    end)
    m:SetScript("OnMouseWheel", function(self, delta)
        self.zoom = math.max(0.5, math.min(2.5, (self.zoom or 1) - delta * 0.15))
        self:SetCamDistanceScale(self.zoom)
    end)
    preview.model = m
    preview.name = preview:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    preview.name:SetPoint("TOP", m, "BOTTOM", 0, -6)
    preview.name:SetWidth(PREVIEW_W - 20)
    preview.info = preview:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    preview.info:SetPoint("TOP", preview.name, "BOTTOM", 0, -4)
    preview.info:SetWidth(PREVIEW_W - 20)
    preview.set = CreateFrame("Button", nil, preview, "UIPanelButtonTemplate")
    preview.set:SetSize(150, 24)
    preview.set:SetPoint("BOTTOM", 0, 8)
    preview.set:SetText("Make second pet")
    preview.set:SetScript("OnClick", function() if selected then SetSecond(selected.slot, selected.name) end end)
    preview:Hide()
end

local function CreatePanel()
    TW.db.stable = TW.db.stable or {}
    sdb = TW.db.stable
    win = TW.CreateWindow({ name = "TippWorksStableFrame", title = "Second Pet", version = TW.VERSION,
        width = LIST_W + PREVIEW_W, db = sdb })
    local top = win.top - 64
    win:SetHeight(-top + ROWS * ROW_H + 34)
    if not sdb.pos and StableFrame then
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", StableFrame, "TOPRIGHT", 8, 0)
    end
    win.current = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    win.current:SetPoint("TOPLEFT", 12, win.top)
    local hint = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 12, win.top - 18)
    hint:SetText("Click a pet to see it (drag the model to turn it, scroll to zoom).")

    filterBox = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    filterBox:SetSize(130, 20)
    filterBox:SetPoint("TOPLEFT", 18, win.top - 36)
    filterBox:SetAutoFocus(false)
    filterBox:SetScript("OnEscapePressed", filterBox.ClearFocus)
    local ph = filterBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 2, 0)
    ph:SetText("search")
    filterBox:SetScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == ""); Refresh() end)

    familyBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    familyBtn:SetSize(130, 22)
    familyBtn:SetPoint("LEFT", filterBox, "RIGHT", 8, 0)
    familyBtn:SetScript("OnClick", FamilyMenu)

    groupBox = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    groupBox:SetSize(24, 24)
    groupBox:SetPoint("TOPLEFT", LIST_W + 4, win.top - 34)
    groupBox:SetChecked(sdb.group and true or false)
    groupBox:SetScript("OnClick", function(self) sdb.group = self:GetChecked() and true or nil; Refresh() end)
    local gl = win:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    gl:SetPoint("LEFT", groupBox, "RIGHT", 2, 0)
    gl:SetText("Group by family")

    scroll = CreateFrame("ScrollFrame", "TippWorksStableScroll", win, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, top)
    scroll:SetSize(LIST_W - 36, ROWS * ROW_H)
    scroll:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, Refresh) end)
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, win)
        r:SetSize(LIST_W - 36, ROW_H)
        r:SetPoint("TOPLEFT", 8, top - (i - 1) * ROW_H)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(ROW_H - 4, ROW_H - 4)
        r.icon:SetPoint("LEFT", 2, 0)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        r.name:SetPoint("LEFT", 24, 0)
        r.info = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.info:SetPoint("RIGHT", -4, 0)
        r:SetScript("OnClick", function(self)
            if not self.pet then return end
            selected = self.pet
            Refresh()
        end)
        r:SetScript("OnDoubleClick", function(self) if self.pet then SetSecond(self.pet.slot, self.pet.name) end end)
        rows[i] = r
    end
    win.empty = win:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    win.empty:SetPoint("TOPLEFT", 20, top - 20)
    win.empty:SetText("No pets found.")
    local foot = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", 12, 12)
    foot:SetText("Needs Beast Mastery with Animal Companion.  Double-click a pet to set it.  /tw pet help")
    CreatePreview()
    preview:ClearAllPoints()
    preview:SetPoint("TOPLEFT", LIST_W + 4, top)
    preview:SetSize(PREVIEW_W - 12, ROWS * ROW_H)
    win:SetScript("OnShow", Refresh)
end

local function Show(show)
    if not win then CreatePanel() end
    win:Toggle(show)
end

local function Command(rest)
    local sub, arg = (rest or ""):match("^(%S*)%s*(.-)$")
    sub = (sub or ""):lower()
    if sub == "" or sub == "show" then
        if not AtStable() then Print("open the stable (talk to a Stable Master) first - this panel opens with it.") return end
        Show(true)
    elseif sub == "list" then
        Collect()
        Print("second pet now: " .. (current and current.name or "none"))
        for _, p in ipairs(pets) do
            if p.where ~= "second" then Print(("  %d  %s (%s)"):format(p.slot, p.name, p.family)) end
        end
        if #pets == 0 then Print("no pets listed - open the stable first.") end
    elseif sub == "second" and tonumber(arg) then
        Collect()
        local slot, name = tonumber(arg), nil
        for _, p in ipairs(pets) do if p.slot == slot then name = p.name end end
        SetSecond(slot, name)
    else
        TW.ModuleHelp(TW.modules.pet)
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        local _, class = UnitClass("player")
        if class ~= "HUNTER" or not C_StableInfo then return end
        TW.Register({
            key = "pet", aliases = { "stable", "pets" }, name = "Second Pet (Beast Mastery)", version = TW.VERSION,
            command = Command, toggle = function() Show() end,
            help = {
                { "", "show the panel (with the stable open; it also opens by itself)" },
                { "list", "print your pets with their slot numbers" },
                { "second <slot>", "make the pet in that slot your second pet" },
            },
        })
        self:RegisterEvent("PET_STABLE_SHOW")
        self:RegisterEvent("PET_STABLE_CLOSED")
        self:RegisterEvent("PET_STABLE_UPDATE")
    elseif event == "PET_STABLE_SHOW" then
        -- Only for Beast Mastery (spec 1): the others have no second pet.
        if GetSpecialization and GetSpecialization() ~= 1 then return end
        TW.Guard("pet panel", Show, true)
    elseif event == "PET_STABLE_CLOSED" then
        if win then win:Hide() end
    else
        TW.Guard("pet panel", Refresh)
    end
end)
