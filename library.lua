--[[
	Polished Roblox Luau UI Library
	Single-file, self-contained, zero external dependencies.

	Public API:
		local Window = Library:CreateWindow({ Title, SubTitle, Logo, Accent, Theme, ConfigFolder, AutoSave, Width, Height })
		local Tab = Window:CreateTab({ Name, Icon })
		Tab:CreateSection("string")
		Tab:CreateParagraph({ Title, Content }) -> { Set(self, newTitle, newContent) }
		Tab:CreateLabel("string") -> { Set(self, newText) }
		Tab:CreateButton({ Name, Callback })
		Tab:CreateToggle({ Name, Default, Flag, Callback }) -> { Set(self, bool) }
		Tab:CreateSlider({ Name, Min, Max, Default, Increment, Flag, Callback }) -> { Set(self, num) }
		Tab:CreateDropdown({ Name, Options, Default, Multi, Flag, Callback }) -> { Set(self, val), Refresh(self, newOpts) }
		Tab:CreateTextbox({ Name, Placeholder, Flag, Callback }) -> { Set(self, text) }
		Tab:CreateKeybind({ Name, Default, Flag, Callback })
		Window:CreateConfigSection(Tab)
		Window:SetSize(width, height)
		Window:SetTheme("Sikat" | "Glacier" | "Crimson" | "Violet" | "Jade")
		Window:SetTransparency(0 .. 0.15)
		Library:Notify({ Title, Content, Duration })
		Library:GetConfigs()
		Library:SaveConfig(name)
		Library:LoadConfig(name)
		Library:DeleteConfig(name)
		Library:SetAutoLoad(name)
		Library:LoadAutoConfig()
		Library:Destroy()

	Icon names (case-insensitive): home/main, sword/combat, farm/bolt, eye/visuals,
	user/player, map/teleport, settings/config, folder, info, star, shield,
	flame, misc. Raw asset ids and rbxassetid:// strings also work.

	Window: drag it by the title bar, resize it from the bottom-right grip,
	or call Window:SetSize(w, h). Default desktop size is 640x440; phones
	get 520x320 and the window scales down to fit small screens.

	HOW TO ADD YOUR OWN SCRIPT TO THIS FILE:
		Scroll to the very bottom and find the marker
		"PASTE YOUR SCRIPT BELOW THIS LINE". Put your hub code
		there, above the final `return Library` line. `Library`
		is already in scope, so you can write:
			local Window = Library:CreateWindow({...})
		The file then runs as one script on every executor.

		The library is also exposed as getgenv().Library after running,
		so other scripts can reuse the same instance.
]]

--!nocheck

local Library = {}
Library.__index = Library
Library.Flags = {}
Library.Connections = {}
Library._gui = nil
Library._window = nil
Library._notifyHolder = nil
Library._activeTab = nil
Library._searchQuery = ""
Library._autoSave = false
Library._configFolder = "MyHubConfigs"
Library._destroyed = false
Library._suppressSave = false
Library._accent = nil
Library._themeName = "Sikat"
Library._transparency = 0
Library._configName = "default"
Library._themeBindings = {}
Library._themeHooks = {}
Library._transparencyBindings = {}
Library._gradientAnims = {}

-- Built-in named tab icons. Keys are matched case-insensitively so
-- CreateTab({ Icon = "Home" }) and CreateTab({ Icon = "home" }) both work.
Library.Icons = {
	home = "rbxassetid://98755624629571",
	main = "rbxassetid://98755624629571",
	sword = "rbxassetid://124448418211665",
	combat = "rbxassetid://124448418211665",
	farm = "rbxassetid://102881251417484",
	bolt = "rbxassetid://102881251417484",
	eye = "rbxassetid://100033680381365",
	visuals = "rbxassetid://100033680381365",
	eyeoff = "rbxassetid://135928786788378",
	hide = "rbxassetid://135928786788378",
	user = "rbxassetid://81589895647169",
	player = "rbxassetid://81589895647169",
	map = "rbxassetid://95107167260947",
	teleport = "rbxassetid://95107167260947",
	settings = "rbxassetid://80758916183665",
	config = "rbxassetid://85538382643347",
	sliders = "rbxassetid://85538382643347",
	folder = "rbxassetid://80846616596607",
	info = "rbxassetid://124560466474914",
	star = "rbxassetid://136141469398409",
	shield = "rbxassetid://110987169760162",
	flame = "rbxassetid://98218034436456",
	misc = "rbxassetid://81344910161871",
}

-- Built-in theme presets. Each stores its raw surface tones plus the two
-- accent stops; paletteFrom() expands them into the full runtime palette.
Library.Themes = {
	Sikat = {
		Name = "Sikat",
		Main = Color3.fromRGB(15, 15, 17),
		TopBar = Color3.fromRGB(18, 18, 21),
		Sidebar = Color3.fromRGB(18, 18, 21),
		Card = Color3.fromRGB(24, 24, 27),
		Border = Color3.fromRGB(42, 42, 48),
		Primary = Color3.fromRGB(250, 204, 21),
		Secondary = Color3.fromRGB(245, 158, 11),
	},
	Glacier = {
		Name = "Glacier",
		Main = Color3.fromRGB(11, 11, 14),
		TopBar = Color3.fromRGB(15, 15, 19),
		Sidebar = Color3.fromRGB(15, 15, 19),
		Card = Color3.fromRGB(20, 20, 26),
		Border = Color3.fromRGB(38, 38, 48),
		Primary = Color3.fromRGB(0, 210, 255),
		Secondary = Color3.fromRGB(115, 85, 255),
	},
	Crimson = {
		Name = "Crimson",
		Main = Color3.fromRGB(11, 11, 14),
		TopBar = Color3.fromRGB(15, 15, 19),
		Sidebar = Color3.fromRGB(15, 15, 19),
		Card = Color3.fromRGB(20, 20, 26),
		Border = Color3.fromRGB(38, 38, 48),
		Primary = Color3.fromRGB(235, 45, 65),
		Secondary = Color3.fromRGB(255, 120, 40),
	},
	Violet = {
		Name = "Violet",
		Main = Color3.fromRGB(12, 11, 16),
		TopBar = Color3.fromRGB(16, 15, 21),
		Sidebar = Color3.fromRGB(16, 15, 21),
		Card = Color3.fromRGB(22, 20, 28),
		Border = Color3.fromRGB(42, 38, 52),
		Primary = Color3.fromRGB(145, 90, 255),
		Secondary = Color3.fromRGB(220, 75, 185),
	},
	Jade = {
		Name = "Jade",
		Main = Color3.fromRGB(11, 14, 13),
		TopBar = Color3.fromRGB(14, 18, 17),
		Sidebar = Color3.fromRGB(14, 18, 17),
		Card = Color3.fromRGB(19, 25, 23),
		Border = Color3.fromRGB(36, 46, 43),
		Primary = Color3.fromRGB(25, 220, 130),
		Secondary = Color3.fromRGB(0, 185, 215),
	},
}
Library.ThemeOrder = { "Sikat", "Glacier", "Crimson", "Violet", "Jade" }

-- Legacy keys -> current preset names. Keeps existing saved configs and
-- scripts that still pass an old theme string working.
Library.ThemeAliases = {
	m4rkie = "Sikat",
	lumin = "Glacier",
	speedhub = "Crimson",
	moondiety = "Violet",
	emerald = "Jade",
}

local function adjustColor(color, delta)
	return Color3.new(
		math.clamp(color.R + delta, 0, 1),
		math.clamp(color.G + delta, 0, 1),
		math.clamp(color.B + delta, 0, 1)
	)
end

local function paletteFrom(preset)
	local main = preset.Main
	local topBar = preset.TopBar or main
	local card = preset.Card or main
	local border = preset.Border or topBar
	local primary = preset.Primary
	local secondary = preset.Secondary or primary
	return {
		Main = main,
		MainTop = main,
		MainBottom = main,
		WindowStroke = border,
		TopBar = topBar,
		Sidebar = preset.Sidebar or topBar,
		SidebarHover = adjustColor(topBar, 0.035),
		SidebarActive = primary,
		Divider = border,
		Card = card,
		CardHover = adjustColor(card, 0.03),
		CardStroke = border,
		Input = adjustColor(card, -0.025),
		InputStroke = adjustColor(border, 0.025),
		Track = adjustColor(card, -0.025),
		Text = Color3.fromRGB(250, 250, 255),
		Muted = Color3.fromRGB(188, 192, 205),
		Accent = primary,
		Accent2 = secondary,
		-- Accent blended into the window surface. Used anywhere the accent
		-- sits behind text so bright presets (yellow) stay readable.
		AccentSurface = primary:Lerp(main, 0.68),
		Success = Color3.fromRGB(100, 212, 146),
		Danger = Color3.fromRGB(255, 112, 122),
		White = Color3.fromRGB(255, 255, 255),
	}
end

local function resolveIcon(icon)
	if icon == nil then
		return ""
	end
	local text = tostring(icon)
	if text == "" then
		return ""
	end
	local mapped = Library.Icons[string.lower(text)]
	if mapped then
		return mapped
	end
	if string.match(text, "^%d+$") then
		return "rbxassetid://" .. text
	end
	return text
end

local Window = {}
local TabObj = {}

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

local Theme = {
	FontTitle = Enum.Font.GothamBold,
	FontLabel = Enum.Font.GothamMedium,
	FontBody = Enum.Font.Gotham,

	WindowWidth = 640,
	WindowHeight = 440,
	CornerOuter = 8,
	CornerInner = 6,
}

do
	local palette = paletteFrom(Library.Themes.Sikat)
	for key, value in pairs(palette) do
		Theme[key] = value
	end
end

-- Theme binding registry. Direct bindings tween a single color property,
-- gradient bindings lerp a UIGradient's two stops, and hooks refresh
-- composite widgets (dropdown rows, tabs) after a palette swap.
local function bindTheme(obj, prop, role)
	table.insert(Library._themeBindings, { obj = obj, prop = prop, role = role })
	return obj
end

local function bindGradient(gradient, roleA, roleB)
	table.insert(Library._themeBindings, {
		gradient = gradient,
		roleA = roleA or "Accent",
		roleB = roleB or "Accent2",
	})
	return gradient
end

local function bindThemeHook(fn)
	table.insert(Library._themeHooks, fn)
	return fn
end

local TWEEN_INFO = {
	Fast = TweenInfo.new(0.15, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	Standard = TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	Smooth = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Slow = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Slider = TweenInfo.new(0.08, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
	WindowOpen = TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Knob = TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
	Theme = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
}

--[[ Utilities ]]

local function fire(callback, ...)
	if type(callback) ~= "function" then
		return
	end
	local ok, err = pcall(callback, ...)
	if not ok then
		warn("[Library] callback error: " .. tostring(err))
	end
end

local function connect(signal, callback)
	local conn = signal:Connect(callback)
	table.insert(Library.Connections, conn)
	return conn
end

local function tween(obj, info, props)
	if not obj or not obj.Parent then
		return nil
	end
	local tw = TweenService:Create(obj, info, props)
	tw:Play()
	return tw
end

local function applyPalette(palette)
	for key, value in pairs(palette) do
		Theme[key] = value
	end
end

-- ColorSequence is not tweenable, so gradient stops are lerped manually
-- over RenderStepped. Only one animation per gradient runs at a time.
local function animateGradient(gradient, toA, toB, duration)
	if not gradient or not gradient.Parent then
		return
	end
	duration = duration or 0.2
	local previous = Library._gradientAnims[gradient]
	if previous then
		previous:Disconnect()
		Library._gradientAnims[gradient] = nil
	end
	local keypoints = gradient.Color.Keypoints
	local fromA = keypoints[1].Value
	local fromB = keypoints[2].Value
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not gradient.Parent then
			conn:Disconnect()
			Library._gradientAnims[gradient] = nil
			return
		end
		local t = math.clamp((os.clock() - start) / duration, 0, 1)
		local eased = 1 - (1 - t) * (1 - t)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, fromA:Lerp(toA, eased)),
			ColorSequenceKeypoint.new(1, fromB:Lerp(toB, eased)),
		})
		if t >= 1 then
			conn:Disconnect()
			Library._gradientAnims[gradient] = nil
		end
	end)
	Library._gradientAnims[gradient] = conn
end

local function clamp(n, minN, maxN)
	if n < minN then
		return minN
	end
	if n > maxN then
		return maxN
	end
	return n
end

local function roundToIncrement(value, increment)
	increment = tonumber(increment) or 1
	if increment <= 0 then
		return value
	end
	local scaled = math.floor((value / increment) + 0.5) * increment
	local text = tostring(increment)
	local dot = string.find(text, ".", 1, true)
	local decimals = 0
	if dot then
		decimals = #text - dot
	end
	if decimals > 0 then
		local mult = 10 ^ decimals
		scaled = math.floor(scaled * mult + 0.5) / mult
	end
	return scaled
end

