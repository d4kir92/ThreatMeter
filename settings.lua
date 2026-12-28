local _, ThreatMeter = ...
ThreatMeter:SetAddonOutput()
local tmset = nil
local DEFAULT_WIDTH = 680
local MIN_WIDTH = 560
local DEFAULT_HEIGHT = 540
function ThreatMeter:ToggleFrame()
	if self.frame then
		ThreatMeter:SV(TMTAB, "lockedText", not ThreatMeter:GV(TMTAB, "lockedText", true))
		ThreatMeter:ToggleText("ToggleFrame", true)
	else
		C_Timer.After(1, function() ThreatMeter:ToggleFrame() end)
	end
end

function ThreatMeter:SetPosition(x, y)
	if self.frame then
		self.frame:SetPoint("CENTER", UIParent, "CENTER", x, y)
	else
		C_Timer.After(1, function() ThreatMeter:SetPosition(x, y) end)
	end
end

function ThreatMeter:SetTextScale(val)
	if self.frame == nil then return end
	if val and type(val) == "number" then
		self.textScale = val
		if self.header and self.header.title then self:SetFontStringScale(self.header.title, val) end
		for _, row in ipairs(self.rows or {}) do
			self:SetFontStringScale(row.name, val)
			self:SetFontStringScale(row.value, val)
		end
	end
end

function ThreatMeter:ApplyDamageMeterEnabled()
	if self.UpdateThreatLogic then self:UpdateThreatLogic() end
end

function ThreatMeter:ApplyLegacyEnabled()
	if self.UpdateLegacyThreatLogic then self:UpdateLegacyThreatLogic() end
end

function ThreatMeter:ToggleSettings()
	if tmset == nil then return end
	tmset:Toggle()
end

local function GetCollapsed(key)
	if key == nil then return nil end
	if type(TMTAB) ~= "table" then return nil end
	if type(TMTAB["COLLAPSED"]) ~= "table" then return nil end
	return TMTAB["COLLAPSED"][key]
end

local function SetCollapsed(key, collapsed)
	if key == nil then return end
	if type(TMTAB) ~= "table" then return end
	if type(TMTAB["COLLAPSED"]) ~= "table" then TMTAB["COLLAPSED"] = {} end
	if collapsed then
		TMTAB["COLLAPSED"][key] = true
	else
		TMTAB["COLLAPSED"][key] = nil
	end
end

local function GetConfig(key, default)
	local value = ThreatMeter:GV(TMTAB, key, default)
	ThreatMeter:SV(TMTAB, key, value)
	return value
end

local function AddCategory(key, level, navIcon, navSection)
	return tmset:AddCategory({
		["label"] = "LID_" .. key,
		["key"] = key,
		["search"] = key,
		["level"] = level or 1,
		["navIcon"] = navIcon,
		["navSection"] = navSection
	})
end

local function AddCheckbox(key, default, func)
	return tmset:AddCheckbox({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["func"] = function(value)
			ThreatMeter:SV(TMTAB, key, value)
			if func then func(value) end
		end
	})
end

local function AddSlider(key, default, min, max, step, decimals, func)
	return tmset:AddSlider({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["min"] = min,
		["max"] = max,
		["step"] = step,
		["decimals"] = decimals,
		["func"] = function(value)
			ThreatMeter:SV(TMTAB, key, value)
			if func then func(value) end
		end
	})
end

local function AddDropdown(key, default, choices, func)
	return tmset:AddDropdown({
		["label"] = "LID_" .. key,
		["search"] = key,
		["value"] = GetConfig(key, default),
		["choices"] = choices,
		["func"] = function(value)
			ThreatMeter:SV(TMTAB, key, value)
			if func then func(value) end
		end
	})
end

local function ShowWhatsNewSafe()
	if InCombatLockdown() then
		ThreatMeter:After(3, ShowWhatsNewSafe, "WhatsNewCombat")
		return
	end

	if ThreatMeter.WhatsNew then ThreatMeter.WhatsNew:ShowIfNew() end
