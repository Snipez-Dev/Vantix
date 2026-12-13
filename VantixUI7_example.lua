local url = "https://raw.githubusercontent.com/Snipez-Dev/Vantix/refs/heads/main/VantixUI7.lua"

local VantixUI = loadstring(game:HttpGet(url))()

local Players    = game:GetService("Players")
local RunService = game:GetService("RunService")
local LP         = Players.LocalPlayer

local Window = VantixUI:CreateWindow({
	Title           = "VantixUI 7",
	Theme           = "Vantix",
	AccentColor     = Color3.fromRGB(145, 95, 255),
	LogoID          = 110034487018208,
	Size            = {820, 490},
	ProfileSubtitle = "Username",
})

Window:CreateTag("v7.0", Color3.fromRGB(145, 95, 255), nil, "sparkles")
Window:CreateTag("Cards + ESP", Color3.fromRGB(60, 160, 230), nil, "layout-grid")

Window:Notify({
	Title    = "VantixUI 7",
	Text     = "Card System & 3D ESP Preview loaded",
	Icon     = "check",
	Duration = 4,
})

local USE_ESP_PREVIEW = true -- Set to false to disable the ESP Preview panel

local Preview = USE_ESP_PREVIEW and Window:CreateESPPreview({
	Title        = "ESP Preview",
	Username     = "@" .. LP.Name,
	UserId       = LP.UserId,
	AutoRotate   = false,
	DragRotate   = true,
	Sticky       = true,
	Visible      = true,
	FollowWindow = true,
}) or nil

local Flags = {}

-- MAIN category
Window:AddCategory("Main")

local CombatTab = Window:AddTab({
	Title    = "Combat",
	Icon     = "crosshair",
	Subtitle = "Aimbot and combat features",
	Columns  = 2,
})

local AimbotCard = CombatTab:AddLeftCard("Aimbot", "crosshair")
local aimToggle = AimbotCard:AddToggle({
	Title    = "Enable Aimbot",
	Default  = false,
	Keybind  = Enum.KeyCode.F1,
	Callback = function(v) Flags.Aimbot = v end,
})
local aimHitbox = AimbotCard:AddDropdown({
	Title    = "Select Hitbox",
	Options  = {"Head", "UpperTorso", "HumanoidRootPart"},
	Default  = "Head",
	Callback = function(v) Flags.Hitbox = v end,
})
local aimFov = AimbotCard:AddSlider({
	Title    = "FOV",
	Min      = 10,
	Max      = 360,
	Default  = 30,
	ShowMax  = true,
	Callback = function(v) Flags.FOV = v end,
})
local aimSmooth = AimbotCard:AddSlider({
	Title    = "Smooth",
	Min      = 1,
	Max      = 10,
	Default  = 1,
	ShowMax  = true,
	Callback = function(v) Flags.Smooth = v end,
})
AimbotCard:AddToggle({
	Title   = "Hold To Aim",
	Default = false,
	Keybind = Enum.KeyCode.E,
	KeyMode = "Hold",
})
AimbotCard:AddToggle({
	Title   = "Show FOV Circle",
	Default = false,
	Keybind = Enum.KeyCode.F,
})
AimbotCard:AddToggle({
	Title   = "Visible Check",
	Default = false,
	Keybind = Enum.KeyCode.V,
})

local TriggerCard = CombatTab:AddRightCard("Trigger Bot", "zap")
local triggerToggle = TriggerCard:AddToggle({
	Title   = "Enable Triggerbot",
	Default = false,
	Keybind = Enum.KeyCode.T,
})
local triggerDelay = TriggerCard:AddSlider({
	Title    = "Trigger Delay",
	Min      = 0,
	Max      = 0.3,
	Default  = 0.05,
	Decimals = 2,
	ShowMax  = true,
	Callback = function(v) Flags.TriggerDelay = v end,
})

-- VISUALS category
Window:AddCategory("Visuals")

local VisualsTab = Window:AddTab({
	Title    = "Visuals",
	Icon     = "eye",
	Subtitle = "ESP elements synced live with the 3D preview",
	Columns  = 2,
})

