local NORMAL = NORMAL_FONT_COLOR_CODE
local WHITE = HIGHLIGHT_FONT_COLOR_CODE
local GREY = GRAY_FONT_COLOR_CODE
local YELLOW = "|cffFFFF00"
local GREEN = "|cff00A000"
local BLUE = "|cff0070de"
local PINK = "|cffff80ff"
local L = Tmog.L

local TmogTooltip = CreateFrame("GameTooltip", "TmogTooltip", UIParent, "GameTooltipTemplate")
TmogTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")

local TmogScanTooltip = CreateFrame("GameTooltip", "TmogScanTooltip", nil, "GameTooltipTemplate")
TmogScanTooltip:SetOwner(WorldFrame, "ANCHOR_NONE")

local insideHook = {}
local tooltipMoney = {}

local original_SetTooltipMoney = SetTooltipMoney
function SetTooltipMoney(frame, money)
	if insideHook[frame] then
		tooltipMoney[frame] = money or 0
	else
		original_SetTooltipMoney(frame, money)
	end
end

local TooltipMethods = {
    SetBagItem = function(self, container, slot)
        self.itemID = Tmog.IDFromLink(GetContainerItemLink(container, slot))
    end,
    SetInventoryItem = function(self, unit, slot, nameOnly)
		self.itemID = Tmog.IDFromLink(GetInventoryItemLink(unit, slot))
    end,
    SetLootRollItem = function(self, id)
        self.itemID = Tmog.IDFromLink(GetLootRollItemLink(id))
    end,
    SetLootItem = function(self, slot)
        self.itemID = Tmog.IDFromLink(GetLootSlotLink(slot))
    end,
    SetMerchantItem = function(self, merchantIndex)
        self.itemID = Tmog.IDFromLink(GetMerchantItemLink(merchantIndex))
    end,
    SetQuestLogItem = function(self, itemType, index)
        self.itemID = Tmog.IDFromLink(GetQuestLogItemLink(itemType, index))
    end,
    SetQuestItem = function(self, itemType, index)
        self.itemID = Tmog.IDFromLink(GetQuestItemLink(itemType, index))
    end,
    SetHyperlink = function(self, arg1)
        self.itemID = Tmog.IDFromLink(arg1)
    end,
    SetInboxItem = function(self, mailID, attachmentIndex)
		if GetInboxItemLink then
			self.itemID = Tmog.IDFromLink(GetInboxItemLink(mailID, attachmentIndex))
		else
			self.itemID = Tmog.GetItemIDByName(GetInboxItem(mailID, attachmentIndex))
		end
    end,
    SetCraftItem = function(self, skill, slot)
        self.itemID = Tmog.IDFromLink(GetCraftReagentItemLink(skill, slot))
    end,
    SetCraftSpell = function(self, slot)
        self.itemID = Tmog.IDFromLink(GetCraftItemLink(slot))
    end,
    SetTradeSkillItem = function(self, skillIndex, reagentIndex)
		if reagentIndex then
			self.itemID = Tmog.IDFromLink(GetTradeSkillReagentItemLink(skillIndex, reagentIndex))
		else
			self.itemID = Tmog.IDFromLink(GetTradeSkillItemLink(skillIndex))
		end
    end,
    SetAuctionItem = function(self, atype, index)
		self.itemID = Tmog.IDFromLink(GetAuctionItemLink(atype, index))
    end,
    SetAuctionSellItem = function(self)
		local name, texture, stackSize, quality, canUse, price, maxStack, link = GetAuctionSellItemInfo()
		if link then
			self.itemID = Tmog.IDFromLink(link)
		else
			self.itemID = Tmog.GetItemIDByName(name)
		end
    end,
    SetTradePlayerItem = function(self, index)
		self.itemID = Tmog.IDFromLink(GetTradePlayerItemLink(index))
    end,
    SetTradeTargetItem = function(self, index)
		self.itemID = Tmog.IDFromLink(GetTradeTargetItemLink(index))
    end,
}

function Tmog.HookTooltip(frame)
	if not (frame and type(frame.GetFrameType) == "function" and frame:GetFrameType() == "GameTooltip") then
		return
	end

    for method, hook in pairs(TooltipMethods) do
        local original = frame[method]
        local method, hook = method, hook
        frame[method] = function(self, a1, a2, a3)
            insideHook[self] = true
            local r1, r2, r3 = original(self, a1, a2, a3)
            insideHook[self] = nil
            hook(self, a1, a2, a3)
            Tmog.ExtendTooltip(self)
            return r1, r2, r3
        end
    end

	local original_OnHide = frame:GetScript("OnHide")
	frame:SetScript("OnHide", function()
		if original_OnHide then original_OnHide(frame) end
		frame.itemID = nil
		frame.tmogLine = nil
		tooltipMoney[frame] = 0
	end)
end

function Tmog.ExtendTooltip(tooltip)
    tooltip = tooltip or this
	local itemID = tonumber(tooltip.itemID)
	if itemID and tooltip ~= TmogTooltip and Tmog.Transmogable(itemID) then
		local line = ""
		local outfits = Tmog.GetOutfitsWithItem(itemID)
		local numOutfits = table.getn(outfits)
		local items = Tmog.GetSameAppearanceItems(itemID)
		local numItems = items and table.getn(items) or 0
		if numOutfits > 0 then
			line = GREY.." ("..string.format(L["Outfits: %s"], table.concat(outfits, ", "))..")|r"
		end
		if not items then
			if not Tmog.IsKnownAppearance(itemID) then
				line = L["Unknown appearance"].." (?)"..line
			else
				line = L["Unique appearance"]..line
			end
		else
			if numItems > 0 then
				line = L["Non-unique appearance"].." ("..numItems..")"..line
			else
				line = L["Non-unique appearance"].." (?)"..line
			end
		end
		local slot = Tmog.GetTransmogSlot(itemID, "player")
		if slot then
			if TMOG_CACHE[slot][itemID] then
				line = "("..GREEN..L["Collected"].."|r"..") "..line
			else
				line = "("..PINK..L["Not collected"].."|r"..") "..line
			end
		end
        tooltip:AddLine(line, NORMAL_FONT_COLOR.r, NORMAL_FONT_COLOR.g, NORMAL_FONT_COLOR.b, numOutfits > 1)
		tooltip.tmogLine = line
		tooltip:Show()
	end
	local money = tooltipMoney[tooltip] or 0
	if money > 0 then
		original_SetTooltipMoney(tooltip, money)
		tooltip:Show()
	end
end