end

function ThreatMeter:InitSettings()
	tmset = ThreatMeter:CreateUIWindow({
		["name"] = "ThreatMeterSettings",
		["pTab"] = {"CENTER"},
		["width"] = math.max(MIN_WIDTH, GetConfig("WINDOWWIDTH", DEFAULT_WIDTH)),
		["height"] = GetConfig("WINDOWHEIGHT", DEFAULT_HEIGHT),
		["minWidth"] = MIN_WIDTH,
		["minHeight"] = 300,
		["navigation"] = "pages",
		["navWidth"] = 192,
		["design"] = ThreatMeter:GetDesign(),
		["onResize"] = function(width, height)
			ThreatMeter:SV(TMTAB, "WINDOWWIDTH", width)
			ThreatMeter:SV(TMTAB, "WINDOWHEIGHT", height)
		end,
		["getCollapsed"] = function(key) return GetCollapsed(key) end,
		["setCollapsed"] = function(key, collapsed) SetCollapsed(key, collapsed) end,
		["title"] = format("|T%s:16:16:0:0|t ThreatMeter v%s", ThreatMeter:GetAddonIcon(), ThreatMeter:GetVersion())
	})

	TMTAB["WHATSNEW"] = TMTAB["WHATSNEW"] or {}
	ThreatMeter.WhatsNew = ThreatMeter:CreateUIWhatsNew({
		["name"] = "ThreatMeterWhatsNew",
		["title"] = format("|T%s:16:16:0:0|t ThreatMeter v%s", ThreatMeter:GetAddonIcon(), ThreatMeter:GetVersion()),
		["db"] = TMTAB["WHATSNEW"],
		["since"] = "2026-12-28",
		["getSettings"] = function() return tmset end
	})

	tmset:SuspendLayout()
	tmset:AddSearch()
	tmset:AddDiscordFooter("https://discord.gg/ubr6xnWyvS")
	AddCategory("DAMAGEMETERTHREAT", 1, "Interface\\Icons\\Ability_Warrior_Revenge", "LID_NAV_COMBAT")
	local showDM = AddCheckbox("SHOWDAMAGEMETERTHREAT", true, function()
		ThreatMeter:ApplyDamageMeterEnabled()
		tmset:UpdateDependencies()
	end)

	local function IsDMEnabled()
		return ThreatMeter:GV(TMTAB, "SHOWDAMAGEMETERTHREAT", true) == true
	end

	local dmDisplay = AddDropdown("DMDISPLAYVALUE", "value_relative", {
		{
			value = "none",
			label = "LID_DISPLAYNONE"
		},
		{
			value = "value",
			label = "LID_DISPLAYTHREATVALUE"
		},
		{
			value = "relative",
			label = "LID_DISPLAYTANKPERCENT"
		},
		{
			value = "pull",
			label = "LID_DISPLAYPULLPERCENT"
		},
		{
			value = "value_relative",
			label = "LID_DISPLAYVALUETANKPERCENT"
		},
		{
			value = "value_pull",
			label = "LID_DISPLAYVALUEPULLPERCENT"
		}
	}, function() ThreatMeter:ApplyDamageMeterEnabled() end)

	local dmPets = AddCheckbox("DMPETS", false, function() ThreatMeter:ApplyDamageMeterEnabled() end)
	local dmPullBar = AddCheckbox("DMPULLBAR", false, function() ThreatMeter:ApplyDamageMeterEnabled() end)
	for _, widget in ipairs({dmDisplay, dmPets, dmPullBar}) do
		tmset:AddRequirement(widget, showDM)
		tmset:AddDependency(widget, IsDMEnabled)
	end

	AddCategory("LEGACYTHREAT", 1, "Interface\\Icons\\Ability_Warrior_Sunder", "LID_NAV_COMBAT")
	local showLegacy = AddCheckbox("SHOWLEGACYTHREAT", false, function()
		ThreatMeter:ApplyLegacyEnabled()
		tmset:UpdateDependencies()
	end)

	local function IsLegacyEnabled()
		return ThreatMeter:GV(TMTAB, "SHOWLEGACYTHREAT", false) == true
	end

	local legacyOutside = AddCheckbox("LEGACYSHOWOUTSIDE", true, function() ThreatMeter:ApplyLegacyEnabled() end)
	local legacyHighest = AddCheckbox("LEGACYSHOWHIGHESTTHREAT", true)
	AddCategory("LEGACYWINDOW", 2)
	local legacyLocked = AddCheckbox("LEGACYLOCKED", false, function() ThreatMeter:ApplyLegacyLock() end)
	local legacyScale = AddSlider("LEGACYSCALE", 1, 0.4, 2, 0.1, 1, function(value) ThreatMeter:SetLegacyScale(value) end)
	local legacyBar = AddCheckbox("LEGACYDISPLAYBAR", true)
	for _, widget in ipairs({legacyOutside, legacyHighest, legacyLocked, legacyScale, legacyBar}) do
		tmset:AddRequirement(widget, showLegacy)
		tmset:AddDependency(widget, IsLegacyEnabled)
	end

	AddCategory("GENERAL", 1, "Interface\\Icons\\Trade_Engineering", "LID_NAV_ADDON")
	tmset:AddAddonGeneralSettings({
		["getDB"] = function() return TMTAB end,
		["designAdded"] = "2026-12-28",
		["mmBtnName"] = "ThreatMeter",
		["mmBtnKey"] = "MMBTN",
		["mmBtnDefault"] = ThreatMeter:GetWoWBuild() ~= "RETAIL",
		["compKey"] = "ADDONCOMPARTMENT",
		["compAdded"] = "2026-12-28",
		["whatsNew"] = ThreatMeter.WhatsNew,
		["whatsNewAdded"] = "2026-12-28"
	})

	tmset:UpdateDependencies()
	tmset:ResumeLayout()
	ThreatMeter:After(2, ShowWhatsNewSafe, "WhatsNew")