local function formatNumber(n)
	n = tonumber(n) or 0
	if math.abs(n - math.floor(n + 0.5)) < 1e-9 then
		return tostring(math.floor(n + 0.5))
	end
	return string.format("%.2f", n)
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value) do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function isPrimaryInput(input)
	if not input then
		return false
	end
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function getKeyName(keyCode)
	if typeof(keyCode) == "EnumItem" then
		local name = keyCode.Name or "None"
		name = string.gsub(name, "^Keypad", "KP")
		return name
	elseif type(keyCode) == "string" and keyCode ~= "" then
		return keyCode
	end
	return "None"
end

local function create(className, props)
	local obj = Instance.new(className)
	local parent = nil
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			obj[k] = v
		end
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

local function addCorner(parent, radius)
	return create("UICorner", {
		CornerRadius = UDim.new(0, radius),
		Parent = parent,
	})
end

local function addStroke(parent, color, thickness, transparency)
	return create("UIStroke", {
		Color = color or Theme.CardStroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

-- Dual accent: primary (Window.Accent or Electric Cyan) -> Neon Violet.
local function accentColor()
	return Library._accent or Theme.Accent
end

-- Darkened accent used behind text (active tab, selected dropdown row).
-- Keeps bright presets such as the yellow one readable.
local function accentSurfaceColor()
	if Library._accent then
		return Library._accent:Lerp(Theme.Main, 0.68)
	end
	return Theme.AccentSurface or Theme.Accent
end

local function addAccentGradient(parent, rotation)
	local gradient = create("UIGradient", {
		Name = "AccentGradient",
		Rotation = rotation or 0,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, accentColor()),
			ColorSequenceKeypoint.new(1, Theme.Accent2),
		}),
		Parent = parent,
	})
	bindGradient(gradient, "Accent", "Accent2")
	return gradient
end

local function addPadding(parent, all)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, all),
		PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, all),
		PaddingRight = UDim.new(0, all),
		Parent = parent,
	})
end

local function mkLabel(props)
	props = props or {}
	props.BackgroundTransparency = 1
	props.BorderSizePixel = 0
	props.Font = props.Font or Theme.FontBody
	props.TextSize = props.TextSize or 13
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	props.TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center
	props.Text = props.Text or ""
	return create("TextLabel", props)
end

local function mkButton(props)
	props = props or {}
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.BorderSizePixel = 0
	props.AutoButtonColor = false
	props.Font = props.Font or Theme.FontBody
	props.TextSize = props.TextSize or 13
	props.TextColor3 = props.TextColor3 or Theme.Text
	props.Text = props.Text or ""
	return create("TextButton", props)
end

local function getGuiParent()
	local ok, hui = pcall(function()
		if typeof(gethui) == "function" then
			return gethui()
		end
		return nil
	end)
	if ok and hui then
		return hui
	end

	local coreOk = pcall(function()
		return CoreGui:GetChildren()
	end)
	if coreOk then
		return CoreGui
	end

	if LocalPlayer then
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if playerGui then
			return playerGui
		end
	end

	return CoreGui
end

--[[ Dragging (mouse + touch) with a movement threshold ]]

local function makeDraggable(handle, target, onClick, threshold)
	threshold = threshold or 5
	local dragging = false
	local moved = false
	local dragStart = nil
	local startPos = nil

	local function update(input)
		if not dragging or not target or not target.Parent then
			return
		end
		local delta = input.Position - dragStart
		if math.abs(delta.X) > threshold or math.abs(delta.Y) > threshold then
			moved = true
		end
		if moved then
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end

	connect(handle.InputBegan, function(input)
		if not isPrimaryInput(input) then
			return
		end
		dragging = true
		moved = false
		dragStart = input.Position
		startPos = target.Position
	end)

	connect(UserInputService.InputChanged, function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			update(input)
		end
	end)

	connect(UserInputService.InputEnded, function(input)
		if not dragging then
			return
		end
		if not isPrimaryInput(input) then
			return
		end
		dragging = false
		if not moved then
			fire(onClick)
		end
	end)
end

--[[ Expanding circular ripple ]]

local function attachRipple(button, color)
	if not button then
		return
	end
	local holder = create("Frame", {
		Name = "RippleHolder",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = (button.ZIndex or 1) + 1,
		Parent = button,
	})
	addCorner(holder, Theme.CornerInner)

	connect(button.InputBegan, function(input)
		if not isPrimaryInput(input) then
			return
		end
		if not button.Parent then
			return
		end
		local relX = input.Position.X - button.AbsolutePosition.X
		local relY = input.Position.Y - button.AbsolutePosition.Y
		local size = math.max(button.AbsoluteSize.X, button.AbsoluteSize.Y) * 1.9
		if size <= 0 then
			size = 40
		end

		local ripple = create("ImageLabel", {
			Name = "Ripple",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(relX, relY),
			Size = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5028857084",
			ImageColor3 = (type(color) == "function" and color()) or color or accentColor(),
			ImageTransparency = 0.7,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = (button.ZIndex or 1) + 2,
			Parent = holder,
		})

		local tw = TweenService:Create(ripple, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(size, size),
			ImageTransparency = 1,
		})
		tw:Play()
		tw.Completed:Connect(function()
			if ripple and ripple.Parent then
				ripple:Destroy()
			end
		end)
	end)
end
--[[ ScreenGui + config + flags + notifications ]]

function Library:_ensureGui()
	if self._gui and self._gui.Parent then
		return self._gui
	end
	if self._destroyed then
		return nil
	end

	local parent = getGuiParent()
	local gui = Instance.new("ScreenGui")
	gui.Name = "HubLibrary_" .. tostring(math.random(100000, 999999))
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 999

	local ok = pcall(function()
		gui.Parent = parent
	end)
	if not ok then
		if LocalPlayer then
			local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if playerGui then
				gui.Parent = playerGui
			end
		end
	end

	self._gui = gui
	return gui
end

function Library:GetTheme(themeName)
	local name = themeName
	if type(name) ~= "string" or name == "" then
		name = self._themeName or "Sikat"
	end
	local direct = self.Themes[name]
	if direct then
		return direct
	end
	local lower = string.lower(name)
	-- Old preset keys keep working so saved configs and older scripts do
	-- not break after the rename.
	local alias = self.ThemeAliases and self.ThemeAliases[lower]
	if alias and self.Themes[alias] then
		return self.Themes[alias]
	end
	for key, preset in pairs(self.Themes) do
		if string.lower(key) == lower or string.lower(preset.Name) == lower then
			return preset
		end
	end
	return nil
end

