local NORMAL = NORMAL_FONT_COLOR_CODE
local WHITE = HIGHLIGHT_FONT_COLOR_CODE
local GREY = GRAY_FONT_COLOR_CODE
local YELLOW = "|cffFFFF00"
local GREEN = "|cff00A000"
local BLUE = "|cff0070de"
local L = Tmog.L

if not UIDropDownMenu_CreateInfo then
	local info = {}
	UIDropDownMenu_CreateInfo = function()
		for k in pairs(info) do info[k] = nil end
		return info
	end
end

do
    local mem = {}
    function Tmog.GetItemSource(itemID)
        itemID = tonumber(nil or itemID)
        if not itemID then return 0 end
        if mem[itemID] then return mem[itemID] end
        local source = 0
        local slot = Tmog.InventorySlotFromItemID(itemID)
        if slot then
            local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(itemID)
            local data = Tmog.ItemDB[slot][itemSubType or ""]
            if data then source = data[itemID] or 0 end
        end
        mem[itemID] = source
        return source
    end
end

do
    local mem = {}
    function Tmog.GetItemSourceString(itemID)
        itemID = tonumber(nil or itemID)
        if not itemID then return "" end
        if mem[itemID] then return mem[itemID] end
        local source = Tmog.GetItemSource(itemID)
        local str = ""
        for _, value in ipairs(Tmog.ItemSourceInfo) do
            if bit.band(source, value[1]) ~= 0 then str = str..value[2]..", " end
        end
        str = string.gsub(str, ", $", "", 1)
        mem[itemID] = str
        return str
    end
end

function Tmog.CacheItem(linkOrID)
	if not linkOrID then return nil end
	local id = tonumber(linkOrID)
	if id then
		if id > 0 then
			local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(id)
			if itemName then return itemName, itemQuality, itemTexture, itemEquipLoc end
			TmogScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
			TmogScanTooltip:SetHyperlink("item:"..id)
		end
	elseif type(linkOrID) == "string" then
		local _, _, itemString = string.find(linkOrID, "(item:%d+)")
		if itemString then
			local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(itemString)
			if itemName then return itemName, itemQuality, itemTexture, itemEquipLoc end
			TmogScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
			TmogScanTooltip:SetHyperlink(itemString)
		end
	end
	return nil
end

function Tmog.IsRed(r, g, b)
	if not r then return false end
	return r > 0.9 and g < 0.2 and b < 0.2
end

function Tmog.InventorySlotFromItemID(itemID)
	if not itemID then return nil end
	local _, _, _, _, _, _, _, invType = GetItemInfo(itemID)
	return Tmog.InventoryTypeToSlot[invType or ""]
end

function Tmog.IDFromLink(link)
	if not (link and type(link) == "string") then return nil end
	local _, _, id = string.find(link, "item:(%d+)")
	return tonumber(id)
end

local IDcache = {}
function Tmog.GetItemIDByName(name)
	if not name then return nil end
	if IDcache[name] then
		if IDcache[name] ~= 0 then return IDcache[name]
		else return nil end
	end
	for itemID = 1, 99999 do
		local itemName = GetItemInfo(itemID)
		if itemName and itemName == name then
			IDcache[name] = itemID
			return itemID
		end
	end
	IDcache[name] = 0
	return nil
end

local allowedClassesPattern = string.gsub(ITEM_CLASSES_ALLOWED, "%%s", "(.*)")
-- return slot if this is gear and unit can equip it
function Tmog.GetTransmogSlot(itemID, unit)
	itemID = tonumber(itemID)
	if not itemID then return nil end
	unit = unit or "player"
	local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(itemID)
	if itemEquipLoc and itemEquipLoc ~= "" then
		local class, classEn = UnitClass(unit)
		Tmog.debugprint(itemID, itemName, itemType, itemSubType, itemEquipLoc)
		local invSlot = Tmog.InventoryTypeToSlot[itemEquipLoc]
		if itemEquipLoc == "INVTYPE_HOLDABLE" then
			return invSlot
		end
		if Tmog.ClassItemTypes[classEn][itemSubType] and invSlot then
			if not (classEn == "WARRIOR" or classEn == "HUNTER" or classEn == "ROGUE") and itemEquipLoc == "INVTYPE_WEAPONOFFHAND" then
				return nil
			end
			if itemType == L["Weapon"] and itemSubType == L["Miscellaneous"] then
				return nil
			end
			-- check if its class restricted item
            TmogScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")
            TmogScanTooltip:SetHyperlink("item:"..itemID)
			for row = 2, 15 do
				local tooltipRowLeft = _G["TmogScanTooltipTextLeft"..row]
				if tooltipRowLeft then
					local rowtext = tooltipRowLeft:GetText()
					if rowtext then
						local _, _, classes = string.find(rowtext, allowedClassesPattern)
						if classes then
							if not string.find(classes, class, 1, true) then return nil end
                            break
						end
					end
				end
			end
			return invSlot
		end
	end
    return nil
end