local EspCard = VisualsTab:AddLeftCard("ESP Elements", "scan")
local espBox = EspCard:AddToggle({
	Title    = "Box ESP",
	Default  = true,
	Callback = function(on) if Preview then Preview:SetBox(on) end end,
})
local espBoxStyle = EspCard:AddDropdown({
	Title    = "Box Style",
	Options  = {"Full", "Corner"},
	Default  = "Full",
	Callback = function(style) if Preview then Preview:SetBox(nil, nil, style) end end,
})
local espBoxFill = EspCard:AddToggle({
	Title    = "Box Fill",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetBoxFill(on) end end,
})
local espName = EspCard:AddToggle({
	Title    = "Name ESP",
	Default  = true,
	Callback = function(on) if Preview then Preview:SetName(on) end end,
})
local espHealth = EspCard:AddToggle({
	Title    = "Health Bar",
	Default  = true,
	Callback = function(on) if Preview then Preview:SetHealthBar(on) end end,
})
local espDist = EspCard:AddToggle({
	Title    = "Distance",
	Default  = true,
	Callback = function(on) if Preview then Preview:SetDistance(on) end end,
})
local espTool = EspCard:AddToggle({
	Title    = "Held Tool",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetTool(on) end end,
})
local espSkel = EspCard:AddToggle({
	Title    = "Skeleton",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetSkeleton(on) end end,
})
local espHead = EspCard:AddToggle({
	Title    = "Head Dot",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetHeadDot(on) end end,
})
local espTracer = EspCard:AddToggle({
	Title    = "Tracers",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetTracer(on) end end,
})
local espChams = EspCard:AddToggle({
	Title    = "Chams",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetChams(on) end end,
})

local EspStyleCard = VisualsTab:AddRightCard("Preview & Colors", "palette")
EspStyleCard:AddToggle({
	Title    = "Show ESP Preview",
	Default  = USE_ESP_PREVIEW,
	Callback = function(on)
		if on and not Preview then
			Preview = Window:CreateESPPreview({
				Title = "ESP Preview", Username = "@" .. LP.Name, UserId = LP.UserId,
				Sticky = true, Visible = true, FollowWindow = true,
			})
		elseif Preview then
			Preview:SetVisible(on)
		end
	end,
})
EspStyleCard:AddToggle({
	Title    = "Auto Rotate Model",
	Default  = false,
	Callback = function(on) if Preview then Preview:SetAutoRotate(on) end end,
})
EspStyleCard:AddSlider({
	Title    = "Preview Health",
	Min      = 0,
	Max      = 100,
	Default  = 85,
	Suffix   = "%",
	ShowMax  = false,
	Callback = function(hp) if Preview then Preview:SetHealthBar(nil, hp) end end,
})
EspStyleCard:AddDivider()
EspStyleCard:AddColorPicker({
	Title    = "Box Color",
	Default  = Color3.fromRGB(255, 255, 255),
	Callback = function(col) if Preview then Preview:SetBox(nil, col) end end,
})
EspStyleCard:AddColorPicker({
	Title    = "Name Color",
	Default  = Color3.fromRGB(255, 255, 255),
	Callback = function(col) if Preview then Preview:SetName(nil, col) end end,
})
EspStyleCard:AddColorPicker({
	Title    = "Skeleton Color",
	Default  = Color3.fromRGB(255, 255, 255),
	Callback = function(col) if Preview then Preview:SetSkeleton(nil, col) end end,
})
EspStyleCard:AddColorPicker({
	Title    = "Tracer Color",
	Default  = Color3.fromRGB(145, 95, 255),
	Callback = function(col) if Preview then Preview:SetTracer(nil, col) end end,
})
EspStyleCard:AddColorPicker({
	Title    = "Chams Color",
	Default  = Color3.fromRGB(145, 95, 255),
	Callback = function(col) if Preview then Preview:SetChams(nil, col) end end,
})

-- Sync initial preview state
if Preview then
	Preview:Update({
		Box       = true,
		Name      = true,
		HealthBar = true,
		Distance  = true,
		TracerColor = Color3.fromRGB(145, 95, 255),
		ChamsFillColor = Color3.fromRGB(145, 95, 255),
	})
end

-- UTILITY category (multi-card columns + 4-column tab demo)
Window:AddCategory("Utility")

local SpooferTab = Window:AddTab({
	Title    = "Spoofer",
	Icon     = "user-cog",
	Subtitle = "Multiple stacked cards across columns",
	Columns  = 2,
})

local PlayerCard = SpooferTab:AddLeftCard("Player", "user")
PlayerCard:AddToggle({ Title = "Premium", Default = true })
PlayerCard:AddToggle({ Title = "Verified", Default = true })
PlayerCard:AddToggle({ Title = "Influencer", Default = false })
PlayerCard:AddInput({ Title = "Display Name", Default = LP.DisplayName })
PlayerCard:AddInput({ Title = "Username", Default = LP.Name })
PlayerCard:AddDropdown({ Title = "Platform", Options = {"Unchanged", "Desktop", "Mobile", "Console"}, Default = "Unchanged" })

local ServerCard = SpooferTab:AddLeftCard("Server", "server")
ServerCard:AddToggle({ Title = "Hide Region", Default = false })
ServerCard:AddButton({ Title = "Rejoin Server", Text = "Rejoin", Callback = function()
	Window:Notify({ Title = "Server", Text = "Rejoin triggered", Duration = 2 })
end })