function Library:GetThemeNames()
	local names = {}
	for _, name in ipairs(self.ThemeOrder or {}) do
		if self.Themes[name] then
			names[#names + 1] = name
		end
	end
	return names
end

function Library:_getConfigFolder()
	if not self._configFolder or self._configFolder == "" then
		return nil
	end
	return self._configFolder .. "/" .. tostring(game.PlaceId or 0)
end

function Library:_getConfigPath(name)
	local folder = self:_getConfigFolder()
	if not folder then
		return nil
	end
	name = tostring(name or self._configName or "default")
	if name == "" then
		name = "default"
	end
	return folder .. "/" .. name .. ".json"
end

function Library:_getAutoLoadPath()
	local folder = self:_getConfigFolder()
	if not folder then
		return nil
	end
	return folder .. "/autoload.txt"
end

function Library:_ensureConfigFolder()
	if not self._configFolder or self._configFolder == "" then
		return false
	end
	if type(isfolder) ~= "function" or type(makefolder) ~= "function" then
		return false
	end
	local placeFolder = self:_getConfigFolder()
	local ok = pcall(function()
		if not isfolder(self._configFolder) then
			makefolder(self._configFolder)
		end
		if placeFolder and not isfolder(placeFolder) then
			makefolder(placeFolder)
		end
	end)
	return ok
end

local function normalizeConfigName(name)
	local text = tostring(name or "")
	text = string.gsub(text, "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if text == "" then
		return "default"
	end
	return text
end

function Library:GetConfigs()
	local folder = self:_getConfigFolder()
	if not folder or type(listfiles) ~= "function" then
		return {}
	end
	local names = {}
	local ok, files = pcall(function()
		return listfiles(folder)
	end)
	if not ok or type(files) ~= "table" then
		return names
	end
	for _, file in ipairs(files) do
		local match = string.match(tostring(file), "([^/\\]+)%.json$")
		if match and match ~= "" then
			names[#names + 1] = match
		end
	end
	table.sort(names)
	return names
end

function Library:GetAutoLoad()
	local path = self:_getAutoLoadPath()
	if not path or type(isfile) ~= "function" or type(readfile) ~= "function" then
		return nil
	end
	local existsOk, exists = pcall(function()
		return isfile(path)
	end)
	if not existsOk or not exists then
		return nil
	end
	local readOk, content = pcall(function()
		return readfile(path)
	end)
	if not readOk or type(content) ~= "string" then
		return nil
	end
	content = string.gsub(content, "^%s+", "")
	content = string.gsub(content, "%s+$", "")
	if content == "" then
		return nil
	end
	return content
end

function Library:SetAutoLoad(name)
	local path = self:_getAutoLoadPath()
	if not path then
		return false
	end
	self:_ensureConfigFolder()
	if type(isfile) == "function" and type(delfile) == "function" then
		pcall(function()
			if isfile(path) then
				delfile(path)
			end
		end)
	end
	if name == nil or tostring(name) == "" then
		return true
	end
	if type(writefile) ~= "function" then
		return false
	end
	local ok = pcall(function()
		writefile(path, normalizeConfigName(name))
	end)
	return ok
end

function Library:LoadAutoConfig()
	local name = self:GetAutoLoad()
	if not name then
		return false
	end
	return self:LoadConfig(name)
end

local function serializeFlags()
	local data = {}
	for flag, entry in pairs(Library.Flags) do
		if type(entry) == "table" then
			data[flag] = entry.Value
		end
	end
	return data
end

function Library:SaveConfig(name)
	if self._destroyed then
		return false
	end
	if name ~= nil then
		self._configName = normalizeConfigName(name)
	end
	local path = self:_getConfigPath(self._configName or "default")
	if not path then
		return false
	end
	if type(writefile) ~= "function" then
		return false
	end

	self:_ensureConfigFolder()

	local okEncode, encoded = pcall(function()
		return HttpService:JSONEncode(serializeFlags())
	end)
	if not okEncode or type(encoded) ~= "string" then
		return false
	end

	local okWrite = pcall(function()
		writefile(path, encoded)
	end)
	return okWrite
end

function Library:DeleteConfig(name)
	local path = self:_getConfigPath(name)
	if not path then
		return false
	end
	if type(isfile) ~= "function" or type(delfile) ~= "function" then
		return false
	end
	local existsOk, exists = pcall(function()
		return isfile(path)
	end)
	if not existsOk or not exists then
		return false
	end
	local ok = pcall(function()
		delfile(path)
	end)
	return ok
end

function Library:_queueSave()
	if not self._autoSave or self._destroyed or self._suppressSave then
		return
	end
	if self._saveQueued then
		return
	end
	self._saveQueued = true
	task.delay(0.25, function()
		self._saveQueued = false
		if not self._destroyed and not self._suppressSave then
			self:SaveConfig()
		end
	end)
end

function Library:_registerFlag(flag, entry, defaultValue)
	if type(flag) ~= "string" or flag == "" or type(entry) ~= "table" then
		return
	end
	entry.Default = deepCopy(defaultValue)
	entry.Value = deepCopy(defaultValue)
	self.Flags[flag] = entry
end

function Library:_setFlag(flag, value)
	if type(flag) ~= "string" or flag == "" then
		return
	end
	local entry = self.Flags[flag]
	if entry then
		entry.Value = value
	end
	self:_queueSave()
end

function Library:LoadConfig(name)
	if self._destroyed then
		return false
	end
	if name ~= nil then
		self._configName = normalizeConfigName(name)
	end
	local path = self:_getConfigPath(self._configName or "default")
	if not path then
		return false
	end
	if type(isfile) ~= "function" or type(readfile) ~= "function" then
		return false
	end

	local existsOk, exists = pcall(function()
		return isfile(path)
	end)
	if not existsOk or not exists then
		return false
	end

	local readOk, content = pcall(function()
		return readfile(path)
	end)
	if not readOk or type(content) ~= "string" or content == "" then
		return false
	end

	local decodeOk, data = pcall(function()
		return HttpService:JSONDecode(content)
	end)
	if not decodeOk or type(data) ~= "table" then
		return false
	end

	self._suppressSave = true
	for flag, value in pairs(data) do
		local entry = self.Flags[flag]
		if entry and type(entry.Set) == "function" then
			pcall(entry.Set, entry, value)
		end
	end
	self._suppressSave = false
	return true
end

function Library:ResetConfig()
	if self._destroyed then
		return
	end
	local path = self:_getConfigPath(self._configName or "default")
	if path and type(isfile) == "function" and type(delfile) == "function" then
		local existsOk, exists = pcall(function()
			return isfile(path)
		end)
		if existsOk and exists then
			pcall(function()
				delfile(path)
			end)
		end
	end

	self._suppressSave = true
	for _, entry in pairs(self.Flags) do
		if type(entry) == "table" and type(entry.Set) == "function" and entry.Default ~= nil then
			pcall(entry.Set, entry, deepCopy(entry.Default))
		end
	end
	self._suppressSave = false

	if self._autoSave then
		self:SaveConfig()
	end
end

function Library:_ensureNotifyHolder()
	if self._notifyHolder and self._notifyHolder.Parent then
		return self._notifyHolder
	end
	local gui = self:_ensureGui()
	if not gui then
		return nil
	end

	local holder = create("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 280, 1, -32),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = gui,
	})

	create("UIListLayout", {
		Parent = holder,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
	})

	self._notifyHolder = holder
	return holder
end

function Library:Notify(opts)
	opts = opts or {}
	local titleText = tostring(opts.Title or "Notification")
	local contentText = tostring(opts.Content or "")
	local duration = tonumber(opts.Duration) or 3
	if duration < 0.6 then
		duration = 0.6
	end

	local holder = self:_ensureNotifyHolder()
	if not holder then
		return
	end

	local wrapper = create("Frame", {
		Name = "NotifyItem",
		Size = UDim2.new(1, 0, 0, 72),
		BackgroundTransparency = 1,
		Parent = holder,
	})

	local card = create("CanvasGroup", {
		Name = "NotifyCard",
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.new(0, 34, 0, 0),
		BackgroundColor3 = Theme.Card,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = wrapper,
	})
	addCorner(card, Theme.CornerInner)
	local cardStroke = addStroke(card, Theme.CardStroke, 1, 0)
	bindTheme(card, "BackgroundColor3", "Card")
	bindTheme(cardStroke, "Color", "CardStroke")

	local accentBar = create("Frame", {
		Name = "AccentBar",
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = self._accent or Theme.Accent,
		BorderSizePixel = 0,
		Parent = card,
	})
	bindTheme(accentBar, "BackgroundColor3", "Accent")

	mkLabel({
		Name = "Title",
		Parent = card,
		Position = UDim2.new(0, 12, 0, 8),
		Size = UDim2.new(1, -22, 0, 18),
		Text = titleText,
		Font = Theme.FontTitle,
		TextSize = 14,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	mkLabel({
		Name = "Body",
		Parent = card,
		Position = UDim2.new(0, 12, 0, 28),
		Size = UDim2.new(1, -22, 0, 32),
		Text = contentText,
		Font = Theme.FontBody,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local progressBg = create("Frame", {
		Name = "ProgressBg",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.Track,
		BorderSizePixel = 0,
		Parent = card,
	})
	bindTheme(progressBg, "BackgroundColor3", "Track")
	local progress = create("Frame", {
		Name = "Progress",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = self._accent or Theme.Accent,
		BorderSizePixel = 0,
		Parent = progressBg,
	})
	bindTheme(progress, "BackgroundColor3", "Accent")

	tween(card, TWEEN_INFO.Slow, {
		Position = UDim2.new(0, 0, 0, 0),
		GroupTransparency = 0,
	})

	local shrinking = TweenService:Create(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 0, 1, 0),
	})
	shrinking:Play()

	shrinking.Completed:Connect(function()
		if not wrapper.Parent then
			return
		end
		tween(card, TWEEN_INFO.Slow, {
			Position = UDim2.new(0, 34, 0, 0),
			GroupTransparency = 1,
		})
		tween(cardStroke, TWEEN_INFO.Slow, { Transparency = 1 })
		task.delay(0.32, function()
			if wrapper and wrapper.Parent then
				wrapper:Destroy()
			end
		end)
	end)
end
--[[ Window construction and behavior ]]

Window.__index = Window

function Window:_build(opts)
	local gui = Library:_ensureGui()
	if not gui then
		return
	end
	self.Gui = gui
	self.Tabs = {}
	self._closed = false
	self._activeTab = nil

	local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	self._width = tonumber(opts.Width) or (isMobile and 520 or Theme.WindowWidth)
	self._height = tonumber(opts.Height) or (isMobile and 320 or Theme.WindowHeight)
	self._minWidth = 460
	self._minHeight = 280
	self._maxWidth = 1600
	self._maxHeight = 1100

	local root = create("Frame", {
		Name = "WindowRoot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(self._width, self._height),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	self.Root = root
	self.FitScale = create("UIScale", { Parent = root, Scale = 1 })

	local main = create("CanvasGroup", {
		Name = "Window",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Main,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Parent = root,
	})
	self.Main = main
	addCorner(main, Theme.CornerOuter)
	local mainStroke = addStroke(main, Theme.WindowStroke, 1, 0)
	bindTheme(main, "BackgroundColor3", "Main")
	bindTheme(mainStroke, "Color", "WindowStroke")
	-- Keep the gradient on its own backdrop child. A UIGradient parented
	-- directly to a CanvasGroup tints every child on some clients, which made
	-- the whole window look almost black no matter how bright the text was.
	local backdrop = create("Frame", {
		Name = "Backdrop",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.Main,
		BorderSizePixel = 0,
		ZIndex = 0,
		Parent = main,
	})
	bindTheme(backdrop, "BackgroundColor3", "Main")
	table.insert(Library._transparencyBindings, backdrop)
	local backdropGradient = create("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Theme.MainTop),
			ColorSequenceKeypoint.new(1, Theme.MainBottom),
		}),
		Parent = backdrop,
	})
	bindGradient(backdropGradient, "MainTop", "MainBottom")

	-- Soft radial glow in the top-left corner, tinted with the live accent.
	local ambientGlow = create("ImageLabel", {
		Name = "AmbientGlow",
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(30, -40),
		Size = UDim2.fromOffset(320, 320),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = "rbxassetid://5028857084",
		ImageColor3 = Theme.Accent,
		ImageTransparency = 0.90,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 0,
		Parent = backdrop,
	})
	self.AmbientGlow = ambientGlow
	bindTheme(ambientGlow, "ImageColor3", "Accent")
	self.MainScale = create("UIScale", { Parent = main, Scale = 1 })

	-- Resize grip (bottom-right corner)
	local resizeGrip = create("Frame", {
		Name = "ResizeGrip",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 25,
		Parent = main,
	})
	local gripBars = {}
	for i = 1, 3 do
		local bar = create("Frame", {
			Name = "GripLine" .. i,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -i * 5, 1, -i * 5),
			Size = UDim2.fromOffset(4 + i * 3.5, 1.5),
			Rotation = -45,
			BackgroundColor3 = Theme.Muted,
			BackgroundTransparency = 0.25,
			BorderSizePixel = 0,
			ZIndex = 25,
			Parent = resizeGrip,
		})
		addCorner(bar, 1)
		table.insert(gripBars, bar)
	end

	connect(resizeGrip.MouseEnter, function()
		for _, bar in ipairs(gripBars) do
			tween(bar, TWEEN_INFO.Fast, { BackgroundColor3 = Theme.Text, BackgroundTransparency = 0 })
		end
	end)
	connect(resizeGrip.MouseLeave, function()
		for _, bar in ipairs(gripBars) do
			tween(bar, TWEEN_INFO.Fast, { BackgroundColor3 = Theme.Muted, BackgroundTransparency = 0.25 })
		end
	end)

	self._resizeState = nil

	connect(resizeGrip.InputBegan, function(input)
		if not isPrimaryInput(input) then
			return
		end
		self._resizeState = {
			start = input.Position,
			size = Vector2.new(root.Size.X.Offset, root.Size.Y.Offset),
			pos = Vector2.new(root.Position.X.Offset, root.Position.Y.Offset),
		}
	end)
	connect(UserInputService.InputChanged, function(input)
		if not self._resizeState then
			return
		end
		if input.UserInputType ~= Enum.UserInputType.MouseMovement
			and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		self:_applyResize(input.Position - self._resizeState.start)
	end)
	connect(UserInputService.InputEnded, function(input)
		if self._resizeState and isPrimaryInput(input) then
			self._resizeState = nil
			self:_updateFit()
		end
	end)

	-- Top bar
	local topBar = create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Theme.TopBar,
		BackgroundTransparency = 0,
		Active = true,
		Parent = main,
	})
	self.TopBar = topBar
	bindTheme(topBar, "BackgroundColor3", "TopBar")
	table.insert(Library._transparencyBindings, topBar)

	local hasLogo = self.Logo ~= "" and self.Logo ~= "rbxassetid://0"
	if hasLogo then
		create("ImageLabel", {
			Name = "Logo",
			Position = UDim2.new(0, 12, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			Size = UDim2.fromOffset(20, 20),
			BackgroundTransparency = 1,
			Image = self.Logo,
			Parent = topBar,
		})
	end

	local textX = hasLogo and 40 or 12
	local titleLabel = mkLabel({
		Name = "Title",
		Parent = topBar,
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, textX, 0.5, 0),
		Size = UDim2.new(0.6, -textX, 0, 22),
		Text = self.Title,
		Font = Theme.FontTitle,
		TextSize = 17,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	-- Game name sits on the right, next to the window controls, so the title
	-- on the left has room to be larger.
	local subTitleLabel = mkLabel({
		Name = "SubTitle",
		Parent = topBar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -74, 0.5, 0),
		Size = UDim2.new(0.4, -78, 0, 16),
		Text = self.SubTitle,
		Font = Theme.FontBody,
		TextSize = 11,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	self.TitleLabel = titleLabel
	self.SubTitleLabel = subTitleLabel
	bindTheme(titleLabel, "TextColor3", "Text")
	bindTheme(subTitleLabel, "TextColor3", "Muted")

	local minimizeButton = mkButton({
		Parent = topBar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -42, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		Text = "",
	})
	addCorner(minimizeButton, 4)
	create("Frame", {
		Size = UDim2.fromOffset(9, 2),
		Position = UDim2.fromOffset(7, 11),
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = minimizeButton,
	})

	local closeButton = mkButton({
		Parent = topBar,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(24, 24),
		Text = "",
	})
	addCorner(closeButton, 4)
	create("Frame", {
		Size = UDim2.fromOffset(9, 2),
		Position = UDim2.fromOffset(7, 11),
		Rotation = 45,
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = closeButton,
	})
	create("Frame", {
		Size = UDim2.fromOffset(9, 2),
		Position = UDim2.fromOffset(7, 11),
		Rotation = -45,
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = closeButton,
	})

	local function hookTopButton(button, role)
		connect(button.MouseEnter, function()
			local color = typeof(role) == "Color3" and role or Theme[role] or Theme.CardHover
			tween(button, TWEEN_INFO.Fast, { BackgroundTransparency = 0, BackgroundColor3 = color })
		end)
		connect(button.MouseLeave, function()
			tween(button, TWEEN_INFO.Fast, { BackgroundTransparency = 1 })
		end)
	end
	hookTopButton(minimizeButton, "CardHover")
	hookTopButton(closeButton, "Danger")

	connect(minimizeButton.MouseButton1Click, function()
		self:Close()
	end)
	connect(closeButton.MouseButton1Click, function()
		self:Close()
	end)

	local topDivider = create("Frame", {
		Name = "TopDivider",
		Position = UDim2.new(0, 0, 0, 40),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Divider,
		BorderSizePixel = 0,
		BackgroundTransparency = 0,
		Parent = main,
	})
	bindTheme(topDivider, "BackgroundColor3", "Divider")

	-- Sidebar
	local sidebar = create("Frame", {
		Name = "Sidebar",
		Position = UDim2.new(0, 0, 0, 41),
		Size = UDim2.new(0, 140, 1, -41),
		BackgroundColor3 = Theme.Sidebar,
		BorderSizePixel = 0,
		Parent = main,
	})
	self.Sidebar = sidebar
	bindTheme(sidebar, "BackgroundColor3", "Sidebar")
	table.insert(Library._transparencyBindings, sidebar)

	local tabList = create("Frame", {
		Name = "TabList",
		Size = UDim2.new(1, 0, 1, -59),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Parent = sidebar,
	})
	self.TabList = tabList
	create("UIListLayout", {
		Parent = tabList,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	})
	create("UIPadding", {
		Parent = tabList,
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	})

	-- Profile card pinned to the bottom of the sidebar. The eye button
	-- toggles streamer mode, which masks the avatar, display name and
	-- handle without hiding the rest of the menu.
	local profileDivider = create("Frame", {
		Name = "ProfileDivider",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -58),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Divider,
		BorderSizePixel = 0,
		Parent = sidebar,
	})
	bindTheme(profileDivider, "BackgroundColor3", "Divider")

	local profile = create("Frame", {
		Name = "Profile",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 0, 58),
		BackgroundTransparency = 1,
		Parent = sidebar,
	})
	self.Profile = profile

	local player = LocalPlayer
	local userId = player and player.UserId or 0
	local displayName = player and tostring(player.DisplayName or "") or ""
	if displayName == "" and player then
		displayName = tostring(player.Name)
	end
	if displayName == "" then
		displayName = "Player"
	end
	local userName = player and tostring(player.Name) or "Player"

	local avatar = create("ImageLabel", {
		Name = "Avatar",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 0),
		Size = UDim2.fromOffset(30, 30),
		BackgroundColor3 = Theme.Card,
		BorderSizePixel = 0,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=48&h=48",
		Parent = profile,
	})
	addCorner(avatar, 15)
	local avatarStroke = addStroke(avatar, Theme.CardStroke, 1, 0)
	bindTheme(avatar, "BackgroundColor3", "Card")
	bindTheme(avatarStroke, "Color", "CardStroke")

	local nameLabel = mkLabel({
		Parent = profile,
		Position = UDim2.new(0, 48, 0, 12),
		Size = UDim2.new(1, -80, 0, 14),
		Text = displayName,
		Font = Theme.FontLabel,
		TextSize = 12,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local handleLabel = mkLabel({
		Parent = profile,
		Position = UDim2.new(0, 48, 0, 27),
		Size = UDim2.new(1, -80, 0, 12),
		Text = "@" .. userName,
		Font = Theme.FontBody,
		TextSize = 10,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	bindTheme(nameLabel, "TextColor3", "Text")
	bindTheme(handleLabel, "TextColor3", "Muted")

	local eyeButton = mkButton({
		Parent = profile,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(22, 22),
		BackgroundTransparency = 1,
		Text = "",
	})
	addCorner(eyeButton, 5)
	local eyeIcon = create("ImageLabel", {
		Name = "Icon",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(15, 15),
		BackgroundTransparency = 1,
		Image = Library.Icons.eye,
		ImageColor3 = Theme.Muted,
		Parent = eyeButton,
	})
	connect(eyeButton.MouseEnter, function()
		tween(eyeButton, TWEEN_INFO.Fast, { BackgroundTransparency = 0, BackgroundColor3 = Theme.CardHover })
	end)
	connect(eyeButton.MouseLeave, function()
		tween(eyeButton, TWEEN_INFO.Fast, { BackgroundTransparency = 1 })
	end)
	connect(eyeButton.MouseButton1Click, function()
		self:SetStreamerMode(not self._streamerMode)
	end)

	self.ProfileAvatar = avatar
	self.ProfileName = nameLabel
	self.ProfileHandle = handleLabel
	self.ProfileEye = eyeButton
	self.ProfileEyeIcon = eyeIcon
	self._profileDisplayName = displayName
	self._profileUserName = userName
	self._profileUserId = userId
	self._streamerMode = false

	Library:_registerFlag("StreamerMode", {
		Set = function(_, value)
			self:_applyStreamerMode(value == true)
		end,
	}, false)
	self:_applyStreamerMode(false)
	bindThemeHook(function()
		local icon = self.ProfileEyeIcon
		if icon and icon.Parent then
			icon.ImageColor3 = self._streamerMode and Theme.Accent or Theme.Muted
		end
	end)

	local sidebarDivider = create("Frame", {
		Name = "Divider",
		Position = UDim2.new(0, 140, 0, 41),
		Size = UDim2.new(0, 1, 1, -41),
		BackgroundColor3 = Theme.Divider,
		BorderSizePixel = 0,
		Parent = main,
	})
	bindTheme(sidebarDivider, "BackgroundColor3", "Divider")

	local indicatorLayer = create("Frame", {
		Name = "IndicatorLayer",
		Position = UDim2.new(0, 0, 0, 41),
		Size = UDim2.new(0, 140, 1, -41),
		BackgroundTransparency = 1,
		Active = false,
		ZIndex = 4,
		Parent = main,
	})
	self.Indicator = create("Frame", {
		Name = "ActiveIndicator",
		Position = UDim2.new(0, 0, 0, 8),
		Size = UDim2.new(0, 3, 0, 32),
		BackgroundColor3 = Library._accent or Theme.Accent,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
		Parent = indicatorLayer,
	})
	addCorner(self.Indicator, 2)
	local indicatorStroke = addStroke(self.Indicator, accentColor(), 2, 0.55)
	addAccentGradient(self.Indicator, 90)
	bindTheme(self.Indicator, "BackgroundColor3", "Accent")
	bindTheme(indicatorStroke, "Color", "Accent")

	-- Content
	local content = create("Frame", {
		Name = "Content",
		Position = UDim2.new(0, 141, 0, 41),
		Size = UDim2.new(1, -141, 1, -41),
		BackgroundTransparency = 1,
		Parent = main,
	})
	self.Content = content

	local searchFrame = create("Frame", {
		Name = "Search",
		Position = UDim2.new(0, 10, 0, 8),
		Size = UDim2.new(1, -20, 0, 28),
		BackgroundColor3 = Theme.Card,
		BorderSizePixel = 0,
		Parent = content,
	})
	addCorner(searchFrame, Theme.CornerInner)
	local searchStroke = addStroke(searchFrame, Theme.CardStroke, 1, 0)
	bindTheme(searchFrame, "BackgroundColor3", "Card")
	bindTheme(searchStroke, "Color", "CardStroke")

	local glass = create("Frame", {
		Name = "Glass",
		Position = UDim2.new(0, 12, 0.5, -1),
		AnchorPoint = Vector2.new(0, 0.5),
		Size = UDim2.fromOffset(7, 7),
		BackgroundTransparency = 1,
		Parent = searchFrame,
	})
	addCorner(glass, 4)
	addStroke(glass, Theme.Muted, 1.5, 0)
	create("Frame", {
		Size = UDim2.fromOffset(2, 5),
		Position = UDim2.new(1, -1, 1, -3),
		Rotation = -45,
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = glass,
	})

	local searchBox = create("TextBox", {
		Name = "SearchBox",
		Position = UDim2.new(0, 26, 0, 0),
		Size = UDim2.new(1, -56, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		PlaceholderText = "Search elements...",
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		TextSize = 12,
		Font = Theme.FontBody,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Parent = searchFrame,
	})
	self.SearchBox = searchBox

	local clearButton = mkButton({
		Parent = searchFrame,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0.5, 0),
		Size = UDim2.fromOffset(20, 20),
		Text = "x",
		TextSize = 11,
		TextColor3 = Theme.Muted,
		Font = Theme.FontTitle,
		Visible = false,
	})
	addCorner(clearButton, 4)
	self.ClearSearch = clearButton

	connect(clearButton.MouseButton1Click, function()
		searchBox.Text = ""
	end)
	connect(searchBox:GetPropertyChangedSignal("Text"), function()
		Library._searchQuery = searchBox.Text
		clearButton.Visible = searchBox.Text ~= ""
		self:_applySearch()
	end)

	local pageHolder = create("CanvasGroup", {
		Name = "PageHolder",
		Position = UDim2.new(0, 10, 0, 44),
		Size = UDim2.new(1, -20, 1, -52),
		BackgroundTransparency = 1,
		Parent = content,
	})
	self.PageHolder = pageHolder

	self.HiddenStorage = create("Frame", {
		Name = "HiddenElements",
		Size = UDim2.fromOffset(0, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = root,
	})

	-- Floating logo button: an accent-gradient badge with a glossy top, a soft
	-- halo and a dark "S". No more plain letter with an outline; it still keeps
	-- the S mark and the drag-to-reopen behaviour.
	local logoButton = create("Frame", {
		Name = "FloatingLogo",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 20, 1, -90),
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = Library._accent or Theme.Accent,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	self.LogoButton = logoButton
	addCorner(logoButton, 19)
	bindTheme(logoButton, "BackgroundColor3", "Accent")
	self.LogoScale = create("UIScale", { Parent = logoButton, Scale = 1 })

	-- Depth: the badge floats slightly above its own shadow.
	create("Frame", {
		Name = "Shadow",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 3),
		Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 30,
		Parent = logoButton,
	})
	addCorner(logoButton.Shadow, 15)

	local logoBadge = create("Frame", {
		Name = "Badge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(48, 48),
		BackgroundColor3 = accentColor(),
		BorderSizePixel = 0,
		ZIndex = 31,
		Parent = logoButton,
	})
	addCorner(logoBadge, 15)
	addAccentGradient(logoBadge, 45)
	local logoBadgeStroke = addStroke(logoBadge, Theme.Main, 1.5, 0.45)
	logoBadgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	-- Glossy highlight across the top half of the badge.
	local gloss = create("Frame", {
		Name = "Gloss",
		Position = UDim2.new(0, 2, 0, 2),
		Size = UDim2.new(1, -4, 0, 22),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 32,
		Parent = logoBadge,
	})
	addCorner(gloss, 12)
	create("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Parent = gloss,
	})

	if hasLogo then
		create("ImageLabel", {
			Name = "Logo",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -14, 1, -14),
			BackgroundTransparency = 1,
			Image = self.Logo,
			ZIndex = 33,
			Parent = logoBadge,
		})
	else
		mkLabel({
			Parent = logoBadge,
			Position = UDim2.new(0, 0, 0, 1),
			Size = UDim2.new(1, 0, 1, 0),
			Text = string.upper(string.sub(self.Title, 1, 1)),
			Font = Theme.FontTitle,
			TextSize = 26,
			TextColor3 = Color3.fromRGB(0, 0, 0),
			TextTransparency = 0.75,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 33,
		})
		mkLabel({
			Parent = logoBadge,
			Size = UDim2.new(1, 0, 1, 0),
			Text = string.upper(string.sub(self.Title, 1, 1)),
			Font = Theme.FontTitle,
			TextSize = 26,
			TextColor3 = Theme.Main,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 34,
		})
	end

	local function setLogoHover(on)
		tween(logoButton, TWEEN_INFO.Fast, {
			BackgroundTransparency = on and 0.75 or 0.9,
		})
		tween(logoBadgeStroke, TWEEN_INFO.Fast, {
			Transparency = on and 0.15 or 0.45,
		})
		if self.LogoScale and self.LogoScale.Parent then
			tween(self.LogoScale, TWEEN_INFO.Fast, { Scale = on and 1.07 or 1 })
		end
	end

	-- The badge/letter cover the frame, and MouseEnter does not bubble, so the
	-- topmost child is a transparent hit layer that owns hover + drag + click.
	local logoHit = create("Frame", {
		Name = "Hit",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 40,
		Parent = logoButton,
	})

	connect(logoHit.MouseEnter, function()
		setLogoHover(true)
	end)
	connect(logoHit.MouseLeave, function()
		setLogoHover(false)
	end)

	makeDraggable(logoHit, logoButton, function()
		self:_pulseLogo()
		task.delay(0.1, function()
			if not Library._destroyed then
				self:Open()
			end
		end)
	end, 5)

	makeDraggable(topBar, root, nil, 5)

	-- Responsive fit
	self:_updateFit()

	local camera = workspace.CurrentCamera
	if camera then
		connect(camera:GetPropertyChangedSignal("ViewportSize"), function()
			self:_updateFit()
			self:_center()
		end)
	end

	self:Open()
	self:_center()
end

-- Roblox shifts ScreenGui content by the topbar inset, so 0.5/0.5 is not
-- always the real middle of the viewport. Measure and correct the offsets.
function Window:_center()
	if not self.Root then
		return
	end
	task.spawn(function()
		-- Wait a frame so AbsolutePosition reflects the new viewport, then
		-- correct twice in case the layout settled between steps.
		for _ = 1, 2 do
			task.wait()
			local root = self.Root
			if not root or not root.Parent then
				return
			end
			local camera = workspace.CurrentCamera
			local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
			local pos = root.AbsolutePosition
			local size = root.AbsoluteSize
			if size.X <= 0 or size.Y <= 0 then
				return
			end
			local dx = (viewport.X - size.X) / 2 - pos.X
			local dy = (viewport.Y - size.Y) / 2 - pos.Y
			if math.abs(dx) < 1 and math.abs(dy) < 1 then
				break
			end
			root.Position = UDim2.new(
				root.Position.X.Scale,
				root.Position.X.Offset + dx,
				root.Position.Y.Scale,
				root.Position.Y.Offset + dy
			)
		end
	end)
end

function Window:_updateFit()
	if not self.FitScale or not self.FitScale.Parent or not self.Root then
		return
	end
	-- Auto-fit only before the user touches the resize grip. Shrinking the
	-- window with UIScale rasterises the whole UI at a smaller size and makes
	-- text look blurry, so a manual resize always stays at 1:1.
	if self._userResized then
		self.FitScale.Scale = 1
		return
	end
	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local w = math.max(self._width or Theme.WindowWidth, 1)
	local h = math.max(self._height or Theme.WindowHeight, 1)
	local scale = math.min((viewport.X - 30) / w, (viewport.Y - 30) / h)
	self.FitScale.Scale = clamp(scale, 0.35, 1)
end

-- delta is the raw mouse/touch travel in screen pixels since the drag started.
function Window:_applyResize(delta)
	local state = self._resizeState
	if not state or not self.Root then
		return
	end
	self._userResized = true
	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local s = (self.FitScale and self.FitScale.Scale) or 1
	if s <= 0.05 then
		s = 1
	end
	local d = delta / s
	-- Cap against the viewport at 1:1 instead of scaling the UI down, so
	-- dragging bigger never blurs the text.
	local maxW = math.min(self._maxWidth, math.max(self._minWidth, viewport.X - 24))
	local maxH = math.min(self._maxHeight, math.max(self._minHeight, viewport.Y - 24))
	local newW = clamp(state.size.X + d.X, self._minWidth, maxW)
	local newH = clamp(state.size.Y + d.Y, self._minHeight, maxH)
	self._width = newW
	self._height = newH
	self.FitScale.Scale = 1
	self.Root.Size = UDim2.fromOffset(newW, newH)
	-- Keep the top-left corner where it was while the bottom-right follows the cursor.
	local x = state.pos.X + (newW - state.size.X * s) / 2
	local y = state.pos.Y + (newH - state.size.Y * s) / 2
	-- Then nudge the window back inside the viewport if the drag would
	-- otherwise push it off the right/bottom edge.
	local minX = (newW - viewport.X) / 2 + 12
	local maxX = (viewport.X - newW) / 2 - 12
	local minY = (newH - viewport.Y) / 2 + 12
	local maxY = (viewport.Y - newH) / 2 - 12
	x = clamp(x, math.min(minX, maxX), math.max(minX, maxX))
	y = clamp(y, math.min(minY, maxY), math.max(minY, maxY))
	self.Root.Position = UDim2.new(0.5, x, 0.5, y)
end

function Window:_pulseLogo()
	if not self.LogoScale or not self.LogoScale.Parent then
		return
	end
	tween(self.LogoScale, TweenInfo.new(0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1.12 })
	task.delay(0.12, function()
		if self.LogoScale and self.LogoScale.Parent then
			tween(self.LogoScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		end
	end)
end

function Window:_refreshTabs()
	for _, tab in ipairs(self.Tabs or {}) do
		if tab._active then
			tween(tab.Button, TWEEN_INFO.Theme, { BackgroundColor3 = Theme.AccentSurface, BackgroundTransparency = 0.25 })
			tween(tab.Label, TWEEN_INFO.Theme, { TextColor3 = Theme.Text })
			if tab.Icon then
				tween(tab.Icon, TWEEN_INFO.Theme, { ImageColor3 = Theme.White })
			end
		else
			tween(tab.Button, TWEEN_INFO.Theme, { BackgroundColor3 = Theme.SidebarHover, BackgroundTransparency = 1 })
			tween(tab.Label, TWEEN_INFO.Theme, { TextColor3 = Theme.Muted })
			if tab.Icon then
				tween(tab.Icon, TWEEN_INFO.Theme, { ImageColor3 = Theme.Muted })
			end
		end
	end
end

-- Update the header text without rebuilding the window.
function Window:SetTitle(title, subtitle)
	if title ~= nil then
		self.Title = tostring(title)
		if self.TitleLabel and self.TitleLabel.Parent then
			self.TitleLabel.Text = self.Title
		end
	end
	if subtitle ~= nil then
		self.SubTitle = tostring(subtitle)
		if self.SubTitleLabel and self.SubTitleLabel.Parent then
			self.SubTitleLabel.Text = self.SubTitle
		end
	end
	return true
end

-- Streamer mode masks the local player's identity in the sidebar profile.
-- It is backed by the "StreamerMode" flag, so it is saved by configs.
function Window:_applyStreamerMode(hidden)
	hidden = hidden == true
	self._streamerMode = hidden
	local avatar = self.ProfileAvatar
	local nameLabel = self.ProfileName
	local handleLabel = self.ProfileHandle
	local eyeIcon = self.ProfileEyeIcon
	if not avatar or not avatar.Parent then
		return
	end

	if hidden then
		avatar.Image = Library.Icons.user
		avatar.ImageColor3 = Theme.Muted
		if nameLabel then
			nameLabel.Text = "Hidden"
		end
		if handleLabel then
			handleLabel.Text = "@hidden"
		end
	else
		avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(self._profileUserId or 0) .. "&w=48&h=48"
		avatar.ImageColor3 = Theme.White
		if nameLabel then
			nameLabel.Text = self._profileDisplayName or "Player"
		end
		if handleLabel then
			handleLabel.Text = "@" .. tostring(self._profileUserName or "Player")
		end
	end

	if eyeIcon then
		eyeIcon.Image = hidden and Library.Icons.eyeoff or Library.Icons.eye
		eyeIcon.ImageColor3 = hidden and Theme.Accent or Theme.Muted
	end
end

function Window:SetStreamerMode(enabled)
	enabled = enabled == true
	self:_applyStreamerMode(enabled)
	Library:_setFlag("StreamerMode", enabled)
	return true
end

-- Swap the live palette without rebuilding the window. Every registered
-- surface tweens over 0.2s, gradient stops are lerped, and composite widgets
-- refresh through their theme hooks.
function Window:SetTheme(themeName)
	local preset = Library:GetTheme(themeName)
	if not preset then
		return false
	end
	local palette = paletteFrom(preset)
	if Library._accent then
		palette.Accent = Library._accent
		palette.SidebarActive = Library._accent
		palette.AccentSurface = Library._accent:Lerp(palette.Main, 0.68)
	end
	applyPalette(palette)
	Library._themeName = preset.Name
	self._themeName = preset.Name
	if Library.Flags["UI_Theme"] then
		Library:_setFlag("UI_Theme", preset.Name)
	end

	local aliveBindings = {}
	for _, binding in ipairs(Library._themeBindings) do
		local keep = false
		if binding.gradient then
			local a = palette[binding.roleA]
			local b = palette[binding.roleB]
			if binding.gradient.Parent and a and b then
				animateGradient(binding.gradient, a, b, 0.2)
				keep = true
			end
		elseif binding.obj and binding.obj.Parent then
			local target = palette[binding.role]
			if target then
				tween(binding.obj, TWEEN_INFO.Theme, { [binding.prop] = target })
			end
			keep = true
		end
		if keep then
			aliveBindings[#aliveBindings + 1] = binding
		end
	end
	Library._themeBindings = aliveBindings

	for _, hook in ipairs(Library._themeHooks) do
		pcall(hook, palette)
	end

	-- Keep the appearance dropdown in sync when the theme is changed from
	-- code (config load, another addon) instead of through the widget.
	local dropdown = self._themeDropdown
	if dropdown and type(dropdown.Set) == "function" then
		self._syncingTheme = true
		pcall(function()
			dropdown:Set(preset.Name)
		end)
		self._syncingTheme = false
	end

	self:_refreshTabs()
	return true
end

-- 0 = solid, 0.35 = glass. Only the background surfaces fade; text and
-- UIStroke borders stay fully opaque and crisp.
function Window:SetTransparency(alpha)
	-- Capped at 15%: a bright game world shining through the panel made the
	-- white-on-dark text hard to read, so the glass effect stays subtle.
	alpha = clamp(tonumber(alpha) or 0, 0, 0.15)
	self._transparency = alpha
	Library._transparency = alpha
	if Library.Flags["UI_Transparency"] then
		Library:_setFlag("UI_Transparency", math.floor(alpha * 100 + 0.5))
	end
	for _, surface in ipairs(Library._transparencyBindings) do
		if surface and surface.Parent then
			tween(surface, TWEEN_INFO.Theme, { BackgroundTransparency = alpha })
		end
	end

	-- Keep the appearance slider in sync with code-driven changes.
	local slider = self._transparencySlider
	if slider and type(slider.Set) == "function" then
		self._syncingTransparency = true
		pcall(function()
			slider:Set(math.floor(alpha * 100 + 0.5))
		end)
		self._syncingTransparency = false
	end
	return true
end

function Window:Open()
	if Library._destroyed or not self.Root or not self.Main then
		return
	end
	self._closed = false
	self.Root.Visible = true
	if self.LogoButton then
		self.LogoButton.Visible = false
	end

	self.MainScale.Scale = 0.88
	self.Main.GroupTransparency = 1
	tween(self.MainScale, TWEEN_INFO.WindowOpen, { Scale = 1 })
	tween(self.Main, TWEEN_INFO.WindowOpen, { GroupTransparency = 0 })

	task.defer(function()
		if Library._destroyed or not self.Root.Visible then
			return
		end
		RunService.Heartbeat:Wait()
		self:_updateIndicator()
	end)
end

function Window:Close()
	if Library._destroyed or not self.Root then
		return
	end
	if not self.Root.Visible then
		if self.LogoButton then
			self.LogoButton.Visible = true
		end
		return
	end
	self._closed = true

	tween(self.MainScale, TWEEN_INFO.Smooth, { Scale = 0.88 })
	local outTween = tween(self.Main, TWEEN_INFO.Smooth, { GroupTransparency = 1 })
	if outTween then
		outTween.Completed:Connect(function()
			if Library._destroyed or not self._closed then
				return
			end
			self.Root.Visible = false
			if self.LogoButton then
				self.LogoScale.Scale = 0.9
				self.LogoButton.Visible = true
				tween(self.LogoScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			end
		end)
	end
end

function Window:Toggle()
	if self.Root and self.Root.Visible then
		self:Close()
	else
		self:Open()
	end
end

function Window:SetSize(width, height)
	if not self.Root then
		return
	end
	local w = clamp(tonumber(width) or self._width, self._minWidth, self._maxWidth)
	local h = clamp(tonumber(height) or self._height, self._minHeight, self._maxHeight)
	self._width = w
	self._height = h
	tween(self.Root, TWEEN_INFO.Smooth, { Size = UDim2.fromOffset(w, h) })
	task.delay(0.3, function()
		if self.Root and self.Root.Parent then
			self:_updateFit()
		end
	end)
end

function Window:SelectTab(tab)
	if not tab or not self.PageHolder then
		return
	end
	local previous = self._activeTab
	if previous == tab then
		self:_updateIndicator(tab)
		return
	end

	if previous then
		previous._active = false
		previous.Page.Visible = false
		previous.Button.BackgroundColor3 = Theme.SidebarHover
		previous.Button.BackgroundTransparency = 1
		tween(previous.Label, TWEEN_INFO.Standard, { TextColor3 = Theme.Muted })
		if previous.Icon then
			tween(previous.Icon, TWEEN_INFO.Standard, { ImageColor3 = Theme.Muted })
		end
	end

	self._activeTab = tab
	Library._activeTab = tab
	tab._active = true
	tab.Button.BackgroundColor3 = accentSurfaceColor()
	tab.Button.BackgroundTransparency = 0.25
	tween(tab.Label, TWEEN_INFO.Standard, { TextColor3 = Theme.Text })
	if tab.Icon then
		tween(tab.Icon, TWEEN_INFO.Standard, { ImageColor3 = Theme.White })
	end

	tab.Page.Visible = true
	tab.Page.Position = UDim2.new(0, 8, 0, 0)
	tween(tab.Page, TWEEN_INFO.Standard, { Position = UDim2.new(0, 0, 0, 0) })

	self.PageHolder.GroupTransparency = 1
	tween(self.PageHolder, TWEEN_INFO.Standard, { GroupTransparency = 0 })

	self:_updateIndicator(tab)
	self:_applySearch()
end

function Window:_updateIndicator(tab)
	tab = tab or self._activeTab
	if not tab or not self.Indicator or not self.Sidebar or not tab.Button then
		return
	end
	if not self.Root or not self.Root.Visible then
		return
	end
	if tab.Button.AbsoluteSize.Y <= 0 then
		return
	end
	local y = tab.Button.AbsolutePosition.Y - self.Sidebar.AbsolutePosition.Y
	self.Indicator.Visible = true
	tween(self.Indicator, TWEEN_INFO.Smooth, {
		Position = UDim2.new(0, 0, 0, y),
		Size = UDim2.new(0, 3, 0, tab.Button.AbsoluteSize.Y),
		BackgroundTransparency = 0,
	})
end

function Window:_applySearch()
	local tab = self._activeTab
	if not tab or not self.HiddenStorage then
		return
	end
	local query = string.lower(Library._searchQuery or "")
	for _, record in ipairs(tab.Elements) do
		local frame = record.Frame
		if frame and frame.Parent then
			local matches = query == ""
				or string.find(string.lower(record.Name), query, 1, true) ~= nil
			local target = matches and tab.Page or self.HiddenStorage
			if frame.Parent ~= target then
				frame.Parent = target
			end
		end
	end
end

function Window:CreateTab(opts)
	opts = opts or {}
	local tab = setmetatable({}, TabObj)
	tab.Window = self
	tab.Name = tostring(opts.Name or "Tab")
	tab.IconAsset = resolveIcon(opts.Icon)
	tab.Elements = {}
	tab.Order = 0
	tab._active = false

	local button = mkButton({
		Parent = self.TabList,
		Size = UDim2.new(1, 0, 0, 32),
		BackgroundColor3 = Theme.SidebarHover,
		BackgroundTransparency = 1,
		Text = "",
	})
	addCorner(button, 5)

	local hasIcon = tab.IconAsset ~= "" and tab.IconAsset ~= "rbxassetid://0"
	local labelX = hasIcon and 34 or 14
	if hasIcon then
		tab.Icon = create("ImageLabel", {
			Parent = button,
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			Image = tab.IconAsset,
			ImageColor3 = Theme.Muted,
		})
	end

	local label = mkLabel({
		Parent = button,
		Position = UDim2.new(0, labelX, 0, 0),
		Size = UDim2.new(1, -labelX - 6, 1, 0),
		Text = tab.Name,
		Font = Theme.FontLabel,
		TextSize = 13,
		TextColor3 = Theme.Muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	tab.Button = button
	tab.Label = label

	local page = create("ScrollingFrame", {
		Name = "Page",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Muted,
		ScrollBarImageTransparency = 0.4,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		Visible = false,
		Parent = self.PageHolder,
	})
	create("UIListLayout", {
		Parent = page,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	})
	tab.Page = page

	table.insert(self.Tabs, tab)

	connect(button.MouseButton1Click, function()
		self:SelectTab(tab)
	end)
	connect(button.MouseEnter, function()
		if not tab._active then
			tween(button, TWEEN_INFO.Fast, { BackgroundTransparency = 0 })
		end
	end)
	connect(button.MouseLeave, function()
		if not tab._active then
			tween(button, TWEEN_INFO.Fast, { BackgroundTransparency = 1 })
		end
	end)

	if #self.Tabs == 1 then
		self:SelectTab(tab)
	else
		self:_applySearch()
	end
	return tab
end
--[[ Shared element helpers + basic elements ]]

TabObj.__index = TabObj

local function createCard(tab, height)
	local card = create("Frame", {
		Name = "Card",
		Size = UDim2.new(1, -4, 0, height),
		BackgroundColor3 = Theme.Card,
		-- Cards stay opaque on purpose: they sit directly behind text, and
		-- a translucent card over a bright game world made labels unreadable.
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Parent = tab.Page,
	})
	addCorner(card, Theme.CornerInner)
	local stroke = addStroke(card, Theme.CardStroke, 1, 0)
	bindTheme(card, "BackgroundColor3", "Card")
	bindTheme(stroke, "Color", "CardStroke")
	return card
end

local function hookHover(card, overlay)
	local stroke = card:FindFirstChildOfClass("UIStroke")
	local function enter()
		if card.Parent then
			tween(card, TWEEN_INFO.Fast, { BackgroundColor3 = Theme.CardHover })
			if stroke and stroke.Parent then
				tween(stroke, TWEEN_INFO.Fast, { Color = Theme.CardStroke:Lerp(Theme.Accent, 0.45) })
			end
		end
	end
	local function leave()
		if card.Parent then
			tween(card, TWEEN_INFO.Fast, { BackgroundColor3 = Theme.Card })
			if stroke and stroke.Parent then
				tween(stroke, TWEEN_INFO.Fast, { Color = Theme.CardStroke })
			end
		end
	end

	connect(card.MouseEnter, enter)
	connect(card.MouseLeave, leave)
	if overlay and overlay ~= card then
		connect(overlay.MouseEnter, enter)
		connect(overlay.MouseLeave, leave)
	end
end

local function register(tab, frame, name)
	tab.Order = tab.Order + 1
	frame.LayoutOrder = tab.Order
	local record = {
		Frame = frame,
		Name = tostring(name or ""),
		Page = tab.Page,
	}
	table.insert(tab.Elements, record)
	if tab.Window then
		tab.Window:_applySearch()
	end
	return record
end

local function cardText(card, text)
	return mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -16, 1, 0),
		Text = tostring(text or ""),
		Font = Theme.FontLabel,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
end

local function measureText(text, font, textSize, width)
	local ok, result = pcall(function()
		return TextService:GetTextSize(text or "", textSize, font, Vector2.new(width or 320, 10000))
	end)
	if ok and typeof(result) == "Vector2" then
		return result
	end
	return Vector2.new(0, textSize)
end

function TabObj:CreateSection(name)
	local title = tostring(name or "Section")
	local row = create("Frame", {
		Name = "Section",
		Size = UDim2.new(1, -4, 0, 22),
		BackgroundTransparency = 1,
		Parent = self.Page,
	})
	local sectionBar = create("Frame", {
		Size = UDim2.fromOffset(2, 11),
		Position = UDim2.new(0, 1, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Library._accent or Theme.Accent,
		BorderSizePixel = 0,
		Parent = row,
	})
	bindTheme(sectionBar, "BackgroundColor3", "Accent")
	mkLabel({
		Parent = row,
		Position = UDim2.new(0, 9, 0, 0),
		Size = UDim2.new(1, -9, 1, 0),
		Text = title,
		Font = Theme.FontTitle,
		TextSize = 11,
		TextColor3 = Theme.Muted,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	self.Order = self.Order + 1
	row.LayoutOrder = self.Order
	return row
end

function TabObj:CreateParagraph(opts)
	opts = opts or {}
	local titleText = tostring(opts.Title or "Paragraph")
	local contentText = tostring(opts.Content or "")

	local contentWidth = 320
	local measured = measureText(contentText, Theme.FontBody, 12, contentWidth)
	local bodyHeight = math.max(measured.Y, 16)
	local height = 8 + 16 + 4 + bodyHeight + 8

	local card = createCard(self, height)
	local titleLabel = mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 8),
		Size = UDim2.new(1, -16, 0, 16),
		Text = titleText,
		Font = Theme.FontTitle,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local bodyLabel = mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 28),
		Size = UDim2.new(1, -16, 0, bodyHeight),
		Text = contentText,
		Font = Theme.FontBody,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})

	local record = register(self, card, titleText)
	local obj = {}

	obj.Set = function(_, newTitle, newContent)
		if newTitle ~= nil then
			titleText = tostring(newTitle)
			titleLabel.Text = titleText
			record.Name = titleText
		end
		if newContent ~= nil then
			contentText = tostring(newContent)
			bodyLabel.Text = contentText
			local size = measureText(contentText, Theme.FontBody, 12, contentWidth)
			local newBodyHeight = math.max(size.Y, 16)
			bodyLabel.Size = UDim2.new(1, -16, 0, newBodyHeight)
			tween(card, TWEEN_INFO.Standard, {
				Size = UDim2.new(1, -4, 0, 8 + 16 + 4 + newBodyHeight + 8),
			})
		end
	end

	return obj
end

function TabObj:CreateLabel(text)
	local initial = text
	local wrap = false
	if type(text) == "table" then
		initial = text.Text or text.Name
		wrap = text.DoesWrap == true or text.Wrap == true
	end
	initial = tostring(initial or "Label")

	local row = create("Frame", {
		Name = "Label",
		Size = UDim2.new(1, -4, 0, 20),
		BackgroundTransparency = 1,
		Parent = self.Page,
	})
	local label = mkLabel({
		Parent = row,
		Position = UDim2.new(0, 2, 0, 0),
		Size = UDim2.new(1, -2, 1, 0),
		Text = initial,
		Font = Theme.FontBody,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextWrapped = wrap,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextTruncate = wrap and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd,
	})

	local function layout(value)
		if not wrap and not string.find(value, "\n", 1, true) then
			row.Size = UDim2.new(1, -4, 0, 20)
			return
		end
		local size = measureText(value, Theme.FontBody, 12, 320)
		local height = math.max(20, size.Y + 2)
		row.Size = UDim2.new(1, -4, 0, height)
		label.Size = UDim2.new(1, -2, 1, 0)
	end

	layout(initial)
	local record = register(self, row, initial)

	local obj = {}
	obj.Set = function(_, newText)
		if newText ~= nil then
			local value = tostring(newText)
			label.Text = value
			record.Name = value
			layout(value)
		end
	end
	obj.SetText = obj.Set
	return obj
end

-- Thin horizontal rule for grouping elements visually.
function TabObj:CreateDivider()
	local row = create("Frame", {
		Name = "Divider",
		Size = UDim2.new(1, -4, 0, 9),
		BackgroundTransparency = 1,
		Parent = self.Page,
	})
	local line = create("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.Divider,
		BorderSizePixel = 0,
		Parent = row,
	})
	bindTheme(line, "BackgroundColor3", "Divider")

	self.Order = self.Order + 1
	row.LayoutOrder = self.Order
	return row
end

function TabObj:CreateButton(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Button")
	local callback = opts.Callback

	local card = createCard(self, 34)

	local label = cardText(card, name)
	label.ZIndex = 2

	local arrow = mkLabel({
		Parent = card,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		Text = ">",
		Font = Theme.FontTitle,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	arrow.ZIndex = 2

	local button = mkButton({
		Parent = card,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 3,
	})
	attachRipple(button)
	hookHover(card, button)

	local scale = create("UIScale", { Parent = card, Scale = 1 })
	connect(button.InputBegan, function(input)
		if isPrimaryInput(input) then
			tween(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Scale = 0.98 })
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if isPrimaryInput(input) and scale.Parent then
			tween(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		end
	end)

	connect(button.MouseButton1Click, function()
		fire(callback)
	end)

	local record = register(self, card, name)
	local obj = {}
	obj.Set = function(_, newName)
		if newName ~= nil then
			local value = tostring(newName)
			label.Text = value
			record.Name = value
		end
	end
	return obj
end

function TabObj:CreateToggle(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Toggle")
	local callback = opts.Callback
	local flag = opts.Flag
	local state = opts.Default == true

	local card = createCard(self, 34)

	local label = cardText(card, name)
	label.Size = UDim2.new(1, -70, 1, 0)
	label.ZIndex = 2

	local track = create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(34, 18),
		BackgroundColor3 = Theme.Track,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = card,
	})
	addCorner(track, 9)
	local trackStroke = addStroke(track, Theme.InputStroke, 1, 0)
	bindTheme(track, "BackgroundColor3", "Track")
	bindTheme(trackStroke, "Color", "InputStroke")

	-- Gradient overlay for the active state (kept as a child so the knob
	-- renders cleanly on top of it).
	local trackFill = create("Frame", {
		Name = "ActiveFill",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = accentColor(),
		BackgroundTransparency = state and 0 or 1,
		BorderSizePixel = 0,
		Parent = track,
	})
	addCorner(trackFill, 9)
	addAccentGradient(trackFill, 0)
	bindTheme(trackFill, "BackgroundColor3", "Accent")

	local knob = create("Frame", {
		Name = "Knob",
		Position = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(14, 14),
		BackgroundColor3 = Color3.fromRGB(235, 235, 245),
		BorderSizePixel = 0,
		Parent = track,
	})
	addCorner(knob, 7)

	local hit = mkButton({
		Parent = card,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 3,
	})
	hookHover(card, hit)

	local function applyState(value, animate)
		state = value == true
		if animate then
			tween(track, TWEEN_INFO.Standard, {
				BackgroundColor3 = state and accentColor() or Theme.Track,
			})
			tween(trackFill, TWEEN_INFO.Standard, {
				BackgroundTransparency = state and 0 or 1,
			})
			tween(knob, TWEEN_INFO.Knob, {
				Position = state and UDim2.fromOffset(18, 2) or UDim2.fromOffset(2, 2),
			})
		else
			track.BackgroundColor3 = state and accentColor() or Theme.Track
			trackFill.BackgroundTransparency = state and 0 or 1
			knob.Position = state and UDim2.fromOffset(18, 2) or UDim2.fromOffset(2, 2)
		end
	end

	local function setValue(value)
		applyState(value, true)
		if flag then
			Library:_setFlag(flag, state)
		end
		fire(callback, state)
	end

	applyState(state, false)

	connect(hit.MouseButton1Click, function()
		setValue(not state)
	end)

	register(self, card, name)

	local obj = {}
	obj.Set = function(_, value)
		setValue(value)
	end
	obj.Get = function()
		return state
	end

	if flag then
		Library:_registerFlag(flag, {
			Set = function(_, value)
				setValue(value)
			end,
		}, state)
	end

	return obj
end
--[[ Slider ]]

function TabObj:CreateSlider(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Slider")
	local flag = opts.Flag
	local callback = opts.Callback

	local minValue = tonumber(opts.Min) or 0
	local maxValue = tonumber(opts.Max) or 100
	if maxValue <= minValue then
		maxValue = minValue + 1
	end
	local increment = tonumber(opts.Increment) or 1
	if increment <= 0 then
		increment = 1
	end
	local value = clamp(roundToIncrement(tonumber(opts.Default) or minValue, increment), minValue, maxValue)

	local card = createCard(self, 44)

	mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 5),
		Size = UDim2.new(1, -88, 0, 14),
		Text = name,
		Font = Theme.FontLabel,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local valueLabel = mkLabel({
		Parent = card,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 5),
		Size = UDim2.new(0, 70, 0, 14),
		Text = formatNumber(value),
		Font = Theme.FontBody,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
	})

	local track = create("Frame", {
		Name = "Track",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 6),
		BackgroundColor3 = Theme.Track,
		BorderSizePixel = 0,
		Parent = card,
	})
	addCorner(track, 3)
	bindTheme(track, "BackgroundColor3", "Track")

	local fill = create("Frame", {
		Name = "Fill",
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Library._accent or Theme.Accent,
		BorderSizePixel = 0,
		Parent = track,
	})
	addCorner(fill, 3)
	addAccentGradient(fill, 0)
	bindTheme(fill, "BackgroundColor3", "Accent")

	local knob = create("Frame", {
		Name = "Knob",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = Theme.White,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = track,
	})
	addCorner(knob, 6)
	local knobStroke = addStroke(knob, Library._accent or Theme.Accent, 2, 0)
	bindTheme(knobStroke, "Color", "Accent")

	local hit = mkButton({
		Parent = card,
		Position = UDim2.new(0, 6, 0, 22),
		Size = UDim2.new(1, -12, 0, 22),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 3,
	})
	hookHover(card, hit)

	local fillTween = nil
	local knobTween = nil

	local function updateVisual(v, animate)
		local pct = (v - minValue) / (maxValue - minValue)
		pct = clamp(pct, 0, 1)
		valueLabel.Text = formatNumber(v)
		if animate then
			if fillTween then
				fillTween:Cancel()
			end
			if knobTween then
				knobTween:Cancel()
			end
			fillTween = tween(fill, TWEEN_INFO.Slider, { Size = UDim2.fromScale(pct, 1) })
			knobTween = tween(knob, TWEEN_INFO.Slider, { Position = UDim2.new(pct, 0, 0.5, 0) })
		else
			fill.Size = UDim2.fromScale(pct, 1)
			knob.Position = UDim2.new(pct, 0, 0.5, 0)
		end
	end

	local function setValue(v, invoke)
		v = clamp(tonumber(v) or minValue, minValue, maxValue)
		v = clamp(roundToIncrement(v, increment), minValue, maxValue)
		value = v
		updateVisual(value, true)
		if flag then
			Library:_setFlag(flag, value)
		end
		if invoke ~= false then
			fire(callback, value)
		end
	end

	local function updateFromInput(input)
		local trackX = track.AbsolutePosition.X
		local trackWidth = track.AbsoluteSize.X
		if trackWidth <= 0 then
			return
		end
		local pct = clamp((input.Position.X - trackX) / trackWidth, 0, 1)
		setValue(minValue + (maxValue - minValue) * pct, true)
	end

	local dragging = false
	connect(hit.InputBegan, function(input)
		if isPrimaryInput(input) then
			dragging = true
			if self.Page then
				self.Page.ScrollingEnabled = false
			end
			updateFromInput(input)
		end
	end)
	connect(UserInputService.InputChanged, function(input)
		if not dragging then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch then
			updateFromInput(input)
		end
	end)
	connect(UserInputService.InputEnded, function(input)
		if isPrimaryInput(input) then
			dragging = false
			if self.Page then
				self.Page.ScrollingEnabled = true
			end
		end
	end)

	updateVisual(value, false)
	register(self, card, name)

	local obj = {}
	obj.Set = function(_, v)
		setValue(v, true)
	end
	obj.Get = function()
		return value
	end

	if flag then
		Library:_registerFlag(flag, {
			Set = function(_, v)
				setValue(v, true)
			end,
		}, value)
	end

	return obj
end

--[[ Dropdown ]]

function TabObj:CreateDropdown(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Dropdown")
	local multi = opts.Multi == true
	local flag = opts.Flag
	local callback = opts.Callback

	local options = {}
	for i, v in ipairs(opts.Options or {}) do
		options[i] = tostring(v)
	end

	local selected = nil
	if multi then
		selected = {}
		if type(opts.Default) == "table" then
			for _, v in ipairs(opts.Default) do
				selected[#selected + 1] = tostring(v)
			end
		elseif opts.Default ~= nil then
			selected[1] = tostring(opts.Default)
		end
	elseif opts.Default ~= nil then
		selected = tostring(opts.Default)
	end

	local open = false
	local card = createCard(self, 34)
	card.ClipsDescendants = true

	local header = mkButton({
		Parent = card,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 3,
	})
	hookHover(card, header)

	mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -194, 0, 34),
		Text = name,
		Font = Theme.FontLabel,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 2,
	})

	local valueLabel = mkLabel({
		Parent = card,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -36, 0, 17),
		Size = UDim2.new(0, 150, 0, 20),
		Text = "",
		Font = Theme.FontBody,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 2,
	})

	local chevron = create("Frame", {
		Name = "Chevron",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -16, 0, 17),
		Size = UDim2.fromOffset(10, 10),
		BackgroundTransparency = 1,
		ZIndex = 2,
		Parent = card,
	})
	create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(2.5, 5.5),
		Size = UDim2.fromOffset(6, 2),
		Rotation = 45,
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = chevron,
	})
	create("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(7.5, 5.5),
		Size = UDim2.fromOffset(6, 2),
		Rotation = -45,
		BackgroundColor3 = Theme.Muted,
		BorderSizePixel = 0,
		Parent = chevron,
	})

	local listHolder = create("CanvasGroup", {
		Name = "ListHolder",
		Position = UDim2.new(0, 0, 0, 34),
		Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1,
		GroupTransparency = 1,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 2,
		Parent = card,
	})

	local list = create("ScrollingFrame", {
		Name = "Options",
		Position = UDim2.new(0, 6, 0, 4),
		Size = UDim2.new(1, -12, 1, -8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 2,
		ScrollBarImageColor3 = Theme.Muted,
		ScrollBarImageTransparency = 0.4,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = listHolder,
	})
	create("UIListLayout", {
		Parent = list,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 2),
	})

	local buttonsByName = {}
	local setOpen

	local function optionExists(value)
		for _, option in ipairs(options) do
			if option == value then
				return true
			end
		end
		return false
	end

	local function isSelected(value)
		if multi then
			for _, item in ipairs(selected) do
				if item == value then
					return true
				end
			end
			return false
		end
		return selected == value
	end

	local function computeListHeight()
		local count = #options
		if count == 0 then
			return 34
		end
		local height = count * 26 + math.max(0, count - 1) * 2 + 8
		return math.min(height, 160)
	end

	local function updateValueText()
		if multi then
			local parts = {}
			for _, option in ipairs(options) do
				for _, item in ipairs(selected) do
					if item == option then
						parts[#parts + 1] = option
						break
					end
				end
			end
			if #parts == 0 then
				valueLabel.Text = "None"
				valueLabel.TextColor3 = Theme.Muted
			else
				valueLabel.Text = table.concat(parts, ", ")
				valueLabel.TextColor3 = Theme.Muted
			end
		else
			if selected and selected ~= "" then
				valueLabel.Text = selected
				valueLabel.TextColor3 = Theme.Muted
			else
				valueLabel.Text = "Select..."
				valueLabel.TextColor3 = Theme.Muted
			end
		end
	end

	local function updateVisuals()
		for option, entry in pairs(buttonsByName) do
			local isOn = isSelected(option)
			if entry.Button and entry.Button.Parent then
				entry.Button.BackgroundTransparency = isOn and 0.25 or 1
				entry.Button.BackgroundColor3 = accentSurfaceColor()
				entry.Label.TextColor3 = isOn and Theme.Text or Theme.Muted
				entry.Dot.Visible = isOn
			end
		end
	end
	bindThemeHook(updateVisuals)

	local function rebuild()
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("TextButton") or child:IsA("TextLabel") then
				child:Destroy()
			end
		end
		buttonsByName = {}

		if #options == 0 then
			mkLabel({
				Parent = list,
				Size = UDim2.new(1, 0, 0, 26),
				Text = "No options",
				Font = Theme.FontBody,
				TextSize = 12,
				TextColor3 = Theme.Muted,
				TextXAlignment = Enum.TextXAlignment.Center,
			})
			return
		end

		for index, option in ipairs(options) do
			local optionButton = mkButton({
				Parent = list,
				Size = UDim2.new(1, 0, 0, 26),
				BackgroundColor3 = accentColor(),
				BackgroundTransparency = 1,
				Text = "",
				LayoutOrder = index,
			})
			addCorner(optionButton, 4)

			local optionLabel = mkLabel({
				Parent = optionButton,
				Position = UDim2.new(0, 8, 0, 0),
				Size = UDim2.new(1, -26, 1, 0),
				Text = option,
				Font = Theme.FontBody,
				TextSize = 12,
				TextColor3 = Theme.Muted,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})

			local dot = create("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				Position = UDim2.new(1, -8, 0.5, 0),
				Size = UDim2.fromOffset(6, 6),
				BackgroundColor3 = Library._accent or Theme.Accent,
				BorderSizePixel = 0,
				Visible = false,
				Parent = optionButton,
			})
			addCorner(dot, 3)
			bindTheme(dot, "BackgroundColor3", "Accent")

			buttonsByName[option] = {
				Button = optionButton,
				Label = optionLabel,
				Dot = dot,
			}

			connect(optionButton.MouseEnter, function()
				tween(optionButton, TWEEN_INFO.Fast, {
					BackgroundTransparency = 0,
					BackgroundColor3 = Theme.CardHover,
				})
			end)
			connect(optionButton.MouseLeave, function()
				if not isSelected(option) then
					tween(optionButton, TWEEN_INFO.Fast, { BackgroundTransparency = 1 })
				else
					tween(optionButton, TWEEN_INFO.Fast, {
						BackgroundColor3 = accentSurfaceColor(),
						BackgroundTransparency = 0.25,
					})
				end
			end)

			connect(optionButton.MouseButton1Click, function()
				if multi then
					local found = nil
					for i, item in ipairs(selected) do
						if item == option then
							found = i
							break
						end
					end
					if found then
						table.remove(selected, found)
					else
						selected[#selected + 1] = option
					end
					updateValueText()
					updateVisuals()
					if flag then
						Library:_setFlag(flag, deepCopy(selected))
					end
					fire(callback, deepCopy(selected))
				else
					selected = option
					updateValueText()
					updateVisuals()
					setOpen(false)
					if flag then
						Library:_setFlag(flag, selected)
					end
					fire(callback, selected)
				end
			end)
		end
	end
--[[ Dropdown (continued) ]]

	setOpen = function(state)
		open = state == true
		local listHeight = computeListHeight()
		listHolder.Visible = true
		tween(listHolder, TWEEN_INFO.Smooth, {
			Size = UDim2.new(1, 0, 0, open and listHeight or 0),
			GroupTransparency = open and 0 or 1,
		})
		tween(card, TWEEN_INFO.Smooth, { Size = UDim2.new(1, -4, 0, 34 + (open and listHeight or 0)) })
		tween(chevron, TWEEN_INFO.Smooth, { Rotation = open and 180 or 0 })
		if not open then
			task.delay(0.3, function()
				if not open and listHolder.Parent then
					listHolder.Visible = false
				end
			end)
		end
	end

	connect(header.MouseButton1Click, function()
		setOpen(not open)
	end)

	local function commit(value)
		if flag then
			Library:_setFlag(flag, value)
		end
		fire(callback, value)
	end

	local function applyValue(value, invoke)
		if multi then
			local newSelected = {}
			if type(value) == "table" then
				for _, item in ipairs(value) do
					local text = tostring(item)
					if optionExists(text) then
						newSelected[#newSelected + 1] = text
					end
				end
			elseif value ~= nil then
				local text = tostring(value)
				if optionExists(text) then
					newSelected[1] = text
				end
			end
			selected = newSelected
			updateValueText()
			updateVisuals()
			if invoke then
				commit(deepCopy(selected))
			end
		else
			if value ~= nil then
				selected = tostring(value)
			else
				selected = nil
			end
			updateValueText()
			updateVisuals()
			if invoke then
				commit(selected)
			end
		end
	end

	rebuild()
	updateValueText()
	updateVisuals()
	register(self, card, name)

	local obj = {}
	obj.Set = function(_, value)
		applyValue(value, true)
	end
	obj.Get = function()
		if multi then
			return deepCopy(selected)
		end
		return selected
	end
	obj.Refresh = function(_, newOptions)
		local newList = {}
		for i, v in ipairs(newOptions or {}) do
			newList[i] = tostring(v)
		end
		options = newList

		if multi then
			local pruned = {}
			for _, item in ipairs(selected) do
				if optionExists(item) then
					pruned[#pruned + 1] = item
				end
			end
			selected = pruned
		elseif selected ~= nil and not optionExists(selected) then
			selected = nil
		end

		rebuild()
		updateValueText()
		updateVisuals()

		if open then
			local h = computeListHeight()
			tween(listHolder, TWEEN_INFO.Smooth, { Size = UDim2.new(1, 0, 0, h) })
			tween(card, TWEEN_INFO.Smooth, { Size = UDim2.new(1, -4, 0, 34 + h) })
		end
	end

	if flag then
		Library:_registerFlag(flag, {
			Set = function(_, value)
				applyValue(value, true)
			end,
		}, multi and deepCopy(selected) or (selected or ""))
	end

	return obj
end

--[[ Textbox ]]

function TabObj:CreateTextbox(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Textbox")
	local placeholder = tostring(opts.Placeholder or "Type here...")
	local flag = opts.Flag
	local callback = opts.Callback
	local value = ""
	if opts.Default ~= nil then
		value = tostring(opts.Default)
	end

	local card = createCard(self, 34)

	mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -178, 0, 34),
		Text = name,
		Font = Theme.FontLabel,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local holder = create("Frame", {
		Name = "Input",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(150, 22),
		BackgroundColor3 = Theme.Input,
		BorderSizePixel = 0,
		Parent = card,
	})
	addCorner(holder, 4)
	bindTheme(holder, "BackgroundColor3", "Input")
	local holderStroke = addStroke(holder, Theme.InputStroke, 1, 0)
	bindTheme(holderStroke, "Color", "InputStroke")
	hookHover(card, holder)

	local box = create("TextBox", {
		Name = "TextBox",
		Position = UDim2.new(0, 7, 0, 0),
		Size = UDim2.new(1, -14, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = value,
		PlaceholderText = placeholder,
		PlaceholderColor3 = Theme.Muted,
		TextColor3 = Theme.Text,
		TextSize = 12,
		Font = Theme.FontBody,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		TextEditable = true,
		Parent = holder,
	})

	local function commit()
		value = box.Text
		if flag then
			Library:_setFlag(flag, value)
		end
		fire(callback, value)
	end

	connect(box.Focused, function()
		tween(holderStroke, TWEEN_INFO.Fast, { Color = Library._accent or Theme.Accent, Transparency = 0 })
	end)
	connect(box.FocusLost, function()
		tween(holderStroke, TWEEN_INFO.Fast, { Color = Theme.InputStroke, Transparency = 0 })
		commit()
	end)

	register(self, card, name)

	local obj = {}
	obj.Set = function(_, text)
		if text ~= nil then
			value = tostring(text)
			box.Text = value
			if flag then
				Library:_setFlag(flag, value)
			end
			fire(callback, value)
		end
	end
	obj.Get = function()
		return box.Text
	end

	if flag then
		Library:_registerFlag(flag, {
			Set = function(_, text)
				if text ~= nil then
					value = tostring(text)
					box.Text = value
					Library:_setFlag(flag, value)
					fire(callback, value)
				end
			end,
		}, value)
	end

	return obj
end

--[[ Keybind ]]

function TabObj:CreateKeybind(opts)
	opts = opts or {}
	local name = tostring(opts.Name or "Keybind")
	local flag = opts.Flag
	local callback = opts.Callback
	local keyCode = Enum.KeyCode.RightShift
	local listening = false

	local card = createCard(self, 34)

	mkLabel({
		Parent = card,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -118, 0, 34),
		Text = name,
		Font = Theme.FontLabel,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local keyButton = mkButton({
		Parent = card,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(92, 22),
		BackgroundColor3 = Theme.Input,
		BackgroundTransparency = 0,
		Text = "",
	})
	bindTheme(keyButton, "BackgroundColor3", "Input")
	hookHover(card, keyButton)
	addCorner(keyButton, 4)
	local keyStroke = addStroke(keyButton, Theme.InputStroke, 1, 0)
	bindTheme(keyStroke, "Color", "InputStroke")
	local keyLabel = mkLabel({
		Parent = keyButton,
		Size = UDim2.fromScale(1, 1),
		Text = getKeyName(keyCode),
		Font = Theme.FontBody,
		TextSize = 11,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local function applyKey(code)
		if typeof(code) == "EnumItem" then
			keyCode = code
		elseif type(code) == "string" and code ~= "" then
			local ok, item = pcall(function()
				return Enum.KeyCode[code]
			end)
			if ok and item then
				keyCode = item
			end
		end
		keyLabel.Text = getKeyName(keyCode)
	end

	local function stopListening()
		listening = false
		keyLabel.Text = getKeyName(keyCode)
		keyLabel.TextColor3 = Theme.Muted
		keyStroke.Color = Theme.InputStroke
	end

	connect(keyButton.MouseButton1Click, function()
		if listening then
			stopListening()
		else
			listening = true
			keyLabel.Text = "Press key..."
			keyLabel.TextColor3 = Library._accent or Theme.Accent
			keyStroke.Color = Library._accent or Theme.Accent
		end
	end)

	connect(UserInputService.InputBegan, function(input, processed)
		if listening then
			if input.KeyCode ~= Enum.KeyCode.Unknown then
				keyCode = input.KeyCode
				stopListening()
				if flag then
					Library:_setFlag(flag, getKeyName(keyCode))
				end
				fire(callback, keyCode)
			end
			return
		end
		if processed then
			return
		end
		if input.KeyCode == keyCode then
			fire(callback)
		end
	end)

	if opts.Default ~= nil then
		applyKey(opts.Default)
	else
		applyKey(Enum.KeyCode.RightShift)
	end

	register(self, card, name)

	local obj = {}
	obj.Set = function(_, key)
		applyKey(key)
		if flag then
			Library:_setFlag(flag, getKeyName(keyCode))
		end
	end
	obj.Get = function()
		return keyCode
	end

	if flag then
		Library:_registerFlag(flag, {
			Set = function(_, key)
				applyKey(key)
				Library:_setFlag(flag, getKeyName(keyCode))
			end,
		}, getKeyName(keyCode))
	end

	return obj
end
--[[ Config section + window factory + destroy ]]

function Window:CreateAppearanceSection(tab)
	if not tab or self._appearanceBuilt then
		return tab
	end
	self._appearanceBuilt = true

	tab:CreateSection("UI Appearance")

	self._themeDropdown = tab:CreateDropdown({
		Name = "Theme",
		Options = Library:GetThemeNames(),
		Default = Library._themeName or "Sikat",
		Flag = "UI_Theme",
		Callback = function(value)
			if not self._syncingTheme then
				self:SetTheme(value)
			end
		end,
	})

	self._transparencySlider = tab:CreateSlider({
		Name = "Window Transparency",
		Min = 0,
		Max = 15,
		Default = math.floor((self._transparency or 0) * 100 + 0.5),
		Increment = 1,
		Flag = "UI_Transparency",
		Callback = function(value)
			if not self._syncingTransparency then
				self:SetTransparency((tonumber(value) or 0) / 100)
			end
		end,
	})

	return tab
end

function Window:CreateConfigManagerSection(tab)
	if not tab or self._configManagerBuilt then
		return tab
	end
	self._configManagerBuilt = true

	local configNameBox
	local configDropdown
	local savedLabel
	local autoLabel

	local function cleanName(text)
		text = tostring(text or "")
		text = string.gsub(text, "^%s+", "")
		text = string.gsub(text, "%s+$", "")
		if text == "" then
			return "default"
		end
		return text
	end

	local function typedName()
		if configNameBox then
			return cleanName(configNameBox:Get())
		end
		return "default"
	end

	local function selectedName()
		if configDropdown then
			local value = configDropdown:Get()
			if type(value) == "string" and value ~= "" then
				return value
			end
		end
		return typedName()
	end

	local function refresh()
		local names = Library:GetConfigs()
		if configDropdown then
			configDropdown:Refresh(names)
		end
		if savedLabel then
			savedLabel:Set("Saved Configs: " .. tostring(#names))
		end
		local autoName = Library:GetAutoLoad()
		if autoLabel then
			autoLabel:Set("Auto-Load: " .. (autoName or "None"))
		end
		return names
	end

	local function notify(title, content, duration)
		Library:Notify({
			Title = title,
			Content = content,
			Duration = duration or 2.5,
		})
	end

	tab:CreateSection("Configuration Manager")

	configNameBox = tab:CreateTextbox({
		Name = "Config Name",
		Placeholder = "Enter config name...",
	})

	tab:CreateButton({
		Name = "Create / Save Config",
		Callback = function()
			local name = typedName()
			if Library:SaveConfig(name) then
				refresh()
				if configDropdown then
					configDropdown:Set(name)
				end
				notify("Config Saved", 'Saved "' .. name .. '".')
			else
				notify("Save Failed", "Could not write the config file.", 3)
			end
		end,
	})

	configDropdown = tab:CreateDropdown({
		Name = "Select Config",
		Options = Library:GetConfigs(),
		Default = Library._configName or "default",
	})

	savedLabel = tab:CreateLabel("Saved Configs: " .. tostring(#Library:GetConfigs()))

	tab:CreateButton({
		Name = "Load Selected Config",
		Callback = function()
			local name = selectedName()
			if Library:LoadConfig(name) then
				refresh()
				notify("Config Loaded", 'Loaded "' .. name .. '".')
			else
				notify("Nothing To Load", 'No saved config named "' .. name .. '".', 3)
			end
		end,
	})

	tab:CreateButton({
		Name = "Delete Selected Config",
		Callback = function()
			local name = selectedName()
			if Library:DeleteConfig(name) then
				refresh()
				notify("Config Deleted", 'Removed "' .. name .. '".')
			else
				notify("Delete Failed", 'No saved config named "' .. name .. '".', 3)
			end
		end,
	})

	tab:CreateButton({
		Name = "Set as Auto-Load",
		Callback = function()
			local name = selectedName()
			if Library:SetAutoLoad(name) then
				refresh()
				notify("Auto-Load Set", '"' .. name .. '" will load automatically.')
			else
				notify("Auto-Load Failed", "Could not write autoload.txt.", 3)
			end
		end,
	})

	tab:CreateButton({
		Name = "Clear Auto-Load",
		Callback = function()
			Library:SetAutoLoad(nil)
			refresh()
			notify("Auto-Load Cleared", "No config will load automatically.")
		end,
	})

	autoLabel = tab:CreateLabel("Auto-Load: " .. (Library:GetAutoLoad() or "None"))

	tab:CreateToggle({
		Name = "Auto-Save Changes",
		Default = Library._autoSave,
		Flag = "Config_AutoSave",
		Callback = function(state)
			Library._autoSave = state == true
			if Library._autoSave and not Library._suppressSave then
				Library:SaveConfig(Library._configName or "default")
				refresh()
			end
		end,
	})

	refresh()
	return tab
end

function Window:CreateConfigSection(tab)
	if not tab then
		tab = self:CreateTab({ Name = "Config", Icon = "config" })
	end
	self:CreateAppearanceSection(tab)
	self:CreateConfigManagerSection(tab)
	return tab
end

function Window:Destroy()
	Library:Destroy()
end

function Library:CreateWindow(opts)
	opts = opts or {}
	if self._window then
		return self._window
	end
	if self._destroyed then
		return nil
	end

	self._accent = typeof(opts.Accent) == "Color3" and opts.Accent or nil
	self._configFolder = tostring(opts.ConfigFolder or "MyHubConfigs")
	self._autoSave = opts.AutoSave ~= false
	self._searchQuery = ""
	self._configName = "default"
	self._transparency = 0

	local preset = self:GetTheme(opts.Theme or "Sikat") or Library.Themes.Sikat
	applyPalette(paletteFrom(preset))
	if self._accent then
		Theme.Accent = self._accent
		Theme.SidebarActive = self._accent
		Theme.AccentSurface = self._accent:Lerp(Theme.Main, 0.68)
	end
	self._themeName = preset.Name

	local win = setmetatable({}, Window)
	win.Title = tostring(opts.Title or "My Hub")
	win.SubTitle = tostring(opts.SubTitle or "")
	win.Logo = tostring(opts.Logo or "")
	win._themeName = preset.Name
	win._transparency = 0
	self._window = win

	win:_build(opts)
	return win
end

function Library:Destroy()
	if self._destroyed then
		return
	end

	if self._autoSave then
		pcall(function()
			self:SaveConfig()
		end)
	end

	for i = #self.Connections, 1, -1 do
		local connection = self.Connections[i]
		pcall(function()
			connection:Disconnect()
		end)
		self.Connections[i] = nil
	end
	self.Connections = {}
	self.Flags = {}

	for gradient, connection in pairs(self._gradientAnims) do
		pcall(function()
			connection:Disconnect()
		end)
		self._gradientAnims[gradient] = nil
	end
	self._gradientAnims = {}
	self._themeBindings = {}
	self._themeHooks = {}
	self._transparencyBindings = {}

	if self._gui then
		pcall(function()
			self._gui:Destroy()
		end)
	end

	self._gui = nil
	self._notifyHolder = nil
	self._window = nil
	self._activeTab = nil
	self._searchQuery = ""
	self._destroyed = true
end

-- Expose the instance for consoles / other scripts (safe on every executor).
pcall(function()
	if typeof(getgenv) == "function" then
		getgenv().Library = Library
	end
end)

--[[ ==================== YOUR SCRIPT GOES HERE ====================

	Put your hub code in the blank space BELOW this comment block
	and ABOVE the final `return Library` line.

	`Library` is already in scope. Do NOT paste after `return Library`,
	and do NOT paste inside this comment block — code here is ignored.

	Example:
		local Window = Library:CreateWindow({ Title = "My Hub" })
		local Tab = Window:CreateTab({ Name = "Main", Icon = "home" })
		Tab:CreateButton({
			Name = "Hello",
			Callback = function()
				Library:Notify({ Title = "Hi", Content = "It works." })
			end,
		})

================================================================= ]]

-- ============ PASTE YOUR SCRIPT BELOW THIS LINE ============

-- ============ PASTE YOUR SCRIPT ABOVE THIS LINE ============

return Library
