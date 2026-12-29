local _, ThreatMeter = ...

local defaults = {
	DMSTYLE = 0, DMNUMBERS = 1, TMFrameWidth = 400, TMFrameHeight = 200,
	DMBARHEIGHT = 25, DMPADDING = 4, DMTRANSPARENCY = 100,
	DAMAGEBACKGROUNDALPHA = 50, DMTEXTSIZE = 100, DMVISIBILITY = 0,
	DMSHOWSPECICON = true, DMSHOWCLASSCOLOR = true
}
local editSettingKeys = {"DMSTYLE", "DMNUMBERS", "TMFrameWidth", "TMFrameHeight", "DMBARHEIGHT", "DMPADDING", "DMTRANSPARENCY", "DAMAGEBACKGROUNDALPHA", "DMTEXTSIZE", "DMVISIBILITY", "DMSHOWSPECICON", "DMSHOWCLASSCOLOR"}

local function GlobalText(key, fallback)
	return _G[key] or fallback
end

local function ApplyEditSetting(key, value)
	ThreatMeter:SV(TMTAB, key, value)
	if not ThreatMeter.frame then return end
	if key == "TMFrameWidth" then
		ThreatMeter.frame:SetWidth(value)
	elseif key == "TMFrameHeight" then
		ThreatMeter.frame:SetHeight(value)
	elseif key == "DMTRANSPARENCY" then
		ThreatMeter.frame:SetAlpha(value / 100)
	elseif key == "DAMAGEBACKGROUNDALPHA" and ThreatMeter.background then
		ThreatMeter.background:SetAlpha(value / 100)
	elseif key == "DMTEXTSIZE" then
		ThreatMeter:SetTextScale(value / 100)
	end
	ThreatMeter:RefreshThreatLayout()
	ThreatMeter:UpdateThreatLogic()
end

local function CreateLabel(panel, text, y)
	local label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
	label:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, y)
	label:SetSize(125, 30)
	label:SetJustifyH("LEFT")
	label:SetText(text)
	return label
end

