_G = _G or getfenv(0)
local L = Tmog.L

Tmog.SOURCE_CRAFTED = 1
Tmog.SOURCE_DROP = 2
Tmog.SOURCE_QUEST = 4
Tmog.SOURCE_VENDOR = 8
Tmog.SOURCE_DONATION = 16
Tmog.SOURCE_ALL = Tmog.SOURCE_CRAFTED + Tmog.SOURCE_DROP + Tmog.SOURCE_QUEST + Tmog.SOURCE_VENDOR + Tmog.SOURCE_DONATION

Tmog.ItemSourceInfo = {
    { Tmog.SOURCE_CRAFTED, L["Crafted"], },
    { Tmog.SOURCE_DROP, L["Drop"], },
    { Tmog.SOURCE_QUEST, L["Quest"], },
    { Tmog.SOURCE_VENDOR, L["Vendor"], },
    { Tmog.SOURCE_DONATION, L["Donation"], },
}

Tmog.version = GetAddOnMetadata("Tmog", "Version")
Tmog.maxColumns = 5
Tmog.maxRows = 3
Tmog.itemsPerPage = Tmog.maxColumns * Tmog.maxRows

Tmog.modelDefaultRotation = 0.3
Tmog.modelSequence = 66 -- used to pause model animations
Tmog.modelsDressedPerFrame = 2

local _, class = UnitClass("player")
local _, race = UnitRace("player")
race = string.lower(race)
Tmog.canDualWeild = class == "WARRIOR" or class == "HUNTER" or class == "ROGUE"
Tmog.playerClass = class
Tmog.playerRace = race
Tmog.playerSex = UnitSex("player") - 1    -- 1 - male, 2 - female
local RaceBits = { human = 1, orc = 2, dwarf = 4, nightelf = 8, scourge = 16, tauren = 32, gnome = 64, troll = 128, goblin = 256, bloodelf = 512 }
local ClassBits = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024 }
local RaceFactionTemplateIDs = { human = 1, orc = 2, dwarf = 3, nightelf = 4, scourge = 5, tauren = 6, gnome = 115, troll = 116, goblin = 1609, bloodelf = 1610 }
Tmog.playerRaceBit = RaceBits[Tmog.playerRace]
Tmog.playerClassBit = ClassBits[Tmog.playerClass]
Tmog.playerFactionTemplate = Tmog.FactionTemplate[RaceFactionTemplateIDs[race]]

Tmog.OrderDress = { 1, 3, 4, 5, 6, 7, 8, 9, 10, 15, 18, 16, 17, 19 }    -- for dressing models inside addon
Tmog.OrderLink = { 1, 3, 15, 5, 4, 19, 9, 10, 6, 7, 8, 16, 17, 18 }     -- for creating and decoding outfit links

Tmog.Light = {}
Tmog.Light.playerModel =        { 1, 0, -0.3, -1, -1,   0.55, 1.0, 1.0, 1.0,   0.8, 1.0, 1.0, 1.0 }
Tmog.Light.fullscreenModel =    { 1, 0, -0.5, -1, -0.7, 0.42, 1.0, 1.0, 1.0,   0.8, 1.0, 1.0, 1.0 }
Tmog.Light.previewNormal =      { 1, 0, -0.3,  0, -1,   0.65, 1.0, 1.0, 1.0,   0.8, 1.0, 1.0, 1.0 }
Tmog.Light.previewHighlight =   { 1, 0, -0.3,  0, -1,   0.9,  1.0, 1.0, 1.0,   0.8, 1.0, 1.0, 1.0 }

Tmog.TooltipsToHook = {
	["GameTooltip"] = true,
	["TmogTooltip"] = true,
	["AtlasLootTooltip"] = true,
	["AtlasLootTooltip2"] = true,
	["ItemRefTooltip"] = true,
}

-- these slots change type together
Tmog.LinkedSlots = {
	[1] = true,
	[3] = true,
	[5] = true,
	[6] = true,
	[7] = true,
	[8] = true,
	[9] = true,
	[10] = true
}

Tmog.InventorySlots = {
	["HeadSlot"] = 1,
	["ShoulderSlot"] = 3,
	["ShirtSlot"] = 4,
	["ChestSlot"] = 5,
	["WaistSlot"] = 6,
	["LegsSlot"] = 7,
	["FeetSlot"] = 8,
	["WristSlot"] = 9,
	["HandsSlot"] = 10,
	["BackSlot"] = 15,
	["MainHandSlot"] = 16,
	["SecondaryHandSlot"] = 17,
	["RangedSlot"] = 18,
	["TabardSlot"] = 19
}

Tmog.InventorySlotToString = {
    [1] = HEADSLOT,
	[3] = SHOULDERSLOT,
	[4] = SHIRTSLOT,
	[5] = CHESTSLOT,
	[6] = WAISTSLOT,
	[7] = LEGSSLOT,
	[8] = FEETSLOT,
	[9] = WRISTSLOT,
	[10] = HANDSSLOT,
	[15] = BACKSLOT,
	[16] = MAINHANDSLOT,
	[17] = SECONDARYHANDSLOT,
	[18] = RANGEDSLOT,
	[19] = TABARDSLOT
}

