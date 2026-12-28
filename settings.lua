local _, ExpansionUtils = ...
local ICON = ExpansionUtils:GetAddonIcon()
local DEFAULT_WIDTH = 680
local DEFAULT_HEIGHT = 480
local MIN_WIDTH = 580
local MIN_HEIGHT = 300
local settings = nil
local mmbtnCheckbox = nil
local languageCallbacks = {}

function ExpansionUtils:OnLanguage(callback)
	table.insert(languageCallbacks, callback)
end

local function NotifyLanguageCallbacks()
	for _, callback in ipairs(languageCallbacks) do
		callback()
	end
end

local LibCreateMinimapButton = ExpansionUtils.CreateMinimapButton
function ExpansionUtils:CreateMinimapButton(params)
	local translations = {}
	for index, line in ipairs(params.vTT or {}) do
		for column, value in ipairs(line) do
			if type(value) == "string" and string.find(value, "LID_", 1, true) == 1 then
				table.insert(translations, {index, column, value})
			end
		end
	end

	local function Refresh()
		for _, entry in ipairs(translations) do
			params.vTT[entry[1]][entry[2]] = ExpansionUtils:Trans(entry[3])
		end
	end

	Refresh()
	self:OnLanguage(Refresh)
	return LibCreateMinimapButton(self, params)
end

function ExpansionUtils:ToggleSettings()
	if settings == nil then return end
	settings:Toggle()
end

function ExpansionUtils:OpenSettings()
	if settings == nil then return end
	settings:Show()
	settings:Raise()
end

local function GetCollapsed(key)
	if key == nil then return nil end
	if type(EVTAB) ~= "table" then return nil end
	if type(EVTAB["COLLAPSED"]) ~= "table" then return nil end
	return EVTAB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil then return end
	if type(EVTAB) ~= "table" then return end
	if type(EVTAB["COLLAPSED"]) ~= "table" then EVTAB["COLLAPSED"] = {} end
	if collapsed then
		EVTAB["COLLAPSED"][key] = true
	else
		EVTAB["COLLAPSED"][key] = nil
	end
end

local function AddCategory(key, label, navIcon, navSection)
	settings:AddCategory({
		["label"] = label or ("LID_" .. key),
		["key"] = key,
		["search"] = key,
		["level"] = 1,
		["navIcon"] = navIcon,
		["navSection"] = navSection
	})
end

local function AddMinimapCheckbox(label, db, key, name)
	return settings:AddCheckbox({
		["label"] = label,
		["search"] = key,
		["value"] = ExpansionUtils:GV(db, key, true),
		["func"] = function(value)
			ExpansionUtils:SV(db, key, value)
			if value then
				ExpansionUtils:ShowMMBtn(name)
			else
				ExpansionUtils:HideMMBtn(name)
			end
		end
	})
end

ExpansionUtils:InitLanguage({
	["getDB"] = function() return EVTAB end,
	["key"] = "LANGUAGE",
	["onChange"] = NotifyLanguageCallbacks
})

ExpansionUtils:InitAddonDesign({
	["getDB"] = function() return EVTAB end,
	["key"] = "DESIGN",
	["default"] = "modern"
})