end

local eventFrame = CreateFrame("FRAME")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event, ...)
	if event == "PLAYER_LOGIN" then
		TMTAB = TMTAB or {}
		local meterWindowVersion = ThreatMeter:GV(TMTAB, "METERWINDOWVERSION", 0)
		if meterWindowVersion < 5 then
			TMTAB["DISPLAYBAR"] = true
			TMTAB["lockedText"] = false
			if TMTAB["SHOWDAMAGEMETERTHREAT"] == nil then TMTAB["SHOWDAMAGEMETERTHREAT"] = true end
			if TMTAB["SHOWLEGACYTHREAT"] == nil then TMTAB["SHOWLEGACYTHREAT"] = false end
			if TMTAB["LEGACYDISPLAYBAR"] == nil then TMTAB["LEGACYDISPLAYBAR"] = true end
			if TMTAB["LEGACYSHOWOUTSIDE"] == nil then TMTAB["LEGACYSHOWOUTSIDE"] = true end
			if TMTAB["LEGACYSHOWHIGHESTTHREAT"] == nil then TMTAB["LEGACYSHOWHIGHESTTHREAT"] = true end
			if TMTAB["LEGACYLOCKED"] == nil then TMTAB["LEGACYLOCKED"] = false end
			if TMTAB["DMSTYLE"] == nil then TMTAB["DMSTYLE"] = 0 end
			if TMTAB["DMNUMBERS"] == nil then TMTAB["DMNUMBERS"] = 1 end
			if TMTAB["DMBARHEIGHT"] == nil then TMTAB["DMBARHEIGHT"] = 25 end
			if TMTAB["DMPADDING"] == nil then TMTAB["DMPADDING"] = 4 end
			if TMTAB["DMTRANSPARENCY"] == nil then TMTAB["DMTRANSPARENCY"] = 100 end
			if meterWindowVersion < 5 then TMTAB["DAMAGEBACKGROUNDALPHA"] = 50 end
			if TMTAB["DMTEXTSIZE"] == nil then TMTAB["DMTEXTSIZE"] = math.floor(ThreatMeter:GV(TMTAB, "TEXTSCALE", 1) * 100 + 0.5) end
			if TMTAB["DMVISIBILITY"] == nil then TMTAB["DMVISIBILITY"] = TMTAB["SHOWTEXTOUTSIDEOFCOMBAT"] == false and 1 or 0 end
			if TMTAB["DMSHOWSPECICON"] == nil then TMTAB["DMSHOWSPECICON"] = true end
			if TMTAB["DMSHOWCLASSCOLOR"] == nil then TMTAB["DMSHOWCLASSCOLOR"] = true end
			TMTAB["METERWINDOWVERSION"] = 5
		end

		if ThreatMeter:GV(TMTAB, "METERWINDOWVERSION", 0) < 6 then
			if TMTAB["DMDISPLAYVALUE"] == nil then TMTAB["DMDISPLAYVALUE"] = TMTAB["DMNUMBERS"] == 0 and "value" or "value_relative" end
			if TMTAB["DMNUMBERS"] == 0 then TMTAB["DMNUMBERS"] = 1 end
			if TMTAB["DMPETS"] == nil then TMTAB["DMPETS"] = false end
			if TMTAB["DMPULLBAR"] == nil then TMTAB["DMPULLBAR"] = false end
			TMTAB["METERWINDOWVERSION"] = 6
		end

		ThreatMeter:SetVersion()
		ThreatMeter:InitLanguage({
			["getDB"] = function() return TMTAB end,
			["key"] = "LANGUAGE"
		})

		ThreatMeter:InitAddonDesign({
			["getDB"] = function() return TMTAB end,
			["key"] = "DESIGN",
			["default"] = "modern"
		})

		ThreatMeter:InitSettings()
		ThreatMeter:CreateMainFrame()
		ThreatMeter:CreateLegacyFrame()
		ThreatMeter:AddSlash("threatmeter", ThreatMeter.ToggleSettings)
		ThreatMeter:CreateMinimapButton({
			["name"] = "ThreatMeter",
			["icon"] = ThreatMeter:GetAddonIcon(),
			["var"] = nil,
			["dbtab"] = TMTAB,
			["vTT"] = {{format("|T%s:16:16:0:0|t ThreatMeter", ThreatMeter:GetAddonIcon()),"v" .. ThreatMeter:GetVersion()}, {ThreatMeter:Trans("LID_LEFTCLICK"), ThreatMeter:Trans("LID_UNLOCKLOCKTEXT")}, {ThreatMeter:Trans("LID_RIGHTCLICK"), ThreatMeter:Trans("LID_OPENSETTINGS")}, {ThreatMeter:Trans("LID_SHIFTRIGHTCLICK"), ThreatMeter:Trans("LID_HIDEMINIMAPBUTTON")}},
			["funcL"] = function() ThreatMeter:ToggleFrame() end,
			["funcR"] = function() ThreatMeter:ToggleSettings() end,
			["funcSR"] = function()
				ThreatMeter:SV(TMTAB, "MMBTN", false)
				ThreatMeter:MSG(ThreatMeter:Trans("LID_MINIMAPBUTTONISNOWHIDDEN"))
				ThreatMeter:HideMMBtn("ThreatMeter")
			end,
			["dbkey"] = "MMBTN",
			["addoncompEnabled"] = ThreatMeter:GV(TMTAB, "ADDONCOMPARTMENT", true)
		})

		ThreatMeter:SetTextScale(ThreatMeter:GV(TMTAB, "DMTEXTSIZE", 100) / 100)
		ThreatMeter:SetLegacyScale(ThreatMeter:GV(TMTAB, "LEGACYSCALE", 1))
	end
end)