Tmog.InventoryTypeToSlot = {
	["INVTYPE_HEAD"] = 1,
	["INVTYPE_SHOULDER"] = 3,
	["INVTYPE_CHEST"] = 5,
	["INVTYPE_ROBE"] = 5,
	["INVTYPE_WAIST"] = 6,
	["INVTYPE_LEGS"] = 7,
	["INVTYPE_FEET"] = 8,
	["INVTYPE_WRIST"] = 9,
	["INVTYPE_HAND"] = 10,
	["INVTYPE_CLOAK"] = 15,
	["INVTYPE_WEAPONMAINHAND"] = 16,
	["INVTYPE_2HWEAPON"] = 16,
	["INVTYPE_WEAPON"] = 16,
	["INVTYPE_WEAPONOFFHAND"] = 17,
	["INVTYPE_HOLDABLE"] = 17,
	["INVTYPE_SHIELD"] = 17,
	["INVTYPE_RANGED"] = 18,
	["INVTYPE_RANGEDRIGHT"] = 18,
	["INVTYPE_TABARD"] = 19,
	["INVTYPE_BODY"] = 4,
}

Tmog.SlotAllowedInvTypes = {
	[1] = { ["INVTYPE_HEAD"] = true },
	[3] = { ["INVTYPE_SHOULDER"] = true },
	[4] = { ["INVTYPE_BODY"] = true },
	[5] = { ["INVTYPE_CHEST"] = true, ["INVTYPE_ROBE"] = true },
	[6] = { ["INVTYPE_WAIST"] = true },
	[7] = { ["INVTYPE_LEGS"] = true },
	[8] = { ["INVTYPE_FEET"] = true },
	[9] = { ["INVTYPE_WRIST"] = true },
	[10] = { ["INVTYPE_HAND"] = true },
	[15] = { ["INVTYPE_CLOAK"] = true },
	[16] = { ["INVTYPE_WEAPONMAINHAND"] = true, ["INVTYPE_2HWEAPON"] = true, ["INVTYPE_WEAPON"] = true },
	[17] = { ["INVTYPE_WEAPONOFFHAND"] = true, ["INVTYPE_HOLDABLE"] = true, ["INVTYPE_SHIELD"] = true, ["INVTYPE_WEAPON"] = true },
	[18] = { ["INVTYPE_RANGED"] = true, ["INVTYPE_RANGEDRIGHT"] = true },
	[19] = { ["INVTYPE_TABARD"] = true },
}

Tmog.ClassItemTypes = {
	DRUID = {
		[L["Cloth"]] = true,
		[L["Leather"]] = true,
		[L["Daggers"]] = true,
		[L["One-Handed Maces"]] = true,
		[L["Fist Weapons"]] = true,
		[L["Two-Handed Maces"]] = true,
		[L["Polearms"]] = true,
		[L["Staves"]] = true,
		[L["Miscellaneous"]] = true,
	},
	SHAMAN = {
		[L["Cloth"]] = true,
		[L["Leather"]] = true,
		[L["Mail"]] = true,
		[L["Daggers"]] = true,
		[L["One-Handed Axes"]] = true,
		[L["One-Handed Maces"]] = true,
		[L["Fist Weapons"]] = true,
		[L["Two-Handed Axes"]] = true,
		[L["Two-Handed Maces"]] = true,
		[L["Staves"]] = true,
		[L["Shields"]] = true,
		[L["Miscellaneous"]] = true,
	},
	PALADIN = {
		[L["Cloth"]] = true,
		[L["Leather"]] = true,
		[L["Mail"]] = true,
		[L["Plate"]] = true,
		[L["One-Handed Axes"]] = true,
		[L["One-Handed Swords"]] = true,
		[L["One-Handed Maces"]] = true,
		[L["Two-Handed Axes"]] = true,
		[L["Two-Handed Swords"]] = true,
		[L["Two-Handed Maces"]] = true,
		[L["Polearms"]] = true,
		[L["Shields"]] = true,
		[L["Miscellaneous"]] = true,
	},
	MAGE = {
		[L["Cloth"]] = true,
		[L["Staves"]] = true,
		[L["Daggers"]] = true,
		[L["One-Handed Swords"]] = true,
		[L["Wands"]] = true,
		[L["Miscellaneous"]] = true,
	},
	WARLOCK = {
		[L["Cloth"]] = true,
		[L["Staves"]] = true,
		[L["Daggers"]] = true,
		[L["One-Handed Swords"]] = true,
		[L["Wands"]] = true,
		[L["Miscellaneous"]] = true,
	},
	PRIEST = {
		[L["Cloth"]] = true,
		[L["Staves"]] = true,
		[L["Daggers"]] = true,
		[L["One-Handed Maces"]] = true,
		[L["Wands"]] = true,
		[L["Miscellaneous"]] = true,
	},
	WARRIOR = {
		[L["Cloth"]] = true,
		[L["Leather"]] = true,
		[L["Mail"]] = true,
		[L["Plate"]] = true,
		[L["Daggers"]] = true,
		[L["Fist Weapons"]] = true,
		[L["Staves"]] = true,
		[L["One-Handed Axes"]] = true,
		[L["One-Handed Swords"]] = true,
		[L["One-Handed Maces"]] = true,
		[L["Two-Handed Axes"]] = true,
		[L["Two-Handed Swords"]] = true,
		[L["Two-Handed Maces"]] = true,
		[L["Polearms"]] = true,
		[L["Shields"]] = true,
		[L["Bows"]] = true,
		[L["Guns"]] = true,
		[L["Crossbows"]] = true,
		[L["Miscellaneous"]] = true,
	},
	ROGUE = {
		[L["Cloth"]] = true,
		[L["Leather"]] = true,
		[L["Daggers"]] = true,
		[L["Fist Weapons"]] = true,
		[L["One-Handed Axes"]] = true,
		[L["One-Handed Swords"]] = true,
		[L["One-Handed Maces"]] = true,
		[L["Bows"]] = true,
		[L["Guns"]] = true,
		[L["Crossbows"]] = true,
		[L["Miscellaneous"]] = true,
	},
	HUNTER = {
		[L["Cloth"]] = true,
		[L["Leather"]] = true,
		[L["Mail"]] = true,
		[L["Daggers"]] = true,
		[L["Fist Weapons"]] = true,
		[L["Staves"]] = true,
		[L["One-Handed Axes"]] = true,
		[L["One-Handed Swords"]] = true,
		[L["Two-Handed Axes"]] = true,
		[L["Two-Handed Swords"]] = true,
		[L["Polearms"]] = true,
		[L["Bows"]] = true,
		[L["Guns"]] = true,
		[L["Crossbows"]] = true,
		[L["Miscellaneous"]] = true,
	}
}