do
	local cache = {}
	-- Returns `true` if item can be transmogged in general.
	function Tmog.Transmogable(itemID)
		itemID = tonumber(itemID)
		if not itemID then return nil end
		if cache[itemID] then return cache[itemID] == 1 end
		local itemName, itemLink, itemQuality, itemLevel, itemType, itemSubType, itemCount, itemEquipLoc, itemTexture = GetItemInfo(itemID)
		if not itemName then return nil end
		if itemEquipLoc ~= "" and Tmog.InventoryTypeToSlot[itemEquipLoc] then
			if (itemType == L["Weapon"] and itemSubType == L["Miscellaneous"]) or (itemSubType == L["Fishing Pole"]) then
				cache[itemID] = 0
				return false
			else
				cache[itemID] = 1
				return true
			end
		end
		return false
	end
end

do
	local cache = {}
	function Tmog.IsKnownAppearance(itemID)
		itemID = tonumber(itemID)
		if not itemID then return nil end
		if cache[itemID] then return cache[itemID] == 1 end
		for k, v in pairs(Tmog.ItemDB) do
			for k2, v2 in pairs(v) do
				if v2[itemID] then
					cache[itemID] = 1
					return true
				end
			end
		end
		cache[itemID] = 0
		return false
	end
end

do
	local result = {}
	function Tmog.GetOutfitsWithItem(itemID)
		Tmog.wipe(result)
		itemID = tonumber(itemID)
		if not itemID then return result end
		for index, outfitData in pairs(TMOG_PLAYER_OUTFITS) do
			for _, outfitItemID in pairs(outfitData) do
				if type(outfitItemID) == "number" then
					local g1 = Tmog.ItemDisplayGroup[outfitItemID]
					local g2 = Tmog.ItemDisplayGroup[itemID]
					if itemID == outfitItemID or (g1 and g2 and g1 == g2) then
						table.insert(result, outfitData.name)
						break
					end
				end
			end
		end
		return result
	end
end

do
	local items = {}
	function Tmog.GetSameAppearanceItems(itemID, t)
		if not Tmog.IsKnownAppearance(itemID) then return nil end
		local displayGroup = Tmog.ItemDisplayGroup[itemID]
		if not displayGroup then return nil end
		if not Tmog.DisplayGroups[displayGroup] then return nil end
		local ret = type(t) == "table" and t or items
		Tmog.wipe(ret)
		for _, id in pairs(Tmog.DisplayGroups[displayGroup]) do
			if id ~= itemID and Tmog.CacheItem(id) then table.insert(ret, id) end
		end
		return ret
	end
end

function Tmog.print(msg)
	DEFAULT_CHAT_FRAME:AddMessage("["..BLUE.."Tmog|r] "..tostring(msg))
end

function Tmog.debugprint(...)
	if not (TmogConfig and TmogConfig.debug) then return end
	for i = 1, table.getn(arg) do arg[i] = tostring(arg[i]) end
	local msg = table.concat(arg, " ")
	local time = GetTime()
	DEFAULT_CHAT_FRAME:AddMessage("["..BLUE.."Tmog|r]["..GREY..string.format("%.3f", time).."|r] "..msg)
	return msg, time
end

function Tmog.debugprintf(f, ...)
	if not (TmogConfig and TmogConfig.debug) then return end
	local msg = string.format(f, unpack(arg))
	return Tmog.debugprint(msg)
end

function Tmog.strtrim(s)
	return (string.gsub(s or "", "^%s*(.-)%s*$", "%1"))
end

function Tmog.contains(t, value)
	if type(t) ~= "table" then return nil end
	for k, v in pairs(t) do
		if v == value then return k end
	end
	return nil
end

function Tmog.tsize(t)
	if type(t) ~= "table" then return 0 end
	local size = 0
	for _ in pairs(t) do size = size + 1 end
	return size
end

function Tmog.wipe(t)
	if not (t and type(t) == "table") then return end
	for k in pairs(t) do t[k] = nil end
	table.setn(t, 0)
	return t
end

local availableTypes = {}
function Tmog.GetTypesForSlot(slot)
    Tmog.wipe(availableTypes)
    local info = Tmog.InventorySlotItemTypes[slot]
    if info then
        for i = 1, table.getn(info) do
            local type = info[i]
            if not TmogConfig.onlyUsable or (Tmog.ClassItemTypes[Tmog.playerClass][type] and not (not Tmog.canDualWeild and slot == 17 and type ~= L["Shields"] and type ~= L["Miscellaneous"])) then
                table.insert(availableTypes, type)
            end
        end
    end
    return availableTypes
end

function Tmog.CollectAppearance(linkOrID, slot)
	local itemID = tonumber(linkOrID or nil) or Tmog.IDFromLink(linkOrID)
	if not (itemID and itemID > 0) then return end
	slot = tonumber(slot or nil) or Tmog.InventorySlotFromItemID(itemID)
	if not (slot and TMOG_CACHE[slot]) then return end
	TMOG_CACHE[slot][itemID] = 1
	local displayGroup = Tmog.ItemDisplayGroup[itemID]
	if displayGroup then
		local items = Tmog.DisplayGroups[displayGroup]
		if not items then
			Tmog.debugprintf("item %d has unknown display group %d", itemID, displayGroup)
		end
		for _, id in pairs(items) do
			TMOG_CACHE[slot][id] = 1
		end
	end
end
