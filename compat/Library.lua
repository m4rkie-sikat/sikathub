--[[ =====================================================================
    compat/Library.lua
    Obsidian -> Sikat Library compatibility layer.

    The hub loader rewrites every
        https://raw.githubusercontent.com/deividcomsono/Obsidian/main/
    URL in a game script to
        https://raw.githubusercontent.com/m4rkie-sikat/sikathub/refs/heads/main/compat/
    so the script's normal `loadstring(game:HttpGet(repo .. "Library.lua"))()`
    call lands here instead of the real Obsidian. This file loads the Sikat
    UI library and returns an object that speaks the subset of the Obsidian
    API the game scripts actually use.

    Nothing in the game scripts has to change.
===================================================================== ]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")

local DEFAULT_LIBRARY_URL = "https://raw.githubusercontent.com/m4rkie-sikat/sikathub/refs/heads/main/library.lua"

local function genv()
	return (typeof(getgenv) == "function" and getgenv()) or _G
end

local function fetchText(url)
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if not ok or type(body) ~= "string" or body == "" then
		ok, body = pcall(function()
			return game:HttpGetAsync(url)
		end)
	end
	if not ok or type(body) ~= "string" or body == "" then
		return nil
	end
	return body
end

-- Test hook: a preloaded library can be injected instead of downloading it.
local NewLibrary = genv().SikatPreloadedLibrary
genv().SikatPreloadedLibrary = nil

if not NewLibrary then
	local url = genv().SIKAT_LIBRARY_URL or DEFAULT_LIBRARY_URL
	local source = fetchText(url)
	if not source then
		error("[SikatCompat] could not download the Sikat library: " .. tostring(url))
	end
	local chunk, compileError = loadstring(source, "=sikat_library")
	if not chunk then
		error("[SikatCompat] library syntax error: " .. tostring(compileError))
	end
	NewLibrary = chunk()
end

if type(NewLibrary) ~= "table" or type(NewLibrary.CreateWindow) ~= "function" then
	error("[SikatCompat] the Sikat library did not return a usable table")
end

local function gameLabel()
	local cached = genv().SIKAT_GAME_NAME
	if type(cached) == "string" and cached ~= "" then
		return cached
	end

	local name
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
		name = info.Name
	end
	if not name then
		ok, info = pcall(function()
			return MarketplaceService:GetProductInfo(game.GameId)
		end)
		if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
			name = info.Name
		end
	end
	name = name or "Roblox"
	genv().SIKAT_GAME_NAME = name
	return name
end

-- Obsidian tab icon names -> Sikat icon keys.
local TAB_ICONS = {
	home = "home",
	["shopping-cart"] = "folder",
	["layout-dashboard"] = "misc",
	wrench = "settings",
	settings = "settings",
	["person-standing"] = "user",
	gift = "star",
	store = "folder",
	building = "map",
	map = "map",
	info = "info",
	eye = "eye",
	zap = "bolt",
	star = "star",
	["map-pin"] = "map",
	["bar-chart-3"] = "misc",
	bell = "info",
	calendar = "star",
	["calendar-check"] = "star",
	gauge = "misc",
	gem = "star",
	globe = "map",
	hand = "user",
	menu = "misc",
	move = "map",
	navigation = "map",
	["scroll-text"] = "info",
	utensils = "flame",
	["shopping-cart"] = "folder",
	flag = "shield",
	calculator = "misc",
	briefcase = "folder",
	["circle-arrow-up"] = "star",
	list = "misc",
	activity = "misc",
	sparkles = "star",
	dices = "star",
	sun = "flame",
	phone = "misc",
	landmark = "folder",
	["map-pin"] = "map",
}

local function iconKey(name)
	if type(name) ~= "string" then
		return nil
	end
	return TAB_ICONS[string.lower(name)] or "misc"
end

local function copyList(value)
	local list = {}
	if type(value) == "table" then
		if value[1] ~= nil then
			for _, item in ipairs(value) do
				list[#list + 1] = tostring(item)
			end
		else
			for key, on in pairs(value) do
				if on == true then
					list[#list + 1] = tostring(key)
				end
			end
		end
	end
	return list
end

local function listToMap(list)
	local map = {}
	for _, item in ipairs(list or {}) do
		map[tostring(item)] = true
	end
	return map
end

local Options = {}
local Library = {}
Library.Options = Options
Library.Toggles = setmetatable({}, { __index = Options })
Library.Flags = NewLibrary.Flags
Library.NewLibrary = NewLibrary
Library._unloadHooks = {}

local function optionFor(flag, obj, kind)
	local opt = {
		_obj = obj,
		_flag = flag,
		Kind = kind,
	}

	function opt:SetValue(value)
		if kind == "multi" then
			obj:Set(copyList(value))
		else
			obj:Set(value)
		end
		return opt
	end
	opt.Set = opt.SetValue

	function opt:GetValue()
		local entry = NewLibrary.Flags[flag]
		if entry ~= nil then
			return entry.Value
		end
		if obj.Get then
			return obj:Get()
		end
		return nil
	end
	opt.Get = opt.GetValue

	function opt:GetActiveValues()
		local entry = NewLibrary.Flags[flag]
		local value = entry and entry.Value
		if value == nil and obj.Get then
			value = obj:Get()
		end
		return copyList(value)
	end

	if kind == "dropdown" or kind == "multi" then
		function opt:SetValues(values)
			local list = {}
			if type(values) == "table" then
				if values[1] ~= nil then
					for _, item in ipairs(values) do
						list[#list + 1] = tostring(item)
					end
				else
					for key in pairs(values) do
						list[#list + 1] = tostring(key)
					end
				end
			end
			obj:Refresh(list)
			return opt
		end
	end

	return setmetatable(opt, {
		__index = function(_, key)
			if key == "Value" then
				local entry = NewLibrary.Flags[flag]
				local value = entry and entry.Value
				if value == nil and obj.Get then
					value = obj:Get()
				end
				if kind == "multi" then
					return listToMap(copyList(value))
				end
				return value
			end
			return nil
		end,
	})
end

local TabWrapper = {}
TabWrapper.__index = TabWrapper

local GroupWrapper = {}
GroupWrapper.__index = GroupWrapper

local function registerOption(flag, wrapper)
	if type(flag) == "string" and flag ~= "" then
		Options[flag] = wrapper
	end
	return wrapper
end

function GroupWrapper:AddToggle(flag, opts)
	opts = opts or {}
	local obj = self.Tab:CreateToggle({
		Name = tostring(opts.Text or opts.Name or flag or "Toggle"),
		Default = opts.Default == true,
		Flag = flag,
		Callback = opts.Callback,
	})
	return registerOption(flag, optionFor(flag, obj, "toggle"))
end

function GroupWrapper:AddSlider(flag, opts)
	opts = opts or {}
	local rounding = tonumber(opts.Rounding) or 0
	local increment = 10 ^ (-rounding)
	local obj = self.Tab:CreateSlider({
		Name = tostring(opts.Text or opts.Name or flag or "Slider"),
		Min = tonumber(opts.Min) or 0,
		Max = tonumber(opts.Max) or 100,
		Default = tonumber(opts.Default) or tonumber(opts.Min) or 0,
		Increment = increment,
		Flag = flag,
		Callback = opts.Callback,
	})
	return registerOption(flag, optionFor(flag, obj, "slider"))
end

function GroupWrapper:AddDropdown(flag, opts)
	opts = opts or {}
	local values = opts.Values or opts.Options or {}
	if type(values) == "function" then
		local ok, result = pcall(values)
		values = ok and result or {}
	end
	local multi = opts.Multi == true
	local userCallback = opts.Callback

	local obj = self.Tab:CreateDropdown({
		Name = tostring(opts.Text or opts.Name or flag or "Dropdown"),
		Options = values,
		Default = opts.Default,
		Multi = multi,
		Flag = flag,
		Callback = function(value)
			if not userCallback then
				return
			end
			if multi then
				userCallback(listToMap(copyList(value)))
			else
				userCallback(value)
			end
		end,
	})
	return registerOption(flag, optionFor(flag, obj, multi and "multi" or "dropdown"))
end

function GroupWrapper:AddButton(opts)
	opts = opts or {}
	self.Tab:CreateButton({
		Name = tostring(opts.Text or opts.Name or "Button"),
		Callback = opts.Func or opts.Callback,
	})
	return self
end

function GroupWrapper:AddInput(flag, opts)
	opts = opts or {}
	local obj = self.Tab:CreateTextbox({
		Name = tostring(opts.Text or opts.Name or flag or "Input"),
		Placeholder = opts.Placeholder,
		Default = opts.Default,
		Flag = flag,
		Callback = opts.Callback,
	})
	return registerOption(flag, optionFor(flag, obj, "textbox"))
end

function GroupWrapper:AddKeyPicker(flag, opts)
	opts = opts or {}
	local obj = self.Tab:CreateKeybind({
		Name = tostring(opts.Text or opts.Name or flag or "Keybind"),
		Default = opts.Default or "RightShift",
		Flag = flag,
		Callback = opts.Callback or function()
			if Library.Window then
				Library.Window:Toggle()
			end
		end,
	})
	return registerOption(flag, optionFor(flag, obj, "keybind"))
end

function GroupWrapper:AddLabel(text, opts)
	local visible = text
	local wrap = false
	if type(text) == "table" then
		opts = text
		visible = text.Text or text.Name
	end
	if type(opts) == "table" then
		visible = opts.Text or visible
		wrap = opts.DoesWrap == true or opts.Wrap == true
	elseif type(opts) == "string" then
		visible = opts
	end

	local obj = self.Tab:CreateLabel({
		Text = tostring(visible or "Label"),
		DoesWrap = wrap,
	})
	local wrapper = {}
	wrapper.Set = function(_, value)
		obj:Set(value)
	end
	wrapper.SetText = wrapper.Set
	wrapper.AddKeyPicker = function(_, flag, pickerOpts)
		return self:AddKeyPicker(flag, pickerOpts)
	end
	return wrapper
end

function GroupWrapper:AddDivider()
	self.Tab:CreateDivider()
	return self
end

function TabWrapper:AddGroupbox(opts)
	if type(opts) == "string" then
		opts = { Name = opts }
	end
	opts = opts or {}
	local group = setmetatable({
		Tab = self.Tab,
		Window = self.Window,
		Name = tostring(opts.Name or "Group"),
	}, GroupWrapper)
	self.Tab:CreateSection(group.Name)
	return group
end

function TabWrapper:AddDivider()
	self.Tab:CreateDivider()
	return self
end

local WindowWrapper = {}
WindowWrapper.__index = WindowWrapper

function WindowWrapper:AddTab(name, icon)
	local tab = self.Window:CreateTab({
		Name = tostring(name or "Tab"),
		Icon = iconKey(icon),
	})
	return setmetatable({ Tab = tab, Window = self.Window }, TabWrapper)
end

function WindowWrapper:SelectTab(tab)
	if type(tab) == "table" and tab.Tab then
		self.Window:SelectTab(tab.Tab)
	end
end

function Library:CreateWindow(opts)
	opts = opts or {}
	local win = NewLibrary:CreateWindow({
		Title = genv().SIKAT_TITLE or opts.Title or "Sikat Hub",
		SubTitle = gameLabel(),
		Theme = genv().SIKAT_THEME or "Sikat",
		ConfigFolder = genv().SIKAT_CONFIG_FOLDER or "SikatHub",
		AutoSave = false,
		Width = 640,
		Height = 440,
	})

	Library.Window = win
	Library.NewWindow = win
	genv().SikatWindow = win

	return setmetatable({ Window = win }, WindowWrapper)
end

function Library:Notify(opts)
	opts = opts or {}
	return NewLibrary:Notify({
		Title = opts.Title or "Sikat Hub",
		Content = opts.Description or opts.Content or "",
		Duration = opts.Time or opts.Duration or 3,
	})
end

function Library:Toggle()
	if Library.Window then
		Library.Window:Toggle()
	end
end

function Library:OnUnload(fn)
	if type(fn) == "function" then
		table.insert(Library._unloadHooks, fn)
	end
end

function Library:Unload()
	for _, fn in ipairs(Library._unloadHooks) do
		pcall(fn)
	end
	Library._unloadHooks = {}
	pcall(function()
		NewLibrary:Destroy()
	end)
end

function Library:SetIconModule(module)
	Library.IconModule = module
end

function Library:GetWindow()
	return Library.Window
end

genv().SikatCompat = Library

return Library
