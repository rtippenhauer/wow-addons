local _, ns = ...
local TW = ns.TW

-- Beast Mastery second pet. Midnight's stable window lost the Animal Companion
-- slot (Dec 2026, Blizzard bug), so the second pet can't be set there. This
-- panel opens beside the stable for hunters, lists your pets, and puts the one
-- you click in that slot - the same C_StableInfo.SetPetSlot(pet, 6) the
-- community /run workaround uses.
local Print = TW.Printer("Pet")
local ROW_H, WIDTH, ROWS = 22, 300, 12
local win, rows, filterBox, current, scroll = nil, {}, nil, nil, nil
local pets = {}

local function SecondSlot()
    local c = Constants and Constants.PetConsts_PostCata
    return type(c) == "table" and tonumber(c.EXTRA_PET_STABLE_SLOT_LUA_INDEX) or 6
end

local function AtStable()
    return C_StableInfo and C_StableInfo.IsAtStableMaster and TW.Safe(C_StableInfo.IsAtStableMaster) or (StableFrame and StableFrame:IsShown()) or false
end

-- Every pet you could make the second one: the five Call Pet slots, then the stable.
local function Collect()
    wipe(pets)
    local second = SecondSlot()
    local function add(list, where)
        for _, p in ipairs(list or {}) do
            if type(p) == "table" and p.slotID and p.slotID ~= second and p.name then
                pets[#pets + 1] = { slot = p.slotID, name = p.name, icon = p.icon, family = p.familyName,
                    spec = p.specialization, where = where }
            end
        end
    end
    add(TW.Safe(C_StableInfo.GetActivePetList), "call")
    local stabled = TW.Safe(C_StableInfo.GetStabledPetList) or {}
    table.sort(stabled, function(a, b) return tostring(a.name) < tostring(b.name) end)
    add(stabled, "stable")
    local cur = C_StableInfo.GetStablePetInfo and TW.Safe(C_StableInfo.GetStablePetInfo, second)
    current = type(cur) == "table" and cur.name or nil
end

local function SetSecond(slot, name)
    if InCombatLockdown() then Print("can't change pets in combat - try again after.") return end
    if not AtStable() then Print("open the stable (talk to a Stable Master) first.") return end
    local ok, err = pcall(C_StableInfo.SetPetSlot, slot, SecondSlot())
    if ok then
        Print(("%s is now your second pet (Animal Companion)."):format(name or ("the pet in slot " .. slot)))
        TW.Log("PET", "second pet set: %s (from slot %d)", tostring(name), slot)
    else
        Print("the game refused: " .. tostring(err))
        TW.Log("PET", "SetPetSlot(%d, %d) failed: %s", slot, SecondSlot(), tostring(err))
    end
end

local function Refresh()
    if not win or not win:IsShown() then return end
    Collect()
    win.current:SetText("Second pet now: " .. (current and ("|cff33ff33" .. current .. "|r") or "|cff888888none|r"))
    local f = filterBox and filterBox:GetText():lower() or ""
    local shown = {}
    for _, p in ipairs(pets) do
        local text = (p.name .. " " .. (p.family or "")):lower()
        if f == "" or text:find(f, 1, true) then shown[#shown + 1] = p end
    end
    FauxScrollFrame_Update(scroll, #shown, ROWS, ROW_H)
    local off = FauxScrollFrame_GetOffset(scroll)
    for i = 1, ROWS do
        local r, p = rows[i], shown[off + i]
        r.pet = p
        if p then
            r.icon:SetTexture(p.icon or 132161)
            r.name:SetText(p.name .. (p.where == "call" and (" |cff888888(Call Pet %d)|r"):format(p.slot) or ""))
            r.info:SetText(table.concat({ p.family or "", p.spec or "" }, p.family and p.spec and " - " or ""))
            r:Show()
        else
            r:Hide()
        end
    end
    win.empty:SetShown(#shown == 0)
end

local function CreatePanel()
    TW.db.stable = TW.db.stable or {}
    win = TW.CreateWindow({ name = "TippWorksStableFrame", title = "Second Pet", version = TW.VERSION,
        width = WIDTH, db = TW.db.stable })
    win:SetHeight(-win.top + 60 + ROWS * ROW_H + 30)
    if not TW.db.stable.pos and StableFrame then
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", StableFrame, "TOPRIGHT", 8, 0)
    end
    win.current = win:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    win.current:SetPoint("TOPLEFT", 12, win.top)
    local hint = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("TOPLEFT", 12, win.top - 18)
    hint:SetText("Click a pet to make it your second pet (Animal Companion).")

    filterBox = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    filterBox:SetSize(WIDTH - 40, 20)
    filterBox:SetPoint("TOPLEFT", 18, win.top - 34)
    filterBox:SetAutoFocus(false)
    filterBox:SetScript("OnTextChanged", Refresh)
    filterBox:SetScript("OnEscapePressed", filterBox.ClearFocus)
    local ph = filterBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    ph:SetPoint("LEFT", 2, 0)
    ph:SetText("search name or family")
    filterBox:HookScript("OnTextChanged", function(self) ph:SetShown(self:GetText() == "") end)

    local top = win.top - 60
    scroll = CreateFrame("ScrollFrame", "TippWorksStableScroll", win, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, top)
    scroll:SetSize(WIDTH - 36, ROWS * ROW_H)
    scroll:SetScript("OnVerticalScroll", function(self, offset) FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, Refresh) end)
    for i = 1, ROWS do
        local r = CreateFrame("Button", nil, win)
        r:SetSize(WIDTH - 36, ROW_H)
        r:SetPoint("TOPLEFT", 8, top - (i - 1) * ROW_H)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(ROW_H - 4, ROW_H - 4)
        r.icon:SetPoint("LEFT", 2, 0)
        r.name = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.info = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        r.info:SetPoint("RIGHT", -4, 0)
        r:SetScript("OnClick", function(self) if self.pet then SetSecond(self.pet.slot, self.pet.name) end end)
        rows[i] = r
    end
    win.empty = win:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    win.empty:SetPoint("TOP", 0, top - 20)
    win.empty:SetText("No pets found.")
    local foot = win:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    foot:SetPoint("BOTTOMLEFT", 12, 12)
    foot:SetText("Needs Beast Mastery with Animal Companion.  /tw pet help")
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
        Print("second pet now: " .. (current or "none"))
        for _, p in ipairs(pets) do Print(("  %d  %s%s"):format(p.slot, p.name, p.family and (" (" .. p.family .. ")") or "")) end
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