local StatsCard = SpooferTab:AddRightCard("Statistics", "bar-chart-2")
StatsCard:AddSubheader("Career")
StatsCard:AddInput({ Title = "Level", Default = "100" })
StatsCard:AddInput({ Title = "Streak", Default = "67" })
StatsCard:AddInput({ Title = "Wins", Default = "1500" })
StatsCard:AddInput({ Title = "Kills", Default = "40000" })
StatsCard:AddSubheader("Scoreboard")
StatsCard:AddInput({ Title = "Eliminations", Default = "25" })
StatsCard:AddInput({ Title = "Deaths", Default = "0" })
StatsCard:AddInput({ Title = "Assists", Default = "10" })

local GridTab = Window:AddTab({
	Title    = "6 Cards Grid",
	Icon     = "layout-grid",
	Subtitle = "Up to 6 card columns per tab",
	Columns  = 6,
})

for i = 1, 6 do
	local c = GridTab:AddCard({ Title = "Card " .. i, Icon = "layers", Column = i })
	c:AddToggle({ Title = "Feature " .. i .. "A", Default = (i % 2 == 1) })
	c:AddToggle({ Title = "Feature " .. i .. "B", Default = false })
	c:AddSlider({ Title = "Value " .. i, Min = 0, Max = 100, Default = math.min(100, i * 15) })
	c:AddButton({ Title = "Run " .. i, Text = "Run", FullWidth = true, Callback = function()
		Window:Notify({ Title = "Card " .. i, Text = "Triggered", Duration = 2 })
	end })
end

-- SYSTEM category
Window:AddCategory("System")

local SettingsTab = Window:AddTab({
	Title    = "Settings",
	Icon     = "settings",
	Subtitle = "Themes, keybinds, and configurations",
	Columns  = 2,
})

local AppearanceCard = SettingsTab:AddLeftCard("Appearance & Menu", "swatch-book")
local themeNames = {}
for name in pairs(VantixUI.Themes) do
	table.insert(themeNames, name)
end
table.sort(themeNames)

AppearanceCard:AddDropdown({
	Title    = "Theme",
	Icon     = "swatch-book",
	Options  = themeNames,
	Default  = Window:GetTheme(),
	Callback = function(selected) Window:SetTheme(selected) end,
})
AppearanceCard:AddColorPicker({
	Title    = "Accent Color",
	Icon     = "droplet",
	Default  = Color3.fromRGB(145, 95, 255),
	Callback = function(col) VantixUI:SetAccentColor(col) end,
})
local openBtnToggle = AppearanceCard:AddOpenButtonToggle()
local toggleKeyDd = AppearanceCard:AddToggleKey()
AppearanceCard:AddDivider()
AppearanceCard:AddButton({
	Title    = "Unload UI",
	Icon     = "log-out",
	Text     = "Unload",
	Callback = function()
		if Preview then Preview:Destroy() end
		Window:Destroy()
	end,
})

local ConfigCard = SettingsTab:AddRightCard("Configuration", "save")
Window.ConfigManager:SetFolder("VantixUI7_Configs")
local cfg = Window.ConfigManager:CreateConfig("Default")
Window.ConfigManager:UseLast(cfg)
cfg:RegisterElement("Aimbot", aimToggle)
cfg:RegisterElement("Hitbox", aimHitbox)
cfg:RegisterElement("FOV", aimFov)
cfg:RegisterElement("Smooth", aimSmooth)
cfg:RegisterElement("Trigger", triggerToggle)
cfg:RegisterElement("TriggerDelay", triggerDelay)
cfg:RegisterElement("EspBox", espBox)
cfg:RegisterElement("EspBoxStyle", espBoxStyle)
cfg:RegisterElement("EspBoxFill", espBoxFill)
cfg:RegisterElement("EspName", espName)
cfg:RegisterElement("EspHealth", espHealth)
cfg:RegisterElement("EspDist", espDist)
cfg:RegisterElement("EspTool", espTool)
cfg:RegisterElement("EspSkel", espSkel)
cfg:RegisterElement("EspHead", espHead)
cfg:RegisterElement("EspTracer", espTracer)
cfg:RegisterElement("EspChams", espChams)
cfg:RegisterElement("OpenBtn", openBtnToggle)
cfg:RegisterElement("ToggleKey", toggleKeyDd)
Window.ConfigManager:AddConfigSection(ConfigCard, cfg)
ConfigCard:AddButton({
	Title    = "Save Config",
	Icon     = "save",
	Text     = "Save",
	FullWidth = true,
	Callback = function()
		cfg:Save()
		Window:Notify({ Title = "Config", Text = "Saved " .. cfg.Name, Duration = 2 })
	end,
})

cfg:Load()