function ExpansionUtils:InitSettings()
	EVTAB = EVTAB or {}
	EVTAB["WHATSNEW"] = EVTAB["WHATSNEW"] or {}
	if EVTAB["MMBTN"] == nil then ExpansionUtils:SV(EVTAB, "MMBTN", true) end
	ExpansionUtils:InitLanguage({
		["getDB"] = function() return EVTAB end,
		["key"] = "LANGUAGE",
		["onChange"] = NotifyLanguageCallbacks
	})

	ExpansionUtils:InitAddonDesign({
		["getDB"] = function() return EVTAB end,
		["key"] = "DESIGN",
		["default"] = "modern"
	})

	ExpansionUtils:AddSlash("exut", ExpansionUtils.ToggleSettings)
	ExpansionUtils:AddSlash("expansionutils", ExpansionUtils.ToggleSettings)
	local title = "|T" .. ICON .. ":16:16:0:0|t ExpansionUtils"
	local version = "v" .. (ExpansionUtils:GetVersion() or "")
	local fullTitle = title .. " " .. version
	if ExpansionUtils.CreateUIWhatsNew then
		ExpansionUtils.WhatsNew = ExpansionUtils:CreateUIWhatsNew({
			["name"] = "ExpansionUtilsWhatsNew",
			["title"] = fullTitle,
			["db"] = EVTAB["WHATSNEW"],
			["since"] = "2026-12-28",
			["getSettings"] = function() return settings end
		})
	end

	settings = ExpansionUtils:CreateUIWindow({
		["name"] = "ExpansionUtilsSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, ExpansionUtils:GV(EVTAB, "WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = math.max(MIN_HEIGHT, ExpansionUtils:GV(EVTAB, "WINDOWHEIGHT", DEFAULT_HEIGHT)),
		["minWidth"] = MIN_WIDTH,
		["minHeight"] = MIN_HEIGHT,
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = ExpansionUtils:GetDesign(),
		["onResize"] = function(width, height)
			ExpansionUtils:SV(EVTAB, "WINDOWWIDTH", width)
			ExpansionUtils:SV(EVTAB, "WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = fullTitle
	})

	settings:SuspendLayout()
	settings:AddSearch()
	settings:AddDiscordFooter("https://discord.gg/CSppjSyt8M")

	AddCategory("CHARACTEROVERVIEW", "LID_CHARACTEROVERVIEW", "Interface\\Icons\\INV_Misc_Book_09", "LID_NAV_FEATURES")
	ExpansionUtils.settingsOnlyMaxLevel = settings:AddCheckbox({
		["label"] = "LID_ONLYMAXLEVEL",
		["search"] = "ONLYMAXLEVEL",
		["value"] = ExpansionUtils:IsCharacterOverviewOnlyMaxLevel(),
		["func"] = function(value) ExpansionUtils:SetCharacterOverviewOnlyMaxLevel(value) end
	})

	local fontMin, fontMax = ExpansionUtils:GetCharacterOverviewFontRange()
	ExpansionUtils.settingsFontSize = settings:AddSlider({
		["label"] = "LID_FONTSIZE",
		["search"] = "FONTSIZE",
		["value"] = ExpansionUtils:GetCharacterOverviewFontSize(),
		["min"] = fontMin,
		["max"] = fontMax,
		["step"] = 1,
		["func"] = function(value) ExpansionUtils:SetCharacterOverviewFontSize(value) end
	})

	AddCategory("COLUMNS", "LID_COLUMNS", "Interface\\Icons\\INV_Misc_Note_01", "LID_NAV_FEATURES")
	local columnOrder = settings:AddOrderList({
		["label"] = "LID_COLUMNS",
		["search"] = "COLUMNS",
		["items"] = ExpansionUtils:GetCharacterOverviewColumnTree(),
		["func"] = function() ExpansionUtils:UpdateCharacterOverviewColumns() end
	})

	if ExpansionUtils:HasSystem("GREATVAULT") then
		AddCategory("MINIMAPBUTTONS", "LID_MINIMAPBUTTONS", "Interface\\Icons\\INV_Misc_Map_01", "LID_NAV_INTERFACE")
		AddMinimapCheckbox("LID_SHOWVAULTMMBTN", EVTAB["MMBtnGreatVault"], "MMBTNGREATVAULT", "ExpansionUtilsGreatVault")
	end

	AddCategory("GENERAL", "LID_GENERAL", "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
	local _, mmCb = settings:AddAddonGeneralSettings({
		["getDB"] = function() return EVTAB end,
		["mmBtnName"] = "ExpansionUtils",
		["mmBtnKey"] = "MMBTN",
		["mmBtnDefault"] = true,
		["designAdded"] = "2026-12-28",
		["compAdded"] = "2026-12-28",
		["whatsNew"] = ExpansionUtils.WhatsNew,
		["whatsNewAdded"] = "2026-12-28"
	})
	mmbtnCheckbox = mmCb

	ExpansionUtils:OnLanguage(function()
		columnOrder:Refresh()
		ExpansionUtils:RefreshCharacterOverviewLanguage()
		GameTooltip:Hide()
	end)

	settings:ResumeLayout()
	ExpansionUtils:CreateMinimapButton({
		["name"] = "ExpansionUtils",
		["icon"] = ICON,
		["dbtab"] = EVTAB,
		["addoncompEnabled"] = ExpansionUtils:GV(EVTAB, "ADDONCOMPARTMENT", true),
		["vTT"] = {{title, version}, {"LID_LEFTCLICK", "LID_OPENSETTINGS"}, {"LID_SHIFTLEFTCLICK", "LID_TOGGLECHARACTEROVERVIEW"}, {"LID_RIGHTCLICK", "LID_OPENSETTINGS"}, {"LID_SHIFTRIGHTCLICK", "LID_HIDEMINIMAPBUTTON"}},
		["funcL"] = function() ExpansionUtils:ToggleSettings() end,
		["funcSL"] = function() ExpansionUtils:ToggleCharacterOverview() end,
		["funcR"] = function() ExpansionUtils:ToggleSettings() end,
		["funcSR"] = function()
			ExpansionUtils:SV(EVTAB, "MMBTN", false)
			ExpansionUtils:HideMMBtn("ExpansionUtils")
			if settings and settings.SyncMMBtn then settings:SyncMMBtn("ExpansionUtils", false) end
			if mmbtnCheckbox then mmbtnCheckbox:SetChecked(false) end
			ExpansionUtils:MSG(ExpansionUtils:Trans("LID_MMBTNHIDDEN"))
		end,
		["dbkey"] = "MMBTN"
	})

	if ExpansionUtils.WhatsNew then
		C_Timer.After(2, function()
			if ExpansionUtils.WhatsNew and not InCombatLockdown() then ExpansionUtils.WhatsNew:ShowIfNew() end
		end)
	end
end