local function CreateDropdown(panel, label, key, options, y)
	local text = CreateLabel(panel, label, y)
	local dropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
	dropdown:SetPoint("LEFT", text, "RIGHT", 5, 0)
	dropdown:SetSize(265, 30)
	dropdown:SetupMenu(function(_, rootDescription)
		for _, option in ipairs(options) do
			rootDescription:CreateRadio(option.text, function(value)
				return ThreatMeter:GV(TMTAB, key, defaults[key]) == value
			end, function(value)
				ApplyEditSetting(key, value)
				panel.RevertChanges:SetEnabled(true)
			end, option.value)
		end
	end)
	dropdown.Refresh = function(control) control:GenerateMenu() end
	panel.Controls[#panel.Controls + 1] = dropdown
end

local function CreateSlider(panel, label, key, minimum, maximum, step, y, formatter, minimumText, maximumText)
	local text = CreateLabel(panel, label, y)
	local slider = CreateFrame("Frame", nil, panel, "MinimalSliderWithSteppersTemplate")
	slider:SetPoint("LEFT", text, "RIGHT", 5, 0)
	slider:SetSize(265, 32)
	local formatters = {[MinimalSliderWithSteppersMixin.Label.Right] = CreateMinimalSliderFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter)}
	slider:Init(ThreatMeter:GV(TMTAB, key, defaults[key]), minimum, maximum, (maximum - minimum) / step, formatters)
	if minimumText then slider.MinText:SetText(minimumText) slider.MinText:Show() else slider.MinText:Hide() end
	if maximumText then slider.MaxText:SetText(maximumText) slider.MaxText:Show() else slider.MaxText:Hide() end
	slider.cbrHandles = EventUtil.CreateCallbackHandleContainer()
	slider.cbrHandles:RegisterCallback(slider, MinimalSliderWithSteppersMixin.Event.OnValueChanged, function(control, value)
		if control.refreshing then return end
		ApplyEditSetting(key, math.floor(value / step + 0.5) * step)
		panel.RevertChanges:SetEnabled(true)
	end, slider)
	slider.Refresh = function(control)
		control.refreshing = true
		control:SetValue(ThreatMeter:GV(TMTAB, key, defaults[key]))
		control.refreshing = nil
	end
	panel.Controls[#panel.Controls + 1] = slider
end

local function CreateCheckbox(panel, label, key, y)
	local button = CreateFrame("CheckButton", nil, panel)
	button:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, y)
	button:SetSize(32, 32)
	button:SetNormalTexture("Interface\\Buttons\\UI-CheckBox-Up")
	button:SetPushedTexture("Interface\\Buttons\\UI-CheckBox-Down")
	button:SetHighlightTexture("Interface\\Buttons\\UI-CheckBox-Highlight", "ADD")
	button:SetCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check")
	button:SetDisabledCheckedTexture("Interface\\Buttons\\UI-CheckBox-Check-Disabled")
	button.Label = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightMedium")
	button.Label:SetPoint("LEFT", button, "RIGHT", 5, 0)
	button.Label:SetText(label)
	button:SetScript("OnClick", function(control)
		ApplyEditSetting(key, control:GetChecked() == true)
		panel.RevertChanges:SetEnabled(true)
	end)
	button.Refresh = function(control) control:SetChecked(ThreatMeter:GV(TMTAB, key, defaults[key])) end
	panel.Controls[#panel.Controls + 1] = button
end

local function CreateEditModeOptions(owner)
	if ThreatMeter.editModeOptions then return ThreatMeter.editModeOptions end
	local panel = CreateFrame("Frame", "ThreatMeterEditModeOptions", UIParent, "ResizeLayoutFrame")
	panel:SetSize(450, 690)
	panel:SetPoint("RIGHT", UIParent, "RIGHT", -80, 0)
	panel:SetFrameStrata("DIALOG")
	panel:SetFrameLevel(200)
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:SetMovable(true)
	panel:SetDontSavePosition(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", panel.StartMoving)
	panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
	panel.Border = CreateFrame("Frame", nil, panel, "DialogBorderTranslucentTemplate")
	panel.Title = panel:CreateFontString(nil, nil, "GameFontHighlightLarge")
	panel.Title:SetPoint("TOP", 0, -15)
	panel.Title:SetText("Threat")
	panel.Close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	panel.Close:SetPoint("TOPRIGHT")
	panel.Close:SetScript("OnClick", function() panel:Hide() end)
	panel.Controls = {}
	CreateDropdown(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE", "Style"), "DMSTYLE", {
		{value = 0, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE_DEFAULT", "Default")},
		{value = 1, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE_BORDERED", "Bordered")},
		{value = 2, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_STYLE_THIN", "Thin")}
	}, -48)
	CreateDropdown(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS", "Numbers"), "DMNUMBERS", {
		{value = 0, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS_MINIMAL", "Minimal")},
		{value = 1, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS_COMPACT", "Compact")},
		{value = 2, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_NUMBERS_COMPLETE", "Complete")}
	}, -91)
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_FRAME_WIDTH", "Frame Width"), "TMFrameWidth", 200, 600, 1, -134, function() return "" end, NARROW or "Narrow", WIDE or "Wide")
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_FRAME_HEIGHT", "Frame Height"), "TMFrameHeight", 120, 400, 1, -177, function() return "" end, SHORT or "Short", TALL or "Tall")
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_BAR_HEIGHT", "Bar Height"), "DMBARHEIGHT", 15, 40, 1, -220, function() return "" end, SHORT or "Short", TALL or "Tall")
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_PADDING", "Padding"), "DMPADDING", 2, 10, 1, -263, function(value) return tostring(math.floor(value + 0.5)) end)
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_TRANSPARENCY", "Transparency"), "DMTRANSPARENCY", 50, 100, 1, -306, function(value) return format("%d%%", value) end)
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_BACKGROUND", "Background"), "DAMAGEBACKGROUNDALPHA", 0, 100, 1, -349, function(value) return format("%d%%", value) end)
	CreateSlider(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_TEXT_SIZE", "Text Size"), "DMTEXTSIZE", 50, 150, 10, -392, function(value) return format("%d%%", value) end)
	CreateDropdown(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY", "Visibility"), "DMVISIBILITY", {
		{value = 0, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_ALWAYS", "Always Visible")},
		{value = 1, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_IN_COMBAT", "In Combat")},
		{value = 2, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_HIDDEN", "Hidden")},
		{value = 3, text = GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_VISIBILITY_IN_GROUP", "In Group")}
	}, -435)
	CreateCheckbox(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_SHOW_SPEC_ICON", "Show Spec Icon"), "DMSHOWSPECICON", -478)
	CreateCheckbox(panel, GlobalText("HUD_EDIT_MODE_SETTING_DAMAGE_METER_SHOW_CLASS_COLOR", "Show Class Color"), "DMSHOWCLASSCOLOR", -518)
	panel.RevertChanges = CreateFrame("Button", nil, panel, "EditModeSystemSettingsDialogButtonTemplate")
	panel.RevertChanges:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 24, 22)
	panel.RevertChanges:SetSize(190, 22)
	panel.RevertChanges:SetText(_G.HUD_EDIT_MODE_REVERT_CHANGES or "Revert Changes")
	panel.RevertChanges:SetEnabled(false)
	panel.RevertChanges:SetScript("OnClick", function(control)
		for _, key in ipairs(editSettingKeys) do ApplyEditSetting(key, panel.OriginalSettings[key]) end
		for _, setting in ipairs(panel.Controls) do setting:Refresh() end
		control:SetEnabled(false)
	end)
	panel.Reset = CreateFrame("Button", nil, panel, "EditModeSystemSettingsDialogExtraButtonTemplate")
	panel.Reset:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -24, 22)
	panel.Reset:SetSize(190, 22)
	panel.Reset:SetText(_G.HUD_EDIT_MODE_RESET_POSITION or RESET_POSITION or "Reset Position")
	panel.Reset:SetScript("OnClick", function()
		owner:ClearAllPoints()
		owner:SetPoint("CENTER", UIParent, "CENTER", 0, 200)
		ThreatMeter:SaveThreatWindowPosition()
	end)
	panel:SetScript("OnShow", function()
		panel.OriginalSettings = {}
		for _, key in ipairs(editSettingKeys) do panel.OriginalSettings[key] = ThreatMeter:GV(TMTAB, key, defaults[key]) end
		for _, setting in ipairs(panel.Controls) do setting:Refresh() end
		panel.RevertChanges:SetEnabled(false)
	end)
	panel:SetScript("OnHide", function()
		if ThreatMeter.editModeActive and owner.Selection then owner:HighlightSystem() end
	end)
	panel:Hide()
	ThreatMeter.editModeOptions = panel
	return panel
end

function ThreatMeter:SetDamageMeterEditModeActive(active)
	self.editModeActive = active == true
	if not self.frame or not self.frame.Selection then return end
	if self.editModeActive then
		if TMTAB["DAMAGEMETERCOLLAPSED"] == true then
			self.editModeWasCollapsed = true
			TMTAB["DAMAGEMETERCOLLAPSED"] = false
			self:ApplyDamageMeterCollapsed()
		end
		self.frame:Show()
		self.frame:SetResizable(true)
		if self.resizeGrip then
			self.resizeGrip:SetAlpha(1)
			self.resizeGrip:EnableMouse(true)
		end
		self.frame:HighlightSystem()
	else
		if self.editModeOptions then self.editModeOptions:Hide() end
		self.frame:ClearHighlight()
		self.frame:StopMovingOrSizing()
		if self.editModeWasCollapsed then
			self.editModeWasCollapsed = nil
			TMTAB["DAMAGEMETERCOLLAPSED"] = true
			self:ApplyDamageMeterCollapsed()
		end
		self:ToggleText("EditModeExit", false)
		self:UpdateThreatLogic()
	end
end

local SNAP_RANGE = 8

local function GetScaledRect(frame)
	local left, bottom, width, height = frame:GetRect()
	if not left then return nil end
	local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return left * scale, (left + width) * scale, bottom * scale, (bottom + height) * scale
end

local function FindDamageMeterSnap(frame, sizing)
	local myLeft, myRight, myBottom, myTop = GetScaledRect(frame)
	if not myLeft then return nil end
	local bestX, bestY
	for i = 1, 10 do
		local target = _G["DamageMeterSessionWindow" .. i]
		if target and target ~= frame and target:IsVisible() then
			local left, right, bottom, top = GetScaledRect(target)
			if left then
				if myTop >= bottom - SNAP_RANGE and myBottom <= top + SNAP_RANGE then
					for _, pair in ipairs(sizing and {{myRight, left}, {myRight, right}} or {{myLeft, right}, {myRight, left}, {myLeft, left}, {myRight, right}}) do
						local delta = pair[2] - pair[1]
						if math.abs(delta) <= SNAP_RANGE and (not bestX or math.abs(delta) < math.abs(bestX.delta)) then bestX = {delta = delta, line = pair[2]} end
					end
				end
				if myRight >= left - SNAP_RANGE and myLeft <= right + SNAP_RANGE then
					for _, pair in ipairs(sizing and {{myBottom, top}, {myBottom, bottom}} or {{myTop, bottom}, {myBottom, top}, {myTop, top}, {myBottom, bottom}}) do
						local delta = pair[2] - pair[1]
						if math.abs(delta) <= SNAP_RANGE and (not bestY or math.abs(delta) < math.abs(bestY.delta)) then bestY = {delta = delta, line = pair[2]} end
					end
				end
			end
		end
	end
	return bestX, bestY
end

local function GetSnapLines()
	if ThreatMeter.snapLines then return ThreatMeter.snapLines end
	local holder = CreateFrame("Frame", nil, UIParent)
	holder:SetFrameStrata("DIALOG")
	holder:SetAllPoints(UIParent)
	holder.vertical = holder:CreateTexture(nil, "OVERLAY")
	holder.vertical:SetColorTexture(1, 0, 0, 0.9)
	holder.vertical:SetWidth(2)
	holder.horizontal = holder:CreateTexture(nil, "OVERLAY")
	holder.horizontal:SetColorTexture(1, 0, 0, 0.9)
	holder.horizontal:SetHeight(2)
	holder:Hide()
	ThreatMeter.snapLines = holder
	return holder
end

local function UpdateSnapLines(frame, sizing)
	local lines = GetSnapLines()
	local snapX, snapY = FindDamageMeterSnap(frame, sizing)
	lines.vertical:SetShown(snapX ~= nil)
	lines.horizontal:SetShown(snapY ~= nil)
	if snapX then
		lines.vertical:ClearAllPoints()
		lines.vertical:SetPoint("TOP", UIParent, "TOPLEFT", snapX.line, 0)
		lines.vertical:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", snapX.line, 0)
	end
	if snapY then
		lines.horizontal:ClearAllPoints()
		lines.horizontal:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, snapY.line)
		lines.horizontal:SetPoint("RIGHT", UIParent, "BOTTOMRIGHT", 0, snapY.line)
	end
end

function ThreatMeter:StartThreatResizeSnap()
	if not self.editModeActive or not self.frame or not EditModeManagerFrame or not EditModeManagerFrame.IsSnapEnabled or not EditModeManagerFrame:IsSnapEnabled() then return end
	local frame = self.frame
	local lines = GetSnapLines()
	lines:SetScript("OnUpdate", function() UpdateSnapLines(frame, true) end)
	lines:Show()
	self.resizeSnapActive = true
end

function ThreatMeter:StopThreatResizeSnap()
	if not self.resizeSnapActive then return end
	self.resizeSnapActive = nil
	local lines = GetSnapLines()
	lines:SetScript("OnUpdate", nil)
	lines:Hide()
	local frame = self.frame
	if not frame or not self.editModeActive or not EditModeManagerFrame or not EditModeManagerFrame.IsSnapEnabled or not EditModeManagerFrame:IsSnapEnabled() then return end
	local snapX, snapY = FindDamageMeterSnap(frame, true)
	local left, top = frame:GetLeft(), frame:GetTop()
	if not (snapX or snapY) or not left or not top then return end
	local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local width, height = frame:GetSize()
	if snapX then width = width + snapX.delta / scale end
	if snapY then height = height - snapY.delta / scale end
	if type(frame.GetResizeBounds) == "function" then
		local minW, minH, maxW, maxH = frame:GetResizeBounds()
		if minW and minW > 0 then width = math.max(width, minW) end
		if minH and minH > 0 then height = math.max(height, minH) end
		if maxW and maxW > 0 then width = math.min(width, maxW) end
		if maxH and maxH > 0 then height = math.min(height, maxH) end
	end
	frame:ClearAllPoints()
	frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	frame:SetSize(width, height)
	self:SaveThreatWindowPosition()
end

function ThreatMeter:SetupDamageMeterEditMode()
	if not self.frame or self.frame.Selection or not EditModeSystemSelectionMixin then return end
	local frame = self.frame
	frame.Selection = CreateFrame("Frame", nil, frame, "EditModeSystemSelectionTemplate")
	frame.Selection:SetAllPoints()
	frame.Selection:SetFrameLevel(frame:GetFrameLevel() + 100)
	frame.Selection:SetSystem(frame)
	frame.Selection:Hide()
	frame.GetSystemName = function() return "Threat" end
	frame.HighlightSystem = function(system)
		system.Selection:ShowHighlighted()
		if system.Selection.Label then system.Selection.Label:Hide() end
		system.isSelected = false
	end
	frame.SelectSystem = function(system)
		system.Selection:ShowSelected()
		if system.Selection.Label then system.Selection.Label:Hide() end
		system.isSelected = true
		CreateEditModeOptions(system):Show()
	end
	frame.ClearHighlight = function(system) system.Selection:Hide() system.isSelected = false end
	for _, name in ipairs({"GetFrameMagneticEligibility", "IsFrameAnchoredToMe", "HasValidSelectionRect", "IsVerticallyAlignedWithFrame", "IsHorizontallyAlignedWithFrame", "IsToTheLeftOfFrame", "IsToTheRightOfFrame", "IsAboveFrame", "IsBelowFrame", "GetScaledSelectionCenter", "GetScaledCenter", "GetScaledSelectionSides", "GetLeftOffset", "GetRightOffset", "GetTopOffset", "GetBottomOffset", "GetSelectionOffset", "GetCombinedSelectionOffset", "GetCombinedCenterOffset", "GetSnapOffsets", "SnapToFrame"}) do
		if frame[name] == nil and EditModeSystemMixin[name] then frame[name] = EditModeSystemMixin[name] end
	end
	frame.OnDragStart = function(system)
		if not ThreatMeter.editModeActive or not system.isSelected then return end
		system:StartMoving()
		system.isDragging = true
		if EditModeManagerFrame and EditModeManagerFrame.SetSnapPreviewFrame then EditModeManagerFrame:SetSnapPreviewFrame(system) end
		if EditModeManagerFrame and EditModeManagerFrame.IsSnapEnabled and EditModeManagerFrame:IsSnapEnabled() then
			local lines = GetSnapLines()
			lines:SetScript("OnUpdate", function() UpdateSnapLines(system) end)
			lines:Show()
		end
	end
	frame.OnDragStop = function(system)
		if not ThreatMeter.editModeActive then return end
		if EditModeManagerFrame and EditModeManagerFrame.ClearSnapPreviewFrame then EditModeManagerFrame:ClearSnapPreviewFrame() end
		system:StopMovingOrSizing()
		system.isDragging = false
		local lines = GetSnapLines()
		lines:SetScript("OnUpdate", nil)
		lines:Hide()
		if EditModeManagerFrame and EditModeManagerFrame.IsSnapEnabled and EditModeManagerFrame:IsSnapEnabled() and EditModeMagnetismManager then
			local snapX, snapY = FindDamageMeterSnap(system)
			if not snapX and not snapY then EditModeMagnetismManager:ApplyMagnetism(system) end
			local left, top = system:GetLeft(), system:GetTop()
			if left and top then
				local scale = system:GetEffectiveScale() / UIParent:GetEffectiveScale()
				if snapX then left = left + snapX.delta / scale end
				if snapY then top = top + snapY.delta / scale end
				system:ClearAllPoints()
				system:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
			end
		end
		ThreatMeter:SaveThreatWindowPosition()
	end
	frame.Selection:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then frame:SelectSystem() end end)
	if EventRegistry and not self.editModeCallbacksRegistered then
		EventRegistry:RegisterCallback("EditMode.Enter", function() ThreatMeter:SetDamageMeterEditModeActive(true) end, self)
		EventRegistry:RegisterCallback("EditMode.Exit", function() ThreatMeter:SetDamageMeterEditModeActive(false) end, self)
		self.editModeCallbacksRegistered = true
	end
end

function ThreatMeter:CanOpenDamageMeterEditMode()
	if InCombatLockdown() or not EditModeManagerFrame then return false end
	if type(EditModeManagerFrame.CanEnterEditMode) == "function" then return EditModeManagerFrame:CanEnterEditMode() == true end
	return true
end

function ThreatMeter:DetachEditModeSecureButton(targetButton)
	local overlay = self.editModeSecureButton
	if not overlay then return end
	if targetButton ~= nil and overlay.targetButton ~= targetButton then return end
	if overlay.targetButton and overlay.targetButton.highlight then overlay.targetButton.highlight:Hide() end
	overlay.targetButton = nil
	overlay.owningMenu = nil
	if InCombatLockdown() then
		if self.SafeExec then
			self:SafeExec(function()
				if overlay.targetButton == nil then
					overlay:ClearAllPoints()
					overlay:Hide()
				end
			end, "ThreatMeterDetachEditModeSecureButton")
		end
		return
	end
	overlay:ClearAllPoints()
	overlay:Hide()
end

function ThreatMeter:GetEditModeSecureButton()
	if self.editModeSecureButton then return self.editModeSecureButton end
	if InCombatLockdown() or not EditModeManagerFrame then return nil end
	local overlay = CreateFrame("Button", "ThreatMeterEditModeSecureButton", UIParent, "SecureActionButtonTemplate")
	overlay:Hide()
	overlay:RegisterForClicks("LeftButtonUp")
	overlay:SetAttribute("useOnKeyDown", false)
	overlay:SetAttribute("type", "macro")
	overlay:SetAttribute("macrotext", "/editmode")
	overlay:RegisterEvent("PLAYER_REGEN_DISABLED")
	overlay:SetScript("OnEvent", function() ThreatMeter:DetachEditModeSecureButton() end)
	overlay:SetScript("OnEnter", function(btn)
		local target = btn.targetButton
		if target and target.highlight then
			target.highlight:Show()
			target.highlight:SetAlpha(1)
		end
	end)
	overlay:SetScript("OnLeave", function(btn)
		local target = btn.targetButton
		if target and target.highlight then target.highlight:Hide() end
	end)
	overlay:SetScript("PostClick", function(btn)
		local menu = btn.owningMenu
		if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION) end
		ThreatMeter:DetachEditModeSecureButton()
		if menu and type(menu.Close) == "function" then
			menu:Close()
		elseif ThreatMeter.damageMeterMenu and ThreatMeter.damageMeterMenu:IsShown() then
			ThreatMeter.damageMeterMenu:Hide()
		end
	end)
	self.editModeSecureButton = overlay
	return overlay
end

function ThreatMeter:AttachEditModeSecureButton(targetButton, owningMenu)
	if not targetButton or not self:CanOpenDamageMeterEditMode() then return nil end
	local overlay = self:GetEditModeSecureButton()
	if not overlay then return nil end
	overlay.targetButton = targetButton
	overlay.owningMenu = owningMenu
	local strata = targetButton.GetFrameStrata and targetButton:GetFrameStrata() or "FULLSCREEN_DIALOG"
	local level = targetButton.GetFrameLevel and targetButton:GetFrameLevel() or 100
	if owningMenu and type(owningMenu.GetFrameLevel) == "function" then level = math.max(level, owningMenu:GetFrameLevel() or 0) end
	overlay:SetFrameStrata(strata)
	overlay:SetFrameLevel(level + 20)
	overlay:ClearAllPoints()
	overlay:SetAllPoints(targetButton)
	overlay:Show()
	return overlay
end

function ThreatMeter:OpenDamageMeterEditMode()
	return false
end