Tmog.InventorySlotItemTypes = {
    [1] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"],L["Miscellaneous"] },
    [3] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"] },
    [4] = { L["Miscellaneous"] },
    [5] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"],L["Miscellaneous"] },
    [6] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"] },
    [7] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"] },
    [8] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"],L["Miscellaneous"] },
    [9] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"] },
    [10] = { L["Cloth"],L["Leather"],L["Mail"],L["Plate"] },
    [15] = { L["Cloth"] },
    [16] = { L["Daggers"],L["One-Handed Axes"],L["One-Handed Swords"],L["One-Handed Maces"],L["Fist Weapons"],L["Polearms"],L["Staves"],L["Two-Handed Axes"],L["Two-Handed Swords"],L["Two-Handed Maces"] },
    [17] = { L["Daggers"],L["One-Handed Axes"],L["One-Handed Swords"],L["One-Handed Maces"],L["Fist Weapons"],L["Miscellaneous"],L["Shields"],},
    [18] = { L["Bows"],L["Guns"],L["Crossbows"],L["Wands"] },
    [19] = { L["Miscellaneous"] },
}

Tmog.Positions = {}
Tmog.Positions[L["Daggers"]] = {
	bloodelf = { { 9.50, -0.11, 0.17, 1.09 }, { 8.50, 0.28, 0.17, 0.74 }, { 9.50, 0.00, 0.00, -0.95 }, { 8.50, 0.28, 0.17, -1.21 } },
	scourge = { { 6.50, 0.14, 0.27, 1.53 }, { 8.10, -0.21, 0.55, 0.84 }, { 6.50, -0.16, 0.32, -0.47 }, { 8.10, 0.08, -0.02, -0.81 } },
	orc = { { 7.00, 0.03, 0.70, 0.91 }, { 7.50, 0.60, 0.63, 0.74 }, { 6.60, 0.00, 0.70, -0.83 }, { 7.50, -0.76, 0.70, -0.85 } },
	gnome = { { 4.10, 0.22, 0.68, -5.62 }, { 4.00, 0.28, 0.85, 0.66 }, { 4.70, -0.36, 0.68, -0.54 }, { 4.00, -0.21, 0.84, -0.54 } },
	dwarf = { { 5.00, -0.22, 1.09, 0.93 }, { 5.00, 0.14, 0.90, 0.63 }, { 5.30, -0.38, 1.23, -0.64 }, { 5.30, -0.24, 0.68, -0.64 } },
	tauren = { { 7.00, 0.16, 1.31, 0.53 }, { 6.20, -0.58, 1.34, 0.80 }, { 7.00, 0.16, 1.31, -0.95 }, { 6.20, 0.28, 1.83, -0.79 } },
	nightelf = { { 10.30, -0.17, 0.00, 0.51 }, { 10.90, -0.13, 0.05, 0.82 }, { 10.00, 0.00, 0.00, -0.89 }, { 10.90, -0.13, 0.05, -0.96 } },
	human = { { 6.80, -0.13, -0.13, -5.33 }, { 5.40, -0.62, 0.28, 1.12 }, { 6.80, 0.01, -0.15, -6.96 }, { 5.40, 0.06, 0.28, -0.85 } },
	troll = { { 9.10, 0.13, 2.13, 0.68 }, { 10.00, -0.22, 1.19, 0.91 }, { 9.10, -0.28, 1.79, -0.87 }, { 10.00, 0.03, 1.06, -1.08 } },
	goblin = { { 4.80, -0.11, 0.82, 1.09 }, { 6.00, -0.05, 1.77, 0.89 }, { 4.80, 0.05, 0.81, -0.83 }, { 6.00, -0.14, 1.45, -0.87 } },
}
Tmog.Positions[L["Wands"]] = {
	bloodelf = { { 9.50, 0.09, 0.17, 1.07 }, { 8.80, 0.06, 0.30, 0.91 } },
	scourge = { { 6.70, 0.66, 0.16, 1.26 }, { 8.40, 0.14, 0.55, 0.66 } },
	orc = { { 7.30, 0.32, 0.68, 0.80 }, { 8.10, 0.65, 0.65, 0.70 } },
	gnome = { { 4.90, 0.52, 0.85, 0.55 }, { 3.90, 0.28, 0.79, 0.70 } },
	dwarf = { { 5.00, 0.44, 1.15, 0.68 }, { 5.50, 0.27, 0.87, 0.57 } },
	tauren = { { 8.00, 0.30, 1.28, 0.59 }, { 7.20, -0.05, 1.53, 0.72 } },
	nightelf = { { 10.10, 0.02, 0.21, 0.61 }, { 10.70, 0.05, 0.06, 0.84 } },
	human = { { 7.50, 0.00, 0.00, 0.91 }, { 5.40, -0.09, 0.25, 1.12 } },
	troll = { { 10.00, 0.57, 2.16, 0.59 }, { 10.00, 0.05, 1.15, 0.89 } },
	goblin = { { 5.10, 0.33, 0.95, 0.97 }, { 6.00, -0.03, 1.68, 0.89 } },
}
Tmog.Positions[L["Fist Weapons"]] = {
	bloodelf = { { 9.30, 0.06, 0.14, 1.81 }, { 8.80, 0.32, 0.25, 1.47 }, { 9.50, -0.32, -0.11, -1.71 }, { 8.80, 0.14, 0.41, -1.73 } },
	scourge = { { 6.00, 0.36, 0.33, 1.95 }, { 8.00, -0.27, 0.24, 1.64 }, { 6.60, -0.19, 0.81, -1.14 }, { 8.00, 0.36, 0.28, -1.54 } },
	orc = { { 7.00, 0.14, 1.22, 1.45 }, { 7.10, 0.28, 0.87, 1.87 }, { 7.00, -0.36, 1.25, -1.21 }, { 7.20, -0.79, 0.73, -1.65 } },
	gnome = { { 4.00, 0.21, 0.98, 1.66 }, { 3.40, 0.25, 1.11, 1.68 }, { 3.70, -0.35, 0.95, -1.27 }, { 3.50, -0.44, 1.01, -1.18 } },
	dwarf = { { 4.60, 0.11, 1.55, 1.49 }, { 5.30, -0.05, 1.19, 1.49 }, { 4.90, -0.40, 1.71, -1.42 }, { 5.00, -0.11, 1.03, -1.39 } },
	tauren = { { 7.50, 0.22, 1.42, 1.30 }, { 7.00, 0.32, 1.83, 1.28 }, { 7.10, -0.24, 1.28, -1.42 }, { 7.00, 0.11, 2.05, -1.31 } },
	nightelf = { { 10.50, 0.09, 0.27, 1.45 }, { 11.20, 0.68, 0.32, 1.34 }, { 10.50, -0.00, 0.28, -1.62 }, { 11.20, -0.30, 0.43, -1.61 } },
	human = { { 7.60, 0.49, 0.35, 1.32 }, { 5.50, 0.14, 0.36, 1.74 }, { 7.60, -0.25, 0.46, -1.34 }, { 5.40, -0.05, 0.27, -1.58 } },
	troll = { { 9.60, -0.14, 2.64, 1.62 }, { 10.30, -0.11, 1.58, 1.60 }, { 9.20, -0.14, 2.05, -1.50 }, { 10.60, -0.33, 1.20, -1.62 } },
	goblin = { { 4.80, -0.21, 1.42, 1.81 }, { 6.00, 0.05, 2.10, 1.55 }, { 4.60, 0.09, 1.25, -1.31 }, { 6.00, -0.14, 1.88, -1.39 } },
}

