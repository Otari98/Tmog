local L = Tmog.L

local function IsHostile(entry1, entry2)
    for i = 7, 10 do -- check enemies
        if entry1[i] == entry2[1] then return true end
    end
    for i = 11, 14 do -- check friends
        if entry1[i] == entry2[1] then return false end
    end
    -- check hostileMask
    return bit.band(entry1[5], entry2[3]) ~= 0
end

local function PlayerMeetsQuestRequirements(questID)
    local quest = Tmog.Quests[questID]
    if not quest then return true end
    local classMask = quest[1]
    if classMask > 0 then
        if bit.band(classMask, Tmog.playerClassBit) == 0 then return false, "class" end
    end
    local raceMask = quest[2]
    if raceMask > 0 then
        if bit.band(raceMask, Tmog.playerRaceBit) == 0 then return false, "race" end
    end
    local minLevel = quest[3]
    if minLevel > 1 and not TmogConfig.ignoreLevel then
        if minLevel > UnitLevel("player") then return false, "level" end
    end
    local factionID = quest[4]
    local factionName = factionID > 0 and Tmog.Factions[factionID]
    if factionName then
        local requiredValue = quest[5]
        for i = 1, GetNumFactions() do
            local name, description, standingID, barMin, barMax, barValue, atWarWith, canToggleAtWar, isHeader, isCollapsed, isWatched = GetFactionInfo(i)
            if not isHeader and name == factionName then
                if barValue < requiredValue then return false, "faction" else return true end
            end
        end
        -- didnt find this faction in player factions list
        return false, "faction"
    end
    return true
end

local function PlayerMeetsVendorRequirements(creatureID)
    local templateID = Tmog.Vendors[creatureID]
    if not templateID then return true end
    local vendorEntry = Tmog.FactionTemplate[templateID]
    local factionID = vendorEntry and vendorEntry[1] or nil
    if not factionID then return true end
    local factionName = Tmog.Factions[factionID]
    if factionName then -- faction with reputation
        local requiredValue = 0 -- cant interact with vendors if your rep is below 0
        for i = 1, GetNumFactions() do
            local name, description, standingID, barMin, barMax, barValue, atWarWith, canToggleAtWar, isHeader, isCollapsed, isWatched = GetFactionInfo(i)
            if not isHeader and name == factionName then
                if barValue < requiredValue then return false else return true end
            end
        end
    end
    -- faction without reputation or didnt find it in our reputations
    if IsHostile(Tmog.playerFactionTemplate, vendorEntry) then return false end
    return true
end

local itemMinLevelPattern = "^"..(string.gsub(ITEM_MIN_LEVEL, "%%d", ""))
local UsableCache = {}
function Tmog.IsUsableItem(itemID)
	if UsableCache[itemID] then return UsableCache[itemID] == 1 end
	local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(itemID)
	if not itemName then return false end
	if not TmogConfig.ignoreLevel and itemLevel > UnitLevel("player") then return false end -- dont cache this result (player level may change between calls)
	if not Tmog.ClassItemTypes[Tmog.playerClass][itemSubType] or (not Tmog.canDualWeild and (itemEquipLoc == "INVTYPE_WEAPONOFFHAND" or (itemEquipLoc == "INVTYPE_WEAPON" and Tmog.currentSlot == 17))) then
		UsableCache[itemID] = 0
		return false
	end
	for i = 2, 15 do
		_G["TmogScanTooltipTextLeft"..i]:SetTextColor(0, 0, 0)
		_G["TmogScanTooltipTextRight"..i]:SetTextColor(0, 0, 0)
	end
	TmogScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
	TmogScanTooltip:SetHyperlink("item:"..itemID)
	for i = 2, 15 do
		local text = _G["TmogScanTooltipTextLeft"..i]:GetText() or ""
		local leftR, leftG, leftB = _G["TmogScanTooltipTextLeft"..i]:GetTextColor()
		local rightR, rightG, rightB = _G["TmogScanTooltipTextRight"..i]:GetTextColor()
		if Tmog.IsRed(rightR, rightG, rightB) then
			UsableCache[itemID] = 0
			return false
		end
		if Tmog.IsRed(leftR, leftG, leftB) and not string.find(text, itemMinLevelPattern) then
			UsableCache[itemID] = 0
			return false
		end
	end
    local quests = Tmog.QuestRewards[itemID]
    local vendors = Tmog.VendorItems[itemID]
    if quests then
        local ok, reason
        for _, questID in ipairs(quests) do
            ok, reason = PlayerMeetsQuestRequirements(questID)
            if ok then UsableCache[itemID] = 1; return true end
        end
        if reason == "class" or reason == "race" then UsableCache[itemID] = 0 end
        return false
    elseif vendors then
        for _, vendor in ipairs(vendors) do
            if PlayerMeetsVendorRequirements(vendor) then UsableCache[itemID] = 1; return true end
        end
        -- UsableCache[itemID] = 0
        return false
    end
	UsableCache[itemID] = 1
	return true
