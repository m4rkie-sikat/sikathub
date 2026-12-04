--[[ =====================================================================
    compat/addons/SaveManager.lua
    Drop-in replacement for Obsidian's SaveManager addon. It forwards the
    calls the game scripts make to the Sikat library's named config system.
===================================================================== ]]

local function genv()
	return (typeof(getgenv) == "function" and getgenv()) or _G
end

local compat = genv().SikatCompat
local Manager = {}
Manager._folder = nil

local function lib()
	local current = genv().SikatCompat
	if current then
		return current
	end
	return compat
end

function Manager:SetLibrary(library)
	self.Library = library
end

function Manager:SetFolder(folder)
	self._folder = tostring(folder or "")
	local current = lib()
	if current and current.NewLibrary and self._folder ~= "" then
		current.NewLibrary._configFolder = self._folder
	end
end

function Manager:SetIgnoreIndexes()
end

function Manager:IgnoreThemeSettings()
end

function Manager:BuildConfigSection(tab)
	local current = lib()
	if not current or not current.Window then
		return
	end
	local target = type(tab) == "table" and (tab.Tab or tab) or nil
	if not target then
		return
	end
	-- Give every hub the theme controls too; the library guards against
	-- adding the same section twice if ThemeManager runs afterwards.
	current.Window:CreateAppearanceSection(target)
	current.Window:CreateConfigManagerSection(target)
end

function Manager:LoadAutoloadConfig()
	local current = lib()
	if not current or not current.NewLibrary then
		return
	end
	return current.NewLibrary:LoadAutoConfig()
end

function Manager:Save(name)
	local current = lib()
	if not current or not current.NewLibrary then
		return false
	end
	return current.NewLibrary:SaveConfig(name)
end

function Manager:GetAutoloadConfig()
	local current = lib()
	if not current or not current.NewLibrary then
		return "none", false
	end
	local name = current.NewLibrary:GetAutoLoad()
	if name == nil or name == "" then
		return "none", false
	end
	return name, true
end

genv().SikatSaveManager = Manager

return Manager