Tmog.Positions["INVTYPE_HEAD"] = {
	bloodelf = { { 11.50, 0.13, -3.56, 0.61 }, { 9.00, 0.33, -3.04, 0.61 }, },
	scourge = { { 8.40, -0.05, -2.81, 0.61 }, { 8.70, -0.25, -2.88, 0.53 }, },
	orc = { { 9.40, -0.16, -2.86, 0.21 }, { 9.90, 0.00, -2.59, 0.59 }, },
	gnome = { { 4.80, 0.02, -1.09, 0.40 }, { 4.20, 0.13, -1.06, 0.40 }, },
	dwarf = { { 7.00, -0.10, -1.27, 0.48 }, { 6.50, -0.03, -1.77, 0.48 }, },
	tauren = { { 9.80, -0.48, -2.36, 0.28 }, { 9.60, -0.22, -1.56, 0.30 }, },
	nightelf = { { 13.20, -0.08, -3.95, 0.65 }, { 12.30, -0.09, -3.42, 0.57 }, },
	human = { { 9.10, -0.05, -3.20, 0.61 }, { 7.70, 0.21, -2.99, 0.61 }, },
	troll = { { 11.10, -0.22, -2.67, 0.25 }, { 11.50, 0.13, -2.92, 0.40 }, },
	goblin = { { 5.80, -0.16, -1.20, 0.61 }, { 7.00, 0.12, -1.22, 0.61 }, },
}
Tmog.Positions["INVTYPE_SHOULDER"] = {
	bloodelf = { { 9.00, 0.58, -3.01, 1.24 }, { 9.20, 0.83, -2.35, 0.42 }, },
	scourge = { { 7.60, 0.85, -2.58, 0.84 }, { 8.90, 0.52, -2.25, 0.38 }, },
	orc = { { 6.10, 1.41, -2.81, 0.65 }, { 8.10, 0.85, -2.21, 1.01 }, },
	gnome = { { 4.60, 0.66, -0.43, 0.94 }, { 3.80, 0.60, -0.25, 0.94 }, },
	dwarf = { { 5.10, 0.82, -1.15, 0.76 }, { 5.60, 0.65, -1.26, 0.63 }, },
	tauren = { { 7.50, 1.49, -2.75, 0.38 }, { 8.50, 1.00, -1.42, 0.74 }, },
	nightelf = { { 10.40, 0.43, -3.24, 1.03 }, { 11.70, 0.62, -2.58, 0.93 }, },
	human = { { 7.50, 0.87, -2.54, 0.69 }, { 7.20, 0.79, -2.31, 0.69 }, },
	troll = { { 9.90, 0.47, -2.13, 0.61 }, { 10.70, 0.71, -2.04, 1.13 }, },
	goblin = { { 5.70, 0.77, -0.76, 0.94 }, { 7.00, 0.79, -0.24, 0.94 }, },
}
Tmog.Positions["INVTYPE_CHEST"] = {
	bloodelf = { { 10.80, 0.02, -1.90, 0.40 }, { 9.10, 0.25, -1.22, 0.09 }, },
	scourge = { { 8.10, 0.21, -1.22, 0.51 }, { 9.20, 0.13, -1.06, -0.68 }, },
	orc = { { 8.20, -0.03, -1.06, 0.30 }, { 8.80, 0.06, -0.88, 0.66 }, },
	gnome = { { 4.90, 0.00, 0.63, 0.30 }, { 4.50, 0.02, 0.79, 0.01 }, },
	dwarf = { { 6.30, -0.02, 0.36, 0.30 }, { 6.10, -0.13, 0.03, 0.30 }, },
	tauren = { { 8.90, -0.16, -0.68, 0.30 }, { 8.90, 0.02, 0.30, 0.30 }, },
	nightelf = { { 12.00, 0.01, -1.84, 0.30 }, { 11.90, -0.06, -1.72, 0.30 }, },
	human = { {8.20,0.18,-1.26,0.30}, { 7.20, 0.13, -1.23, 0.30 }, },
	troll = { { 10.30, -0.13, 0.00, 0.34 }, { 10.40, 0.05, -0.73, 0.34 }, },
	goblin = { { 5.80, -0.06, 0.47, 0.63 }, { 6.70, 0.11, 0.70, 0.38 }, },
}
Tmog.Positions["INVTYPE_WAIST"] = {
	bloodelf = { { 11.80, 0.22, -1.25, -0.46 }, { 9.50, 0.19, -0.70, -0.46 }, },
	scourge = { { 10.10, -0.47, -0.76, -0.34 }, { 10.00, -0.00, -0.62, -0.51 }, },
	orc = { { 10.50, -0.09, -0.62, -0.19 }, { 9.70, -0.05, -0.27, -0.42 }, },
	gnome = { { 6.20, 0.05, 0.93, -0.63 }, { 5.40, -0.09, 0.93, -0.63 }, },
	dwarf = { { 7.00, -0.03, 0.92, -0.28 }, { 6.80, -0.11, 0.46, -0.28 }, },
	tauren = { { 10.90, -0.02, 0.17, -0.61 }, { 10.10, 0.05, 1.53, -0.36 }, },
	nightelf = { { 13.50, 0.03, -0.95, -0.25 }, { 12.40, -0.00, -0.81, -0.30 }, },
	human = { { 9.30, 0.11, -0.43, -0.46 }, { 8.10, 0.17, -0.60, -0.46 }, },
	troll = { { 14.70, -0.35, -0.09, -0.30 }, { 12.50, 0.00, 0.00, -0.30 }, },
	goblin = { { 6.90, 0.00, 0.93, -0.00 }, { 8.00, 0.19, 1.03, 0.62 }, },
}
Tmog.Positions["INVTYPE_LEGS"] = {
	bloodelf = { { 8.40, -0.13, 0.62, 0.31 }, { 7.30, 0.27, 0.66, 0.06 }, },
	scourge = { { 6.80, 0.27, 0.63, 1.31 }, { 7.30, -0.14, 1.00, 0.44 }, },
	orc = { { 7.40, 0.22, 1.09, 0.31 }, { 7.10, -0.03, 1.22, 0.31 }, },
	gnome = { { 5.40, 0.09, 1.26, 0.67 }, { 4.90, 0.13, 1.26, 0.67 }, },
	dwarf = { { 5.60, -0.02, 1.69, 0.31 }, { 5.60, -0.14, 1.34, 0.31 }, },
	tauren = { { 9.00, -0.08, 1.50, -0.43 }, { 8.70, 0.04, 2.50, -0.31 }, },
	nightelf = { { 10.00, 0.11, 0.92, 0.31 }, { 8.80, -0.08, 0.88, -0.09 }, },
	human = { { 7.10, 0.11, 0.88, 0.31 }, { 5.60, 0.06, 0.77, -0.11 }, },
	troll = { { 9.40, -0.09, 1.88, -0.36 }, { 8.90, -0.13, 1.72, -0.36 }, },
	goblin = { { 5.60, -0.00, 1.53, 0.33 }, { 7.10, 0.11, 1.68, 0.33 }, },
}
Tmog.Positions["INVTYPE_FEET"] = {
	bloodelf = { { 9.80, -0.13, 1.97, 1.41 }, { 7.80, 0.51, 2.40, 0.53 }, },
	scourge = { { 7.30, -0.38, 1.90, -0.45 }, { 8.20, 0.14, 2.04, -0.45 }, },
	orc = { { 7.40, 0.16, 2.47, 0.70 }, { 8.10, 0.17, 2.72, 0.70 }, },
	gnome = { { 5.40, 0.22, 1.63, 0.97 }, { 5.20, 0.22, 1.61, 0.97 }, },
	dwarf = { { 5.60, -0.06, 2.56, -0.72 }, { 5.90, -0.11, 2.26, -0.72 }, },
	tauren = { { 9.00, -0.19, 2.37, -0.39 }, { 9.00, 0.02, 3.73, -0.39 }, },
	nightelf = { { 10.50, 0.07, 2.47, 0.93 }, { 10.80, 0.12, 2.73, -0.39 }, },
	human = { { 8.00, 0.19, 2.18, -0.45 }, { 6.80, 0.08, 2.28, -0.45 }, },
	troll = { { 9.40, -0.02, 3.33, -0.70 }, { 10.20, -0.18, 3.49, -0.70 }, },
	goblin = { { 5.10, 0.09, 1.91, -0.75 }, { 7.20, 0.08, 2.35, 0.53 }, },
}
Tmog.Positions["INVTYPE_WRIST"] = {
	bloodelf = { { 10.50, 0.38, -0.87, 1.50 }, { 9.20, 0.33, -0.57, 1.50 }, },
	scourge = { { 7.90, 0.19, -0.41, 2.06 }, { 9.20, -0.05, -0.54, 1.46 }, },
	orc = { { 8.40, 0.47, -0.22, 1.50 }, { 8.20, 0.51, -0.27, 1.83 }, },
	gnome = { { 5.40, 0.19, 0.60, 1.77 }, { 5.10, 0.49, 0.73, 1.60 }, },
	dwarf = { { 5.70, 0.32, 0.70, 1.50 }, { 6.20, 0.06, 0.36, 1.56 }, },
	tauren = { { 9.20, 0.14, -0.19, 1.50 }, { 9.00, 0.19, 0.92, 1.50 }, },
	nightelf = { { 11.80, 0.28, -0.87, 1.50 }, { 12.50, 0.40, -0.71, 1.50 }, },
	human = { { 8.90, 0.52, -0.55, 1.50 }, { 7.60, 0.38, -0.60, 1.75 }, },
	troll = { { 11.20, 0.46, 1.11, 1.50 }, { 11.10, 0.28, 0.25, 1.50 }, },
	goblin = { { 5.70, 0.71, 0.66, 1.50 }, { 7.00, 0.51, 1.14, 1.50 }, },
}
Tmog.Positions["INVTYPE_HAND"] = {
	bloodelf = { { 10.20, 0.36, -0.47, 1.50 }, { 8.80, 0.21, -0.17, 1.50 }, },
	scourge = { { 7.10, 0.11, -0.02, 2.09 }, { 8.70, 0.63, -0.26, 0.63 }, },
	orc = { { 8.10, 0.05, 0.13, 1.63 }, { 8.00, 0.68, 0.05, 1.63 }, },
	gnome = { { 5.10, 0.38, 0.84, 1.48 }, { 4.70, 0.49, 0.95, 1.48 }, },
	dwarf = { { 5.30, 0.27, 1.06, 1.50 }, { 5.60, 0.05, 0.68, 1.50 }, },
	tauren = { { 8.30, 0.09, 0.38, 1.50 }, { 8.20, 0.08, 1.49, 1.50 }, },
	nightelf = { { 11.50, 0.33, -0.43, 1.50 }, { 11.50, 0.34, -0.32, 1.56 }, },
	human = { { 8.20, 0.44, -0.22, 1.50 }, { 7.20, 0.54, -0.33, 1.50 }, },
	troll = { { 10.20, 0.33, 1.68, 1.50 }, { 10.30, 0.19, 0.54, 1.50 }, },
	goblin = { { 4.80, 0.57, 1.01, 1.50 }, { 6.10, 0.46, 1.50, 1.50 }, },
}
Tmog.Positions["INVTYPE_CLOAK"] = {
	bloodelf = { { 8.00, -0.43, -0.76, 3.20 }, { 6.20, 0.07, -0.28, 3.20 }, },
	scourge = { { 5.10, -0.65, -0.28, 3.49 }, { 6.60, 0.02, -0.30, 3.10 }, },
	orc = { { 6.00, 0.00, 0.00, 3.20 }, { 5.40, -0.05, 0.13, 3.20 }, },
	gnome = { { 3.80, -0.03, 0.73, 3.20 }, { 3.60, -0.06, 0.81, 3.20 }, },
	dwarf = { { 4.50, -0.06, 0.74, 3.20 }, { 4.60, -0.05, 0.44, 3.20 }, },
	tauren = { { 7.10, 0.00, 0.00, 3.20 }, { 6.20, 0.00, 0.81, 3.20 }, },
	nightelf = { { 9.50, 0.08, -0.81, 3.20 }, { 9.10, 0.14, -0.56, 3.20 }, },
	human = { { 7.00, 0.08, -0.65, 3.20 }, { 5.80, -0.03, -0.58, 3.20 }, },
	troll = { { 8.00, -0.02, 0.06, 3.20 }, { 8.20, -0.33, 0.00, 3.20 }, },
	goblin = { { 4.80, 0.11, 0.57, 3.20 }, { 5.60, -0.08, 0.87, 3.20 }, },
}
Tmog.Positions["INVTYPE_WEAPONMAINHAND"] = {
	bloodelf = { { 7.00, -0.49, 0.62, 1.03 }, { 7.00, -0.16, 0.52, 0.61 }, },
	scourge = { { 4.20, 0.13, 0.24, 1.05 }, { 6.10, -0.36, 1.03, 0.71 }, },
	orc = { { 4.60, -0.05, 0.46, 0.53 }, { 5.70, -0.13, 0.71, 0.52 }, },
	gnome = { { 3.10, 0.03, 0.62, 0.44 }, { 2.40, -0.05, 0.47, 0.57 }, },
	dwarf = { { 3.20, -0.14, 0.78, 0.51 }, { 3.90, 0.02, 0.41, -0.48 }, },
	tauren = { { 4.60, -0.54, 1.56, 0.42 }, { 4.40, -0.32, 1.26, 0.44 }, },
	nightelf = { { 8.20, -0.66, 0.46, 0.61 }, { 8.30, -0.25, 0.16, 0.76 }, },
	human = { { 5.50,-0.13,0.05,0.76 }, { 3.50, -0.95, 0.54, 1.03 }, },
	troll = { { 7.10, -0.08, 1.99, 0.61 }, { 8.60, -0.27, 1.56, 0.69 }, },
	goblin = { { 2.90, -0.40, 0.55, 1.09 }, { 4.40, -0.05, 1.26, 0.67 }, },
}
Tmog.Positions["INVTYPE_WEAPONOFFHAND"] = {
	bloodelf = { { 7.00, 0.58, 0.53, -1.03 }, { 7.00, 0.55, 0.19, -1.01 }, },
	scourge = { { 4.20, 0.46, 0.27, -0.23 }, { 6.10, 0.46, -0.31, -0.71 }, },
	orc = { { 4.60, 0.30, 0.37, -0.53 }, { 5.70, -0.11, 0.62, -0.67 }, },
	gnome = { { 3.10, 0.03, 0.45, -0.38 }, { 2.40, 0.08, 0.44, -0.36 }, },
	dwarf = { { 3.20, -0.05, 0.71, -0.51 }, { 3.90, -0.33, 0.90, -0.61 }, },
	tauren = { { 4.40, 0.03, 1.23, -0.61 }, { 4.40, 0.72, 1.64, -0.54 }, },
	nightelf = { {8.20,0.82,-0.57,-0.90}, { 8.30, 0.16, 0.18, -0.64 }, },
	human = { { 5.50, 0.47, -0.01, -0.61 }, { 3.50, 0.87, 0.29, -0.90 }, },
	troll = { { 7.10, -0.08, 1.20, -0.61 }, { 8.60, 0.25, 1.31, -0.82 }, },
	goblin = { { 2.90, -0.00, 0.11, -0.63 }, { 4.40, -0.07, 0.68, -0.71 }, },
}
Tmog.Positions["INVTYPE_RANGED"] = {
	bloodelf = { { 7.80, 0.00, -0.17, -0.65 }, { 7.70, 0.26, 0.35, -0.78 }, },
	scourge = { { 4.80, 0.00, 0.00, -0.23 }, { 6.30, 0.06, -0.19, -0.44 }, },
	orc = { { 5.80, -0.05, 0.84, -0.46 }, { 6.40, -0.65, 0.35, -0.57 }, },
	gnome = { { 3.20, -0.19, 0.40, -0.25 }, { 2.60, -0.05, 0.43, -0.25 }, },
	dwarf = { { 3.60, -0.03, 0.82, -0.61 }, { 4.00, -0.03, 0.24, -0.61 }, },
	tauren = { { 5.60, 0.02, 0.92, -0.61 }, { 5.50, 0.74, 2.26, -0.61 }, },
	nightelf = { { 8.40, -0.13, -0.33, -0.69 }, { 8.80, 0.03, -0.11, -0.61 }, },
	human = { { 6.10, 0.33, 0.25, -0.61 }, { 4.10, 0.43, 0.46, -0.74 }, },
	troll = { { 7.30, -0.22, 1.52, -0.61 }, { 9.10, -0.00, 0.93, -0.74 }, },
	goblin = { { 3.80, 0.00, 0.93, -0.61 }, { 4.40, -0.17, 0.68, -0.71 }, },
}
Tmog.Positions["INVTYPE_RANGEDRIGHT"] = {
	bloodelf = { { 7.80, 0.00, -0.17, 0.65 }, { 7.30, -0.04, 0.35, 0.57 }, },
	scourge = { { 4.80, -0.00, 0.30, 1.13 }, { 6.30, -0.08, 1.11, 0.48 }, },
	orc = { { 5.80, 0.03, 0.10, 0.46 }, { 6.40, 0.09, 0.56, 0.57 }, },
	gnome = { { 3.20, -0.10, 0.45, 0.50 }, { 2.60, -0.05, 0.43, 0.44 }, },
	dwarf = { { 3.30, -0.13, 0.37, 0.55 }, { 4.00, -0.17, 0.52, 0.42 }, },
	tauren = { { 5.60, -0.09, 1.19, 0.32 }, { 5.20, -0.29, 1.17, 0.44 }, },
	nightelf = { { 8.40, -0.00, 0.21, 0.36 }, { 8.80, 0.03, -0.11, 0.61 }, },
	human = { { 5.90, -0.00, -0.24, 0.61 }, { 4.10, -0.47, 0.18, 0.74 }, },
	troll = { { 7.30, -0.22, 1.52, 0.61 }, { 8.50, -0.17, 1.20, 0.68 }, },
	goblin = { { 3.80, 0.16, 0.38, 0.76 }, { 4.40, -0.20, 1.03, 0.71 }, },
}
Tmog.Positions["INVTYPE_SHIELD"] = {
	bloodelf = { { 7.00, -0.98, -0.65, -0.79 }, { 7.00, 0.01, -0.50, -1.65 }, },
	scourge = { { 4.20, -0.25, 0.19, -1.17 }, { 7.00, -0.49, -0.24, -0.83 }, },
	orc = { { 4.60, -0.05, 0.46, -1.50 }, { 5.70, -1.13, -0.08, -1.50 }, },
	gnome = { { 3.10, -0.49, 0.67, -1.12 }, { 2.40, -0.45, 0.55, -1.25 }, },
	dwarf = { { 3.20, -0.27, 0.76, -1.50 }, { 3.50, -0.48, 0.61, -1.31 }, },
	tauren = { { 4.20, -0.36, 0.52, -1.50 }, { 4.40, -0.43, 1.40, -1.17 }, },
	nightelf = { {8.60,-0.78,-0.50,-1.23}, { 8.30, -0.22, -0.79, -1.50 }, },
	human = { { 5.50, -0.13, 0.05, -1.50 }, { 4.70, -0.00, -0.27, -1.50 }, },
	troll = { { 5.60, -0.22, 0.93, -1.50 }, { 8.60, -0.43, 0.45, -1.50 }, },
	goblin = { { 3.20, -0.02, 0.22, -1.50 }, { 4.60, -0.40, 0.80, -1.67 }, },
}
Tmog.Positions["INVTYPE_HOLDABLE"] = {
	bloodelf = { { 9.10, -0.30, 0.40, -0.72 }, { 8.00, 0.09, 0.38, -1.01 }, },
	scourge = { { 5.00, -0.21, 0.58, -0.46 }, { 6.50, 0.14, -0.03, -0.79 }, },
	orc = { { 5.40, -0.08, 0.96, -0.79 }, { 6.00, -0.62, 0.66, -0.94 }, },
	gnome = { { 3.00, -0.28, 0.71, -0.61 }, { 3.30, -0.30, 0.77, -0.42 }, },
	dwarf = { { 3.90, -0.57, 1.28, -0.59 }, { 4.50, -0.30, 0.93, -0.59 }, },
	tauren = { { 5.50, -0.29, 1.26, -0.90 }, { 5.80, 0.36, 1.93, -0.90 }, },
	nightelf = { { 9.70, -0.13, 0.04, -0.84 }, { 9.40, -0.09, 0.18, -0.97 }, },
	human = { { 6.80, -0.19, 0.34, -0.61 }, { 4.30, -0.05, 0.28, -0.87 }, },
	troll = { { 7.00, -0.46, 1.69, -0.87 }, { 8.50, -0.11, 1.26, -1.14 }, },
	goblin = { { 3.80, -0.19, 0.74, -0.68 }, { 4.50, -0.19, 1.19, -0.87 }, },
}
Tmog.Positions["INVTYPE_ROBE"] = Tmog.Positions["INVTYPE_CHEST"]
Tmog.Positions["INVTYPE_TABARD"] = Tmog.Positions["INVTYPE_CHEST"]
Tmog.Positions["INVTYPE_BODY"] = Tmog.Positions["INVTYPE_CHEST"]
Tmog.Positions["INVTYPE_WEAPON"] = Tmog.Positions["INVTYPE_WEAPONMAINHAND"]
Tmog.Positions["INVTYPE_2HWEAPON"] = Tmog.Positions["INVTYPE_WEAPONMAINHAND"]