end

local function DisableButtons()
    if TmogConfig.collected == false then
        DropDownList1Button1:Enable()
        DropDownList1Button2:Disable()
        DropDownList1Button1InvisibleButton:Hide()
        DropDownList1Button2InvisibleButton:Show()
    elseif TmogConfig.notCollected == false then
        DropDownList1Button1:Disable()
        DropDownList1Button2:Enable()
        DropDownList1Button1InvisibleButton:Show()
        DropDownList1Button2InvisibleButton:Hide()
    else
        DropDownList1Button1:Enable()
        DropDownList1Button2:Enable()
        DropDownList1Button1InvisibleButton:Hide()
        DropDownList1Button2InvisibleButton:Hide()
    end
    if TmogConfig.onlyUsable == false then
        DropDownList1Button4:Disable()
        DropDownList1Button4InvisibleButton:Show()
    else
        DropDownList1Button4:Enable()
        DropDownList1Button4InvisibleButton:Hide()
    end
    for i = 5, 9 do
        local button = _G["DropDownList1Button"..i]
        local buttonInvis = _G["DropDownList1Button"..i.."InvisibleButton"]
        if TmogConfig.source == button.arg1 then
            button:Disable()
            buttonInvis:Show()
        else
            button:Enable()
            buttonInvis:Hide()
        end
    end
end

function Tmog.FiltersDropDown_Initialize()
    if not TmogConfig.source then return end

    local info = UIDropDownMenu_CreateInfo()
    info.keepShownOnClick = true

    info.text = L["Collected"]
    info.checked = TmogConfig.collected
    info.func = function()
        Tmog.CollectedToggle()
        if TmogConfig.notCollected == false then this.checked = nil end
        DisableButtons()
    end
    info.disabled = TmogConfig.notCollected == false
    info.tooltipTitle = info.text
    info.tooltipText = nil
    UIDropDownMenu_AddButton(info)

    info.text = L["Not collected"]
    info.checked = TmogConfig.notCollected
    info.func = function()
        Tmog.NotCollectedToggle()
        if not TmogConfig.collected then this.checked = nil end
        DisableButtons()
    end
    info.disabled = TmogConfig.collected == false
    info.tooltipTitle = info.text
    info.tooltipText = nil
    UIDropDownMenu_AddButton(info)

    if Tmog.currentTab == "OUTFITS" then return end

    info.text = L["Only usable"]
    info.checked = TmogConfig.onlyUsable
    info.func = function()
        Tmog.UsableToggle()
        DisableButtons()
    end
    info.disabled = nil
    info.tooltipTitle = info.text
    info.tooltipText = L["Check this to only show items that you can equip. Can be inaccurate for quest rewards."]
    UIDropDownMenu_AddButton(info)

    info.text = L["Ignore level"]
    info.checked = TmogConfig.ignoreLevel
    info.func = Tmog.IgnoreLevelToggle
    info.disabled = TmogConfig.onlyUsable == false
    info.tooltipTitle = info.text
    info.tooltipText = L["Check this to ignore level requirements while \"Only usable\" filter is active. Can be inaccurate for quest rewards."]
    UIDropDownMenu_AddButton(info)

    for i = 1, table.getn(Tmog.ItemSourceInfo) do
        info.arg1 = Tmog.ItemSourceInfo[i][1]
        info.text = Tmog.ItemSourceInfo[i][2]
        info.checked = bit.band(TmogConfig.source, info.arg1) ~= 0
        info.disabled = TmogConfig.source == info.arg1
        info.func = function(value)
            local oldValue = TmogConfig.source
            Tmog.SourceToggle(value)
            if TmogConfig.source == oldValue then this.checked = nil end
            DisableButtons()
        end
        info.tooltipTitle = info.text
        info.tooltipText = nil
        UIDropDownMenu_AddButton(info)
    end
