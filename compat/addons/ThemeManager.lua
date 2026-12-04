--[[ =====================================================================
    compat/addons/ThemeManager.lua
    Drop-in replacement for Obsidian's ThemeManager addon. Themes live in
    the Sikat library itself, so this only exposes ApplyToTab().
===================================================================== ]]

local function genv()
	return (typeof(getgenv) == "function" and getgenv()) or _G
end

local Manager = {}

function Manager:SetLibrary(library)
	self.Library = library
end

function Manager:SetFolder(folder)
	self._folder = tostring(folder or "")
end

function Manager:ApplyToTab(tab)
	local current = genv().SikatCompat
	if not current or not current.Window then
		return
	end
	local target = type(tab) == "table" and (tab.Tab or tab) or nil
	if not target then
		return
	end
	current.Window:CreateAppearanceSection(target)
end

function Manager:GetLibrary()
	return self.Library
end

genv().SikatThemeManager = Manager

return Manager