Tmog.PositionsOutfit = { 1.50, 0.00, -0.20, Tmog.modelDefaultRotation }

Tmog.Factions = {
    [10] = L["Draenei Exiles"],
    [21] = L["Booty Bay"],
    [47] = L["Ironforge"],
    [54] = L["Gnomeregan Exiles"],
    [59] = L["Thorium Brotherhood"],
    [61] = L["Dalaran"],
    [67] = L["Horde"],
    [68] = L["Undercity"],
    [69] = L["Darnassus"],
    [70] = L["Syndicate"],
    [72] = L["Stormwind"],
    [76] = L["Orgrimmar"],
    [81] = L["Thunder Bluff"],
    [87] = L["Bloodsail Buccaneers"],
    [92] = L["Gelkis Clan Centaur"],
    [93] = L["Magram Clan Centaur"],
    [108] = L["Theramore"],
    [169] = L["Steamwheedle Cartel"],
    [269] = L["Silvermoon Remnant"],
    [270] = L["Zandalar Tribe"],
    [349] = L["Ravenholdt"],
    [369] = L["Gadgetzan"],
    [469] = L["Alliance"],
    [470] = L["Ratchet"],
    [471] = L["Wildhammer Clan"],
    [509] = L["The League of Arathor"],
    [510] = L["The Defilers"],
    [529] = L["Argent Dawn"],
    [530] = L["Darkspear Trolls"],
    [576] = L["Timbermaw Hold"],
    [577] = L["Everlook"],
    [589] = L["Wintersaber Trainers"],
    [609] = L["Cenarion Circle"],
    [629] = L["Shatterspear Trolls"],
    [630] = L["Ravasaur Trainers"],
    [709] = L["Battleground Neutral"],
    [729] = L["Frostwolf Clan"],
    [730] = L["Stormpike Guard"],
    [749] = L["Hydraxian Waterlords"],
    [789] = L["Moro'gai"],
    [809] = L["Shen'dralar"],
    [889] = L["Warsong Outriders"],
    [890] = L["Silverwing Sentinels"],
    [891] = L["Alliance Forces"],
    [892] = L["Horde Forces"],
    [893] = L["Revantusk Trolls"],
    [909] = L["Darkmoon Faire"],
    [910] = L["Brood of Nozdormu"],
    [1001] = L["Durotar Labor Union"],
    [1007] = L["Wardens of Time"],
    [1008] = L["Steamwheedle Blood Ring"],
    [1011] = L["Kul Tiras"],
    [1012] = L["Stonemaul Tribe"],
    [1014] = L["Earthen Ring"],
}