end

function Tmog.FiltersButton_OnClick(self, button)
	ToggleDropDownMenu(1, nil, TmogFrameFiltersDropDown, self:GetName(), 0, 0)
	PlaySound("igMainMenuOptionCheckBoxOn")
end

function Tmog.ResetPages()
	Tmog.currentPage = 1
	for slot in pairs(Tmog.PagesMemory) do
		for type in pairs(Tmog.PagesMemory[slot]) do Tmog.PagesMemory[slot][type] = 1 end
	end
end

function Tmog.CollectedToggle()
	TmogConfig.collected = not TmogConfig.collected
	if TmogConfig.collected == false and TmogConfig.notCollected == false then
		TmogConfig.collected = true
		return
	end
	-- if Tmog.currentSlot then
		Tmog.ResetPages()
        Tmog.UpdatePreviewsData()
		Tmog.UpdatePreviews()
        if TmogFrameSharedItems:IsShown() then
            TmogFrameSharedItems:Hide()
        end
	-- end
end

function Tmog.NotCollectedToggle()
	TmogConfig.notCollected = not TmogConfig.notCollected
	if TmogConfig.notCollected == false and TmogConfig.collected == false then
		TmogConfig.notCollected = true
		return
	end
	-- if Tmog.currentSlot then
		Tmog.ResetPages()
		Tmog.UpdatePreviewsData()
		Tmog.UpdatePreviews()
        if TmogFrameSharedItems:IsShown() then
            TmogFrameSharedItems:Hide()
        end
	-- end
end

function Tmog.UsableToggle()
	TmogConfig.onlyUsable = not TmogConfig.onlyUsable
	if Tmog.currentSlot then
		Tmog.wipe(UsableCache)
		Tmog.ResetPages()
        local types = Tmog.GetTypesForSlot(Tmog.currentSlot)
		if table.getn(types) > 1 then
			TmogFrameTypeDropDown:Show()
		else
			TmogFrameTypeDropDown:Hide()
		end
        if Tmog.contains(types, Tmog.currentType) then
            Tmog.SelectType(Tmog.currentType)
        else
            Tmog.SelectType(types[1])
        end
        if TmogFrameSharedItems:IsShown() then
            TmogFrameSharedItems:Hide()
        end
	end
end

function Tmog.IgnoreLevelToggle()
	TmogConfig.ignoreLevel = not TmogConfig.ignoreLevel
	if Tmog.currentSlot then
		Tmog.wipe(UsableCache)
		Tmog.ResetPages()
        Tmog.UpdatePreviewsData()
		Tmog.UpdatePreviews()
        if TmogFrameSharedItems:IsShown() then
            TmogFrameSharedItems:Hide()
        end
	end
end

function Tmog.SourceToggle(source)
	TmogConfig.source = bit.bxor(TmogConfig.source, source)
    if TmogConfig.source == 0 then
        TmogConfig.source = bit.bxor(TmogConfig.source, source)
    elseif Tmog.currentSlot then
		Tmog.ResetPages()
		Tmog.UpdatePreviewsData()
		Tmog.UpdatePreviews()
        if TmogFrameSharedItems:IsShown() then
            TmogFrameSharedItems:Hide()
        end
	end
end
