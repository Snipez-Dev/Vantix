local Players      = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local CoreGui      = game:GetService("CoreGui")
local HttpService  = game:GetService("HttpService")
local TextService  = game:GetService("TextService")

-- UI property writes and callbacks must keep the executor capability even when a toggle
-- is changed from a game callback running with lower thread identity.
local UI_THREAD_ENV = (type(getgenv) == "function") and getgenv() or nil
local UI_GET_IDENTITY = UI_THREAD_ENV and (UI_THREAD_ENV.getthreadidentity or UI_THREAD_ENV.get_thread_identity) or nil
local UI_SET_IDENTITY = UI_THREAD_ENV and (UI_THREAD_ENV.setthreadidentity or UI_THREAD_ENV.set_thread_identity or UI_THREAD_ENV.setidentity) or nil
local UI_START_IDENTITY = nil
if type(UI_GET_IDENTITY) == "function" then
	local okId, id = pcall(UI_GET_IDENTITY)
	if okId then UI_START_IDENTITY = id end
end

local function withUIMainIdentity(fn)
	if UI_START_IDENTITY == nil or type(UI_GET_IDENTITY) ~= "function" or type(UI_SET_IDENTITY) ~= "function" then
		return pcall(fn)
	end
	local okCur, current = pcall(UI_GET_IDENTITY)
	if not okCur or current == UI_START_IDENTITY then return pcall(fn) end
	local okSet = pcall(UI_SET_IDENTITY, UI_START_IDENTITY)
	if not okSet then return pcall(fn) end
	local ok, result = pcall(fn)
	pcall(UI_SET_IDENTITY, current)
	return ok, result
end

-- autoexec can run before LocalPlayer/camera exist
if not game:IsLoaded() then game.Loaded:Wait() end
local player = Players.LocalPlayer
while not player do
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	player = Players.LocalPlayer
end
local camera = workspace.CurrentCamera
while not camera do
	workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = workspace.CurrentCamera
end

local PACK_URL = "https://raw.githubusercontent.com/Snipez-Dev/Vantix/refs/heads/main/ui-assets/pack.json"
local CACHE = "VantixUI/assets1"
local canCustom = typeof(getcustomasset) == "function" and typeof(writefile) == "function"
	and typeof(readfile) == "function" and typeof(isfile) == "function"
	and typeof(isfolder) == "function" and typeof(makefolder) == "function"

local b64decode = (crypt and (crypt.base64decode or crypt.base64_decode)) or base64_decode
if typeof(b64decode) ~= "function" then
	local map = {}
	local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	for i = 1, 64 do map[chars:byte(i)] = i - 1 end
	b64decode = function(s)
		local out, n, bits, count = {}, 0, 0, 0
		for i = 1, #s do
			local v = map[s:byte(i)]
			if v then
				bits = bits * 64 + v
				count += 6
				if count >= 8 then
					count -= 8
					n += 1
					out[n] = string.char(math.floor(bits / 2 ^ count) % 256)
					bits = bits % 2 ^ count
				end
			end
		end
		return table.concat(out)
	end
end

local packData
local function packEntry(key)
	if packData == nil then
		packData = false
		local ok, raw = pcall(readfile, CACHE .. "/pack.json")
		if ok and type(raw) == "string" then
			local ok2, t = pcall(HttpService.JSONDecode, HttpService, raw)
			if ok2 and type(t) == "table" then packData = t end
		end
	end
	return packData and packData[key]
end

local imgCache = {}
local function customImage(key)
	local hit = imgCache[key]
	if hit ~= nil then return hit or nil end
	imgCache[key] = false
	if not key:match("^[%w_%-]+$") then return nil end
	local path = CACHE .. "/" .. key .. ".png"
	if not isfile(path) then
		local b64 = packEntry(key)
		if type(b64) ~= "string" then return nil end
		if not pcall(writefile, path, b64decode(b64)) then return nil end
	end
	local ok, asset = pcall(getcustomasset, path)
	if ok and type(asset) == "string" and asset ~= "" then
		imgCache[key] = asset
		return asset
	end
	return nil
end

local lucide, iconIndex = false, nil
if canCustom then
	pcall(function()
		if not isfolder("VantixUI") then makefolder("VantixUI") end
		if not isfolder(CACHE) then makefolder(CACHE) end
		local f = CACHE .. "/pack.json"
		if not isfile(f) then
			local body = game:HttpGet(PACK_URL)
			if type(body) == "string" and body:sub(1, 1) == "{" and #body > 10000 then writefile(f, body) end
		end
		lucide = isfile(f) and customImage("search") ~= nil
	end)
end
if not lucide then
	pcall(function()
		iconIndex = loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/Footagesus/Icons/refs/heads/main/lucide/dist/Icons.lua"))()
	end)
	if type(iconIndex) ~= "table" then iconIndex = nil end
	lucide = iconIndex ~= nil
end

local function getLucide(iconName, size)
	if not lucide or type(iconName) ~= "string" then return "" end
	if iconIndex then return iconIndex[iconName] or "" end
	return customImage(iconName) or ""
end

local function isMobile()
	local vp = camera.ViewportSize
	return UIS.TouchEnabled and not UIS.MouseEnabled or vp.X < 600
end

local LOGO_ASSET = "110034487018208"
local function assetImage(id)
	id = tostring(id)
	if id == LOGO_ASSET and canCustom then
		local a = customImage("_logo")
		if a then return a end
	end
	return "rbxassetid://"..id
end

local CORNER = 10
local RISKY  = Color3.fromRGB(235, 80, 80)
local BETA   = Color3.fromRGB(235, 190, 60)
local ROW_PAD = 12

local THEMES = {
	Vantix = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(18,  18,  18 ),
		surface  = Color3.fromRGB(24,  24,  24 ),
		raised   = Color3.fromRGB(30,  30,  30 ),
		border   = Color3.fromRGB(48,  48,  48 ),
		borderHi = Color3.fromRGB(60,  60,  60 ),
		muted    = Color3.fromRGB(120, 120, 120),
		sub      = Color3.fromRGB(160, 160, 160),
		text     = Color3.fromRGB(250, 250, 250),
		white    = Color3.fromRGB(255, 255, 255),
		logoTop  = Color3.fromRGB(210, 210, 210),
		logoMid  = Color3.fromRGB(155, 155, 155),
		logoBot  = Color3.fromRGB(90,  90,  90 ),
	},

	DeepVantix = {
		black    = Color3.fromRGB(0,   5,   15 ),
		bg       = Color3.fromRGB(8,   18,  38 ),
		surface  = Color3.fromRGB(12,  26,  52 ),
		raised   = Color3.fromRGB(18,  38,  72 ),
		border   = Color3.fromRGB(30,  60,  110),
		borderHi = Color3.fromRGB(50,  90,  150),
		muted    = Color3.fromRGB(80,  130, 180),
		sub      = Color3.fromRGB(120, 170, 220),
		text     = Color3.fromRGB(220, 240, 255),
		white    = Color3.fromRGB(150, 210, 255),
		logoTop  = Color3.fromRGB(100, 200, 255),
		logoMid  = Color3.fromRGB(60,  140, 220),
		logoBot  = Color3.fromRGB(20,  70,  150),
	},

	Christmas = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(10,  30,  14 ),
		surface  = Color3.fromRGB(15,  40,  18 ),
		raised   = Color3.fromRGB(100, 20,  20 ),
		border   = Color3.fromRGB(160, 30,  30 ),
		borderHi = Color3.fromRGB(200, 50,  50 ),
		muted    = Color3.fromRGB(170, 130, 100),
		sub      = Color3.fromRGB(210, 170, 130),
		text     = Color3.fromRGB(255, 240, 220),
		white    = Color3.fromRGB(255, 215, 0  ),  -- gold accent
		logoTop  = Color3.fromRGB(255, 60,  60 ),
		logoMid  = Color3.fromRGB(30,  160, 60 ),
		logoBot  = Color3.fromRGB(10,  80,  30 ),
	},

	Easter = {
		black    = Color3.fromRGB(40,  0,   60 ),
		bg       = Color3.fromRGB(42,  18,  60 ),
		surface  = Color3.fromRGB(55,  28,  78 ),
		raised   = Color3.fromRGB(80,  50,  110),
		border   = Color3.fromRGB(160, 100, 200),
		borderHi = Color3.fromRGB(200, 140, 240),
		muted    = Color3.fromRGB(190, 160, 210),
		sub      = Color3.fromRGB(220, 190, 240),
		text     = Color3.fromRGB(255, 245, 255),
		white    = Color3.fromRGB(255, 240, 100),  -- pastel yellow accent
		logoTop  = Color3.fromRGB(255, 180, 200),
		logoMid  = Color3.fromRGB(180, 120, 240),
		logoBot  = Color3.fromRGB(100, 50,  160),
	},

	Blood = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(14,  4,   4  ),
		surface  = Color3.fromRGB(22,  6,   6  ),
		raised   = Color3.fromRGB(50,  8,   8  ),
		border   = Color3.fromRGB(100, 10,  10 ),
		borderHi = Color3.fromRGB(160, 20,  20 ),
		muted    = Color3.fromRGB(160, 80,  80 ),
		sub      = Color3.fromRGB(200, 110, 110),
		text     = Color3.fromRGB(255, 220, 220),
		white    = Color3.fromRGB(230, 30,  30 ),  -- blood-red accent
		logoTop  = Color3.fromRGB(220, 20,  20 ),
		logoMid  = Color3.fromRGB(140, 10,  10 ),
		logoBot  = Color3.fromRGB(60,  0,   0  ),
	},

	Camo = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(26,  30,  16 ),
		surface  = Color3.fromRGB(36,  42,  22 ),
		raised   = Color3.fromRGB(52,  62,  30 ),
		border   = Color3.fromRGB(80,  95,  45 ),
		borderHi = Color3.fromRGB(110, 130, 60 ),
		muted    = Color3.fromRGB(140, 160, 90 ),
		sub      = Color3.fromRGB(170, 190, 110),
		text     = Color3.fromRGB(230, 230, 200),
		white    = Color3.fromRGB(200, 220, 140),  -- khaki accent
		logoTop  = Color3.fromRGB(160, 200, 80 ),
		logoMid  = Color3.fromRGB(100, 130, 50 ),
		logoBot  = Color3.fromRGB(50,  70,  20 ),
	},

	VantixBlue = {
		black    = Color3.fromRGB(0,   10,  20 ),
		bg       = Color3.fromRGB(10,  30,  50 ),
		surface  = Color3.fromRGB(14,  40,  65 ),
		raised   = Color3.fromRGB(20,  60,  90 ),
		border   = Color3.fromRGB(30,  90,  130),
		borderHi = Color3.fromRGB(50,  120, 170),
		muted    = Color3.fromRGB(80,  160, 190),
		sub      = Color3.fromRGB(120, 190, 220),
		text     = Color3.fromRGB(220, 245, 255),
		white    = Color3.fromRGB(0,   210, 200),  -- teal accent
		logoTop  = Color3.fromRGB(0,   220, 210),
		logoMid  = Color3.fromRGB(0,   160, 180),
		logoBot  = Color3.fromRGB(0,   80,  120),
	},

	Neon = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(8,   6,   18 ),
		surface  = Color3.fromRGB(12,  10,  28 ),
		raised   = Color3.fromRGB(22,  16,  46 ),
		border   = Color3.fromRGB(80,  0,   160),
		borderHi = Color3.fromRGB(140, 0,   255),
		muted    = Color3.fromRGB(160, 80,  200),
		sub      = Color3.fromRGB(200, 120, 240),
		text     = Color3.fromRGB(240, 220, 255),
		white    = Color3.fromRGB(255, 0,   200),  -- hot-pink accent
		logoTop  = Color3.fromRGB(200, 0,   255),
		logoMid  = Color3.fromRGB(120, 0,   200),
		logoBot  = Color3.fromRGB(60,  0,   120),
	},

	Midnight = {
		black    = Color3.fromRGB(0,   0,   8  ),
		bg       = Color3.fromRGB(6,   6,   20 ),
		surface  = Color3.fromRGB(10,  10,  30 ),
		raised   = Color3.fromRGB(16,  16,  48 ),
		border   = Color3.fromRGB(40,  40,  100),
		borderHi = Color3.fromRGB(60,  60,  140),
		muted    = Color3.fromRGB(100, 100, 180),
		sub      = Color3.fromRGB(140, 140, 210),
		text     = Color3.fromRGB(220, 220, 255),
		white    = Color3.fromRGB(180, 180, 255),
		logoTop  = Color3.fromRGB(160, 160, 255),
		logoMid  = Color3.fromRGB(100, 100, 200),
		logoBot  = Color3.fromRGB(40,  40,  120),
	},

	RoseGold = {
		black    = Color3.fromRGB(20,  8,   12 ),
		bg       = Color3.fromRGB(32,  16,  20 ),
		surface  = Color3.fromRGB(44,  22,  28 ),
		raised   = Color3.fromRGB(70,  38,  46 ),
		border   = Color3.fromRGB(160, 90,  100),
		borderHi = Color3.fromRGB(200, 120, 130),
		muted    = Color3.fromRGB(200, 150, 155),
		sub      = Color3.fromRGB(230, 180, 185),
		text     = Color3.fromRGB(255, 235, 238),
		white    = Color3.fromRGB(255, 185, 140),  -- rose-gold accent
		logoTop  = Color3.fromRGB(255, 180, 130),
		logoMid  = Color3.fromRGB(200, 110, 100),
		logoBot  = Color3.fromRGB(120, 50,  60 ),
	},

	Light = {
		black    = Color3.fromRGB(220, 220, 220),
		bg       = Color3.fromRGB(245, 245, 248),
		surface  = Color3.fromRGB(235, 235, 240),
		raised   = Color3.fromRGB(210, 212, 220),
		border   = Color3.fromRGB(180, 182, 192),
		borderHi = Color3.fromRGB(140, 142, 155),
		muted    = Color3.fromRGB(110, 112, 125),
		sub      = Color3.fromRGB(70,  72,  85 ),
		text     = Color3.fromRGB(20,  20,  30 ),
		white    = Color3.fromRGB(50,  100, 220),  -- blue accent
		logoTop  = Color3.fromRGB(60,  80,  200),
		logoMid  = Color3.fromRGB(100, 120, 210),
		logoBot  = Color3.fromRGB(160, 175, 230),
	},

	MattVantix = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(10,  10,  10 ),
		surface  = Color3.fromRGB(14,  14,  14 ),
		raised   = Color3.fromRGB(20,  20,  20 ),
		border   = Color3.fromRGB(32,  32,  32 ),
		borderHi = Color3.fromRGB(42,  42,  42 ),
		muted    = Color3.fromRGB(115, 115, 115),
		sub      = Color3.fromRGB(145, 145, 145),
		text     = Color3.fromRGB(205, 205, 205),
		white    = Color3.fromRGB(175, 175, 175),  -- soft grey, no shine
		logoTop  = Color3.fromRGB(150, 150, 150),
		logoMid  = Color3.fromRGB(110, 110, 110),
		logoBot  = Color3.fromRGB(70,  70,  70 ),
	},

	Halloween = {
		black    = Color3.fromRGB(10,  4,   0  ),
		bg       = Color3.fromRGB(16,  10,  20 ),
		surface  = Color3.fromRGB(24,  14,  30 ),
		raised   = Color3.fromRGB(40,  22,  48 ),
		border   = Color3.fromRGB(80,  40,  90 ),
		borderHi = Color3.fromRGB(120, 60,  130),
		muted    = Color3.fromRGB(150, 120, 160),
		sub      = Color3.fromRGB(190, 160, 195),
		text     = Color3.fromRGB(255, 240, 225),
		white    = Color3.fromRGB(255, 130, 20 ),  -- pumpkin orange
		logoTop  = Color3.fromRGB(255, 170, 40 ),
		logoMid  = Color3.fromRGB(240, 100, 10 ),
		logoBot  = Color3.fromRGB(110, 40,  130),
	},

	Valentine = {
		black    = Color3.fromRGB(30,  0,   10 ),
		bg       = Color3.fromRGB(30,  10,  18 ),
		surface  = Color3.fromRGB(42,  14,  26 ),
		raised   = Color3.fromRGB(66,  22,  40 ),
		border   = Color3.fromRGB(130, 40,  75 ),
		borderHi = Color3.fromRGB(180, 60,  105),
		muted    = Color3.fromRGB(200, 140, 165),
		sub      = Color3.fromRGB(235, 175, 200),
		text     = Color3.fromRGB(255, 235, 242),
		white    = Color3.fromRGB(255, 80,  140),  -- pink red
		logoTop  = Color3.fromRGB(255, 150, 190),
		logoMid  = Color3.fromRGB(240, 60,  120),
		logoBot  = Color3.fromRGB(140, 20,  60 ),
	},

	Winter = {
		black    = Color3.fromRGB(5,   15,  30 ),
		bg       = Color3.fromRGB(14,  22,  34 ),
		surface  = Color3.fromRGB(20,  30,  46 ),
		raised   = Color3.fromRGB(32,  46,  66 ),
		border   = Color3.fromRGB(70,  95,  125),
		borderHi = Color3.fromRGB(110, 140, 175),
		muted    = Color3.fromRGB(140, 165, 190),
		sub      = Color3.fromRGB(185, 205, 225),
		text     = Color3.fromRGB(240, 248, 255),
		white    = Color3.fromRGB(190, 230, 255),  -- ice blue
		logoTop  = Color3.fromRGB(255, 255, 255),
		logoMid  = Color3.fromRGB(170, 215, 245),
		logoBot  = Color3.fromRGB(80,  130, 185),
	},

	["New Year"] = {
		black    = Color3.fromRGB(0,   0,   0  ),
		bg       = Color3.fromRGB(12,  12,  14 ),
		surface  = Color3.fromRGB(20,  20,  22 ),
		raised   = Color3.fromRGB(34,  32,  28 ),
		border   = Color3.fromRGB(80,  70,  45 ),
		borderHi = Color3.fromRGB(130, 110, 60 ),
		muted    = Color3.fromRGB(160, 150, 125),
		sub      = Color3.fromRGB(200, 190, 165),
		text     = Color3.fromRGB(255, 250, 235),
		white    = Color3.fromRGB(240, 200, 90 ),  -- champagne gold
		logoTop  = Color3.fromRGB(255, 235, 150),
		logoMid  = Color3.fromRGB(225, 180, 70 ),
		logoBot  = Color3.fromRGB(130, 95,  30 ),
	},

	["St Patrick"] = {
		black    = Color3.fromRGB(0,   15,  5  ),
		bg       = Color3.fromRGB(10,  24,  14 ),
		surface  = Color3.fromRGB(14,  34,  20 ),
		raised   = Color3.fromRGB(22,  54,  32 ),
		border   = Color3.fromRGB(45,  105, 60 ),
		borderHi = Color3.fromRGB(70,  150, 85 ),
		muted    = Color3.fromRGB(130, 175, 135),
		sub      = Color3.fromRGB(170, 215, 175),
		text     = Color3.fromRGB(235, 255, 235),
		white    = Color3.fromRGB(60,  220, 100),  -- clover green
		logoTop  = Color3.fromRGB(255, 215, 80 ),
		logoMid  = Color3.fromRGB(60,  200, 90 ),
		logoBot  = Color3.fromRGB(15,  100, 40 ),
	},

	Summer = {
		black    = Color3.fromRGB(0,   20,  30 ),
		bg       = Color3.fromRGB(10,  26,  34 ),
		surface  = Color3.fromRGB(14,  36,  46 ),
		raised   = Color3.fromRGB(22,  56,  68 ),
		border   = Color3.fromRGB(40,  110, 125),
		borderHi = Color3.fromRGB(60,  155, 170),
		muted    = Color3.fromRGB(130, 185, 190),
		sub      = Color3.fromRGB(175, 220, 222),
		text     = Color3.fromRGB(240, 255, 252),
		white    = Color3.fromRGB(255, 200, 60 ),  -- sun yellow
		logoTop  = Color3.fromRGB(255, 220, 90 ),
		logoMid  = Color3.fromRGB(255, 140, 70 ),
		logoBot  = Color3.fromRGB(20,  150, 170),
	},

	Autumn = {
		black    = Color3.fromRGB(20,  8,   0  ),
		bg       = Color3.fromRGB(26,  16,  10 ),
		surface  = Color3.fromRGB(36,  22,  14 ),
		raised   = Color3.fromRGB(58,  34,  20 ),
		border   = Color3.fromRGB(110, 65,  35 ),
		borderHi = Color3.fromRGB(155, 95,  50 ),
		muted    = Color3.fromRGB(180, 145, 115),
		sub      = Color3.fromRGB(215, 180, 145),
		text     = Color3.fromRGB(255, 242, 225),
		white    = Color3.fromRGB(225, 110, 40 ),  -- maple orange
		logoTop  = Color3.fromRGB(240, 180, 60 ),
		logoMid  = Color3.fromRGB(210, 90,  30 ),
		logoBot  = Color3.fromRGB(120, 40,  20 ),
	},
}

-- New Year's Eve look: fireworks behind the window in the neutral default colours. While active
-- it wins over theme and accent colours from scripts and configs. The requested theme name is
-- still remembered, so saved settings stay as they are.
-- getgenv().VantixSilvester = true / false (before loading) forces it on or off.
local Silvester = {
	endHour = 6, -- stays on into 1 January until this local hour
	panelTransparency = 0.36,
}
do
	local forced
	if type(getgenv) == "function" then forced = getgenv().VantixSilvester end
	if type(forced) == "boolean" then
		Silvester.active = forced
	else
		local now = os.date("*t")
		Silvester.active = (now.month == 12 and now.day == 31)
			or (now.month == 1 and now.day == 1 and now.hour < Silvester.endHour)
	end
end

local activeThemeName = "Vantix"
local K = {}
for k, v in pairs(THEMES.Vantix) do
	K[k] = v
end

local themeBuckets = {}
local themeCustom = {}
local updatersSincePrune = 0

local function pruneThemeUpdaters()
	for key, list in pairs(themeBuckets) do
		local n = 0
		for i = 1, #list do
			local item = list[i]
			local alive = false
			if item.inst then
				local ok, parent = pcall(function() return item.inst.Parent end)
				alive = ok and parent ~= nil
			end
			if alive then
				n += 1
				list[n] = item
			end
		end
		for i = n + 1, #list do list[i] = nil end
		if n == 0 then themeBuckets[key] = nil end
	end
	local n = 0
	for i = 1, #themeCustom do
		local item = themeCustom[i]
		local alive = false
		if not item.target then
			alive = true
		else
			local ok, parent = pcall(function() return item.target.Parent end)
			alive = ok and parent ~= nil
		end
		if alive then
			n += 1
			themeCustom[n] = item
		end
	end
	for i = n + 1, #themeCustom do themeCustom[i] = nil end
end

local function registerThemeProp(instObj, prop, colorKey)
	local bucket = themeBuckets[colorKey]
	if not bucket then
		bucket = {}
		themeBuckets[colorKey] = bucket
	end
	bucket[#bucket + 1] = { inst = instObj, prop = prop }
	updatersSincePrune += 1
	if updatersSincePrune >= 300 then
		updatersSincePrune = 0
		pruneThemeUpdaters()
	end
end

local function registerThemeUpdater(callback, targetInstance, skipInitial, keys)
	local keySet
	if type(keys) == "table" then
		keySet = {}
		for _, k in ipairs(keys) do keySet[k] = true end
	elseif type(keys) == "string" then
		keySet = { [keys] = true }
	end
	themeCustom[#themeCustom + 1] = { cb = callback, target = targetInstance, keys = keySet }
	updatersSincePrune += 1
	if updatersSincePrune >= 300 then
		updatersSincePrune = 0
		pruneThemeUpdaters()
	end
	if not skipInitial then pcall(callback) end
end

local dirtyThemeKeys
local allKeysFlag = false
local function refreshThemeUpdaters()
	local full = allKeysFlag or not dirtyThemeKeys
	local keys = dirtyThemeKeys
	dirtyThemeKeys = nil
	allKeysFlag = false

	if full then
		for key, bucket in pairs(themeBuckets) do
			local col = K[key]
			local n = 0
			for i = 1, #bucket do
				local item = bucket[i]
				if item.inst and item.inst.Parent then
					n += 1
					bucket[n] = item
					item.inst[item.prop] = col
				end
			end
			for i = n + 1, #bucket do bucket[i] = nil end
			if n == 0 then themeBuckets[key] = nil end
		end
	else
		for key in pairs(keys) do
			local bucket = themeBuckets[key]
			if bucket then
				local col = K[key]
				local n = 0
				for i = 1, #bucket do
					local item = bucket[i]
					if item.inst and item.inst.Parent then
						n += 1
						bucket[n] = item
						item.inst[item.prop] = col
					end
				end
				for i = n + 1, #bucket do bucket[i] = nil end
				if n == 0 then themeBuckets[key] = nil end
			end
		end
	end

	local n = 0
	for i = 1, #themeCustom do
		local item = themeCustom[i]
		if not item.target or item.target.Parent then
			n += 1
			themeCustom[n] = item
			if full or not item.keys then
				pcall(item.cb)
			else
				for k in pairs(keys) do
					if item.keys[k] then
						pcall(item.cb)
						break
					end
				end
			end
		end
	end
	for i = n + 1, #themeCustom do themeCustom[i] = nil end
end

-- several theme/accent changes in one frame (dragging the accent picker) only repaint once
local refreshQueued = false
local function queueThemeRefresh(keys)
	if keys == nil then
		allKeysFlag = true
		dirtyThemeKeys = nil
	elseif not allKeysFlag then
		dirtyThemeKeys = dirtyThemeKeys or {}
		for _, k in ipairs(keys) do dirtyThemeKeys[k] = true end
	end
	if refreshQueued then return end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		refreshThemeUpdaters()
	end)
end

local function setTheme(themeName)
	if not THEMES[themeName] then return end
	activeThemeName = themeName
	if Silvester.active then return end
	local theme = THEMES[themeName]
	for k, v in pairs(theme) do
		K[k] = v
	end
	queueThemeRefresh(nil)
end

local function shade(color, factor)
	local h, s, v = color:ToHSV()
	v = math.clamp(v * factor, 0, 1)
	if factor < 1 then s = math.clamp(s * 1.05, 0, 1) end
	return Color3.fromHSV(h, s, v)
end

local ACCENT_KEYS = { "white", "logoTop", "logoMid", "logoBot" }
local function setAccentColor(color)
	if Silvester.active or typeof(color) ~= "Color3" then return end
	if K.white == color and K.logoMid == color then return end
	K.white   = color
	K.logoTop = shade(color, 1.35)
	K.logoMid = color
	K.logoBot = shade(color, 0.55)
	queueThemeRefresh(ACCENT_KEYS)
end

-- random letters for ScreenGui names, so there is no fixed name to look for
local function randomName()
	local chars = {}
	for i = 1, math.random(10, 16) do
		local r = math.random(1, 52)
		chars[i] = string.char(r <= 26 and 64 + r or 70 + r)
	end
	return table.concat(chars)
end

local function inst(cls, props, parent)
	local o = Instance.new(cls)
	for k,v in pairs(props or {}) do o[k]=v end
	if parent then o.Parent=parent end
	return o
end

local tweenInfos = {}
local function tw(obj, goals, t, style, dir)
	style = style or Enum.EasingStyle.Quint
	dir = dir or Enum.EasingDirection.Out
	local byStyle = tweenInfos[style]
	if not byStyle then byStyle = {}; tweenInfos[style] = byStyle end
	local byDir = byStyle[dir]
	if not byDir then byDir = {}; byStyle[dir] = byDir end
	local info = byDir[t]
	if not info then info = TweenInfo.new(t, style, dir); byDir[t] = info end
	return TweenService:Create(obj, info, goals)
end

local MOUSE1 = Enum.UserInputType.MouseButton1
local MOUSE_MOVE = Enum.UserInputType.MouseMovement
local TOUCH = Enum.UserInputType.Touch

local virtualCursorState = {
	locked = false,
	screenPos = Vector2.zero,
	guiPos = Vector2.zero,
}

-- global move/end listeners only exist while something is being dragged
local function trackDrag(onMove, onEnd, startInputObj)
	local startTouch = (startInputObj and startInputObj.UserInputType == TOUCH) and startInputObj or nil
	local moveConn, endConn
	local function stop()
		if not moveConn then return end
		moveConn:Disconnect()
		endConn:Disconnect()
		moveConn, endConn = nil, nil
		if onEnd then onEnd() end
	end
	moveConn = UIS.InputChanged:Connect(function(inp)
		local t = inp.UserInputType
		if t == MOUSE_MOVE then
			if virtualCursorState.locked then
				onMove({
					Position = Vector3.new(virtualCursorState.guiPos.X, virtualCursorState.guiPos.Y, 0),
					Delta = inp.Delta,
					UserInputType = t,
				})
			else
				onMove(inp)
			end
		elseif t == TOUCH and (not startTouch or inp == startTouch) then
			onMove(inp)
		end
	end)
	endConn = UIS.InputEnded:Connect(function(inp)
		local t = inp.UserInputType
		if t == MOUSE1 or (t == TOUCH and (not startTouch or inp == startTouch)) then
			stop()
		end
	end)
	return stop
end

local function rnd(p, r)
	return inst("UICorner",{CornerRadius=UDim.new(0,r or CORNER)},p)
end

local function pad(p,l,r,t,b)
	return inst("UIPadding",{
		PaddingLeft=UDim.new(0,l or 0), PaddingRight=UDim.new(0,r or 0),
		PaddingTop=UDim.new(0,t or 0),  PaddingBottom=UDim.new(0,b or 0),
	},p)
end

local function brd(p, col, thick)
	local colorKey = "border"
	local color = col
	if typeof(col) == "string" then
		colorKey = col
		color = nil
	end
	local stroke = inst("UIStroke",{
		Color=color or K[colorKey] or K.border, Thickness=thick or 1,
		ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
	},p)
	if not color then
		registerThemeProp(stroke, "Color", colorKey)
	end
	return stroke
end

local function frame(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	if not color and not colorKey and p.trans ~= 1 then
		colorKey = "surface"
	end
	local f = inst(p.class or "Frame",{
		BackgroundColor3       = color or (colorKey and K[colorKey]) or K.surface,
		BackgroundTransparency = p.trans  or 0,
		BorderSizePixel        = 0,
		Size                   = p.size   or UDim2.fromScale(1,1),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Frame",
		ZIndex                 = p.z      or 1,
		ClipsDescendants       = p.clip   or false,
	}, parent)
	if colorKey then
		registerThemeProp(f, "BackgroundColor3", colorKey)
	end
	return f
end

local function lbl(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	if not color and not colorKey then
		colorKey = "text"
	end
	local l = inst("TextLabel",{
		BackgroundTransparency = 1,
		AutoLocalize           = false,
		Font                   = p.font   or Enum.Font.BuilderSansMedium,
		Text                   = p.text   or "",
		TextColor3             = color or K[colorKey] or K.text,
		TextSize               = p.size   or 14,
		TextXAlignment         = p.xa     or Enum.TextXAlignment.Left,
		TextYAlignment         = p.ya     or Enum.TextYAlignment.Center,
		TextTransparency       = p.trans  or 0,
		TextWrapped            = p.wrap   or false,
		Size                   = p.sz     or UDim2.fromScale(1,1),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Lbl",
		ZIndex                 = p.z      or 2,
	}, parent)
	if colorKey then
		registerThemeProp(l, "TextColor3", colorKey)
	end
	return l
end

local function btn(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	local tcKey = p.tcKey
	local tc = p.tc
	if typeof(tc) == "string" then
		tcKey = tc
		tc = nil
	end
	if not color and not colorKey then
		colorKey = "raised"
	end
	if not tc and not tcKey then
		tcKey = "text"
	end
	local b = inst("TextButton",{
		BackgroundColor3       = color or K[colorKey] or K.raised,
		BackgroundTransparency = p.trans  or 0,
		BorderSizePixel        = 0,
		AutoLocalize           = false,
		Font                   = p.font   or Enum.Font.BuilderSansMedium,
		Text                   = p.text   or "",
		TextColor3             = tc or K[tcKey] or K.text,
		TextSize               = p.size   or 14,
		TextXAlignment         = p.xa     or Enum.TextXAlignment.Center,
		AutoButtonColor        = false,
		Size                   = p.sz     or UDim2.new(0,80,0,34),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Btn",
		ZIndex                 = p.z      or 3,
	}, parent)
	local watchKeys = (colorKey == "white" or tcKey == "white" or p.dynamicTheme) and { colorKey, tcKey, "white", "black", "sub", "raised", "bg" } or { colorKey, tcKey }
	registerThemeUpdater(function()
		local activeColorKey = b:GetAttribute("colorKey") or colorKey
		local activeTcKey = b:GetAttribute("tcKey") or tcKey
		if not b:GetAttribute("Hovered") then
			b.BackgroundColor3 = K[activeColorKey]
			b.TextColor3 = K[activeTcKey]
		end
	end, b, true, watchKeys)
	return b
end

local function img(parent, p)
	local colorKey = p.colorKey
	local color = p.color
	if typeof(color) == "string" then
		colorKey = color
		color = nil
	end
	if not color and not colorKey then
		colorKey = "text"
	end
	local i = inst("ImageLabel",{
		BackgroundTransparency = 1,
		Image                  = p.img    or "",
		ImageColor3            = color or K[colorKey] or K.text,
		Size                   = p.sz     or UDim2.fromScale(1,1),
		Position               = p.pos    or UDim2.fromScale(0,0),
		AnchorPoint            = p.anchor or Vector2.zero,
		Name                   = p.name   or "Img",
		ZIndex                 = p.z      or 2,
		ScaleType              = Enum.ScaleType.Fit,
	}, parent)
	if colorKey then
		registerThemeProp(i, "ImageColor3", colorKey)
	end
	return i
end

-- fireworks sky that sits behind the window content
do
	local MAX_PARTICLES = 640
	local STAR_COUNT = 46
	local WHITE = Color3.fromRGB(255, 255, 255)
	local SILVER = Color3.fromRGB(196, 196, 196)
	local SHADES = {
		WHITE,
		Color3.fromRGB(228, 228, 228),
		Color3.fromRGB(202, 202, 202),
		Color3.fromRGB(172, 172, 172),
	}
	local KINDS = { "peony", "peony", "ring", "willow", "crackle" }

	local function between(a, b)
		return a + math.random() * (b - a)
	end

	function Silvester.createSky(parent, zIndex)
		local sky = inst("CanvasGroup", {
			Name = "SilvesterSky", BackgroundTransparency = 1, BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), ZIndex = zIndex,
		}, parent)
		rnd(sky, CORNER)

		-- the gradient has to sit on a child, on the CanvasGroup it would tint the fireworks too
		local night = inst("Frame", {
			Name = "Night", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1), ZIndex = 1,
		}, sky)
		inst("UIGradient", { Rotation = 90, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0,    Color3.fromRGB(0,  0,  0 )),
			ColorSequenceKeypoint.new(0.62, Color3.fromRGB(10, 10, 10)),
			ColorSequenceKeypoint.new(1,    Color3.fromRGB(24, 24, 24)),
		}) }, night)

		local function dot(z, color)
			local f = inst("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0,
				BackgroundColor3 = color or WHITE, ZIndex = z,
			}, sky)
			rnd(f, 99)
			return f
		end

		local stars = {}
		for i = 1, STAR_COUNT do
			local f = dot(2)
			local d = math.random() < 0.8 and 1 or 2
			f.Size = UDim2.fromOffset(d, d)
			f.Position = UDim2.fromScale(math.random(), math.random() * 0.92)
			stars[i] = { f = f, base = between(0.4, 0.75), phase = between(0, 6.28), speed = between(0.8, 2.6) }
		end

		local live, pool, count = {}, {}, 0
		local rockets, flashes = {}, {}
		local nextLaunch, clock = 0, 0

		local function spawn(x, y, vx, vy, life, color, thick, stretch, drag, grav, twinkle)
			local p = table.remove(pool)
			if not p then
				if count >= MAX_PARTICLES then return end
				count += 1
				p = { f = dot(4) }
			end
			p.x, p.y, p.vx, p.vy = x, y, vx, vy
			p.age, p.life, p.thick, p.stretch = 0, life, thick, stretch
			p.drag, p.grav, p.twinkle = drag, grav, twinkle
			p.f.BackgroundColor3 = color
			p.f.BackgroundTransparency = 1
			p.f.Visible = true
			live[#live + 1] = p
		end

		local function place(f, x, y, vx, vy, thick, stretch)
			local len = math.clamp(math.sqrt(vx * vx + vy * vy) * stretch, thick, 24)
			f.Size = UDim2.fromOffset(len, thick)
			f.Rotation = math.deg(math.atan2(vy, vx))
			f.Position = UDim2.fromOffset(x, y)
		end

		local function flash(x, y, color, radius)
			local rings = {}
			for i = 1, 3 do
				local f = dot(3, color)
				f.Position = UDim2.fromOffset(x, y)
				f.Size = UDim2.fromOffset(0, 0)
				rings[i] = f
			end
			flashes[#flashes + 1] = { rings = rings, age = 0, life = 0.55, radius = radius }
		end

		local function burst(x, y, color, kind, s)
			flash(x, y, color, 84 * s)
			if kind == "ring" then
				for i = 1, 40 do
					local a = i / 40 * math.pi * 2
					spawn(x, y, math.cos(a) * 270 * s, math.sin(a) * 270 * s, between(1.1, 1.4), color, 3.6, 0.085, 2.1, 70 * s)
				end
				for i = 1, 18 do
					local a = i / 18 * math.pi * 2
					spawn(x, y, math.cos(a) * 130 * s, math.sin(a) * 130 * s, between(0.9, 1.2), WHITE, 3, 0.07, 2.1, 70 * s)
				end
			elseif kind == "willow" then
				for _ = 1, 44 do
					local a, v = between(0, math.pi * 2), between(70, 230) * s
					spawn(x, y, math.cos(a) * v, math.sin(a) * v - 25 * s, between(1.7, 2.5), SILVER, 2.8, 0.14, 1.5, 115 * s, true)
				end
			else
				local crackle = kind == "crackle"
				for _ = 1, 64 do
					-- projected sphere: dense at the rim, a few sparks near the centre
					local a, u = between(0, math.pi * 2), between(-1, 1)
					local v = math.sqrt(1 - u * u) * between(240, 310) * s
					local col = math.random() < 0.12 and WHITE or color
					spawn(x, y, math.cos(a) * v, math.sin(a) * v, between(1.1, 1.8), col, crackle and 3 or 3.6, 0.085, 2.1, 85 * s, crackle)
				end
			end
		end

		local function launch(w, h, s)
			local gravity = 420 * s
			local x = between(0.08, 0.92) * w
			local apex = between(0.12, 0.55) * h
			rockets[#rockets + 1] = {
				x = x, y = h + 6,
				vx = between(-28, 28) * s,
				vy = -math.sqrt(2 * gravity * (h + 6 - apex)),
				gravity = gravity, emit = 0,
				color = SHADES[math.random(#SHADES)],
				kind = KINDS[math.random(#KINDS)],
				f = dot(5),
			}
		end

		local function step(dt)
			local w, h = sky.AbsoluteSize.X, sky.AbsoluteSize.Y
			if w < 60 or h < 60 then return end
			dt = math.min(dt, 1 / 20)
			clock += dt
			local s = math.clamp(math.min(w, h) / 480, 0.55, 1.7)

			for _, star in ipairs(stars) do
				star.f.BackgroundTransparency = math.clamp(star.base + math.sin(clock * star.speed + star.phase) * 0.28, 0, 1)
			end

			nextLaunch -= dt
			if nextLaunch <= 0 then
				local room = math.clamp(math.floor(w / 110), 2, 7) - #rockets
				local salvo = math.random() < 0.2 and 3 or 1
				for _ = 1, math.min(room, salvo) do launch(w, h, s) end
				nextLaunch = between(0.2, 0.65)
			end

			for i = #rockets, 1, -1 do
				local r = rockets[i]
				r.vy += r.gravity * dt
				r.x += r.vx * dt
				r.y += r.vy * dt
				r.emit += dt
				if r.emit >= 0.022 then
					r.emit = 0
					spawn(r.x, r.y, between(-16, 16), between(10, 55), between(0.25, 0.5), SILVER, 2.6, 0.07, 2.5, 60)
				end
				if r.vy >= -40 * s then
					burst(r.x, r.y, r.color, r.kind, s)
					r.f:Destroy()
					table.remove(rockets, i)
				else
					place(r.f, r.x, r.y, r.vx, r.vy, 4, 0.045)
				end
			end

			for i = #flashes, 1, -1 do
				local fl = flashes[i]
				fl.age += dt
				local t = fl.age / fl.life
				if t >= 1 then
					for _, f in ipairs(fl.rings) do f:Destroy() end
					table.remove(flashes, i)
				else
					local grow = 0.3 + 0.7 * (1 - (1 - t) ^ 3)
					for n, f in ipairs(fl.rings) do
						local d = fl.radius * grow * n * 0.8
						f.Size = UDim2.fromOffset(d, d)
						local rest = 0.72 + n * 0.07
						f.BackgroundTransparency = rest + (1 - rest) * t
					end
				end
			end

			for i = #live, 1, -1 do
				local p = live[i]
				p.age += dt
				if p.age >= p.life then
					p.f.Visible = false
					live[i] = live[#live]
					live[#live] = nil
					pool[#pool + 1] = p
				else
					local damp = math.exp(-p.drag * dt)
					p.vx *= damp
					p.vy = p.vy * damp + p.grav * dt
					p.x += p.vx * dt
					p.y += p.vy * dt
					local t = p.age / p.life
					local alpha = t < 0.55 and 0 or (t - 0.55) / 0.45
					if p.twinkle and t > 0.45 then
						alpha = math.random() < 0.45 and 1 or alpha * 0.5
					end
					p.f.BackgroundTransparency = alpha
					place(p.f, p.x, p.y, p.vx, p.vy, p.thick, p.stretch)
				end
			end
		end

		local conn
		local pending = 0
		conn = RunService.Heartbeat:Connect(function(dt)
			if not sky.Parent then
				conn:Disconnect()
				return
			end
			local gui = sky:FindFirstAncestorOfClass("ScreenGui")
			if not (gui and gui.Enabled and parent.Visible) then return end
			-- 60 updates a second are plenty, faster clients would only redraw the sky more often
			pending += dt
			if pending < 1 / 62 then return end
			step(pending)
			pending = 0
		end)
		sky.Destroying:Connect(function() conn:Disconnect() end)
		return sky
	end
end

local function makeToggle(parent, initialState, guard)
	local state = initialState or false
	local TRACK_W, TRACK_H = 40, 22
	local KNOB   = 16

	local track = frame(parent,{
		name="Track", color=state and K.white or K.raised,
		size=UDim2.new(0,TRACK_W,0,TRACK_H),
		z=5,
	})
	rnd(track, 99)
	brd(track, "border", 1)

	local knob = frame(track,{
		name="Knob", color=state and K.black or K.white,
		size=UDim2.new(0,KNOB,0,KNOB),
		pos=UDim2.new(0, state and TRACK_W - KNOB - 3 or 3, 0.5, 0), anchor=Vector2.new(0,0.5),
		z=6,
	})
	rnd(knob,99)

	local changedEvent = Instance.new("BindableEvent")
	changedEvent.Parent = track

	local function update(s, animate)
		state = s
		local tx = s and TRACK_W-KNOB-3 or 3
		local tc = s and K.white or K.raised
		local kc = s and K.black or K.white
		withUIMainIdentity(function()
			if animate then
				tw(knob,{Position=UDim2.new(0,tx,0.5,0), BackgroundColor3=kc},0.18):Play()
				tw(track,{BackgroundColor3=tc},0.18):Play()
			else
				knob.Position=UDim2.new(0,tx,0.5,0)
				track.BackgroundColor3=tc
				knob.BackgroundColor3=kc
			end
		end)
	end

	registerThemeUpdater(function()
		update(state, false)
	end, track, true, { "white", "raised", "black" })

	local tb = inst("TextButton",{
		BackgroundTransparency=1, Text="",
		Size=UDim2.fromScale(1,1), ZIndex=7, AutoButtonColor=false,
	}, track)
	local function request(newState)
		local function commit()
			withUIMainIdentity(function()
				local okAnim = pcall(update, newState, true)
				if not okAnim then pcall(update, newState, false) end
				changedEvent:Fire(newState)
			end)
		end
		if newState and guard then
			withUIMainIdentity(function() guard(commit) end)
		else
			commit()
		end
	end
	tb.MouseButton1Click:Connect(function() request(not state) end)

	return { frame=track, set=update, changed=changedEvent.Event, getState=function() return state end, request=request }
end


local function makeSlider(parent, minV, maxV, defaultV, decimals)
	local val = defaultV or minV
	local TRACK_H = 5
	local KNOB_S  = 14
	local stepMul = decimals and (10 ^ decimals) or nil

	local changedEvent = Instance.new("BindableEvent")

	local wrap = frame(parent,{
		name="SliderWrap", color=K.surface, trans=1,
		size=UDim2.new(1,0,0,KNOB_S+14), z=5,
	})
	changedEvent.Parent = wrap

	local track = frame(wrap,{
		name="Track", colorKey="border",
		size=UDim2.new(1,-KNOB_S,0,TRACK_H),
		pos=UDim2.new(0,KNOB_S/2,0.5,0), anchor=Vector2.new(0,0.5), z=5,
	})
	rnd(track,99)

	local fill = frame(track,{
		name="Fill", colorKey="white",
		size=UDim2.new(0,0,1,0), clip=false, z=6,
	})
	rnd(fill,99)

	local knobF = frame(track,{
		name="Knob", colorKey="white",
		size=UDim2.new(0,KNOB_S,0,KNOB_S),
		pos=UDim2.new(0,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=7,
	})
	rnd(knobF,99)

	local function setValue(v, silent, fromDrag)
		local nv = math.clamp(v, minV, maxV)
		if stepMul then
			nv = math.round(nv * stepMul) / stepMul
		end
		-- dragging fires on every mouse move, skip when the value did not change
		if fromDrag and nv == val then return end
		val = nv
		local span = maxV - minV
		local pct = span ~= 0 and ((val - minV) / span) or 0
		fill.Size = UDim2.new(pct,0,1,0)
		knobF.Position = UDim2.new(pct, 0, 0.5, 0)
		if not silent then
			changedEvent:Fire(val)
		end
	end

	local dragging = false
	local dragTouch = nil
	local dragConns = {}
	local ib = inst("TextButton",{
		BackgroundTransparency=1, Text="",
		Size=UDim2.fromScale(1,1), ZIndex=8, AutoButtonColor=false,
	}, wrap)

	local function onInput(input)
		if not dragging then return end
		local abs = track.AbsolutePosition.X
		local sz  = track.AbsoluteSize.X
		if sz <= 0 then return end
		local pct = math.clamp((input.Position.X - abs) / sz, 0, 1)
		setValue(minV + pct*(maxV-minV), false, true)
	end

	local function knobScale(s) tw(knobF,{Size=UDim2.new(0,s,0,s)},0.12):Play() end
	ib.MouseEnter:Connect(function() if not dragging then knobScale(KNOB_S+3) end end)
	ib.MouseLeave:Connect(function() if not dragging then knobScale(KNOB_S) end end)

	local function stopDrag()
		dragging = false
		dragTouch = nil
		for _, c in ipairs(dragConns) do c:Disconnect() end
		table.clear(dragConns)
	end

	-- only listen to global input while dragging
	ib.InputBegan:Connect(function(inp)
		if inp.UserInputType==Enum.UserInputType.MouseButton1
		or inp.UserInputType==Enum.UserInputType.Touch then
			stopDrag()
			dragging=true
			dragTouch = inp.UserInputType == Enum.UserInputType.Touch and inp or nil
			knobScale(KNOB_S+5); onInput(inp)
			dragConns[1] = UIS.InputChanged:Connect(function(i)
				if i.UserInputType==Enum.UserInputType.MouseMovement
				or (i.UserInputType==Enum.UserInputType.Touch and (not dragTouch or i == dragTouch)) then
					onInput(i)
				end
			end)
			dragConns[2] = UIS.InputEnded:Connect(function(i)
				if i.UserInputType==Enum.UserInputType.MouseButton1
				or (i.UserInputType==Enum.UserInputType.Touch and (not dragTouch or i == dragTouch)) then
					stopDrag(); knobScale(KNOB_S)
				end
			end)
		end
	end)
	wrap.Destroying:Connect(stopDrag)

	setValue(defaultV or minV, true)

	return { frame=wrap, setValue=setValue, getValue=function() return val end, changed=changedEvent.Event }
end

local function sameList(a, b)
	if #a ~= #b then return false end
	for i = 1, #a do
		if a[i] ~= b[i] then return false end
	end
	return true
end

local function mountFloatingPopup(popup, anchor, getSize, onAutoClose)
	local followConn, destroyBound
	local cachedInset
	local function getInset(sg)
		if not sg or not sg.IgnoreGuiInset then return 0 end
		if cachedInset == nil then
			cachedInset = 0
			pcall(function() cachedInset = game:GetService("GuiService"):GetGuiInset().Y end)
		end
		return cachedInset
	end
	local function place()
		local sg = popup.Parent
		if not (sg and sg:IsA("ScreenGui")) then return end
		if not anchor.Parent or not anchor.Visible then
			if onAutoClose then onAutoClose() end
			return
		end
		local scroller = anchor:FindFirstAncestorOfClass("ScrollingFrame")
		local ap, as = anchor.AbsolutePosition, anchor.AbsoluteSize
		if scroller then
			local sp, ss = scroller.AbsolutePosition, scroller.AbsoluteSize
			local cy = ap.Y + as.Y * 0.5
			if cy < sp.Y or cy > sp.Y + ss.Y then
				if onAutoClose then onAutoClose() end
				return
			end
		end
		local popW, popH = getSize()
		local vp = camera.ViewportSize
		local insetY = getInset(sg)
		local x = math.clamp(ap.X + as.X - popW, 6, math.max(6, vp.X - popW - 6))
		local screenBottom = ap.Y + as.Y + insetY
		local screenTop = ap.Y + insetY
		local openUp = (screenBottom + 2 + popH > vp.Y - 6) and (screenTop - 2 - popH >= 6 or screenTop > vp.Y - screenBottom)
		local y = openUp and math.max(6, screenTop - popH - 2) or math.min(math.max(6, vp.Y - popH - 6), screenBottom + 2)
		popup.AnchorPoint = Vector2.zero
		popup.Position = UDim2.fromOffset(x, y)
	end
	return {
		attach = function()
			local sg = anchor:FindFirstAncestorOfClass("ScreenGui")
			if sg and popup.Parent ~= sg then
				popup.Parent = sg
				popup.ZIndex = 420
				if not destroyBound then
					destroyBound = true
					anchor.Destroying:Connect(function()
						if popup and popup.Parent then popup:Destroy() end
					end)
				end
			end
			place()
			if not followConn then
				followConn = anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
			end
		end,
		detach = function()
			if followConn then followConn:Disconnect(); followConn = nil end
		end,
		reposition = place,
	}
end

local function makeDropdown(parent, options, defaultIdx, onOpenStart, maxWidth)
	local lastOpts = table.clone(options)
	local selected = ""
	if type(defaultIdx) == "string" then
		for _, opt in ipairs(options) do
			if opt == defaultIdx then
				selected = opt
				break
			end
		end
		if selected == "" then
			selected = options[1] or ""
		end
	else
		selected = options[defaultIdx or 1] or options[1] or ""
	end
	local open = false
	local changedEvent = Instance.new("BindableEvent")

	local DROP_H = 28
	local MAX_W = maxWidth or 134
	local LIST_W = 104

	local function calcWidths(optsText)
		local headW = 96
		local popMaxW = 140
		pcall(function()
			for _, txt in ipairs(optsText) do
				local bHead = TextService:GetTextSize(txt, 12, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
				if bHead.X + 36 > headW then headW = bHead.X + 36 end
				local bPop = TextService:GetTextSize(txt, 13, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
				if bPop.X + 48 > popMaxW then popMaxW = bPop.X + 48 end
			end
			local b2 = TextService:GetTextSize(selected, 12, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
			if b2.X + 36 > headW then headW = b2.X + 36 end
			local b2Pop = TextService:GetTextSize(selected, 13, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
			if b2Pop.X + 48 > popMaxW then popMaxW = b2Pop.X + 48 end
		end)
		local listW = math.clamp(headW, 96, MAX_W)
		local vpMax = math.max(240, ((camera and camera.ViewportSize.X) or 1920) - 24)
		return listW, math.min(math.max(listW, popMaxW), vpMax)
	end
	local popW = 140
	LIST_W, popW = calcWidths(options)

	local wrap = frame(parent,{
		name="DropdownWrap", colorKey="bg", trans=1,
		size=UDim2.new(0,LIST_W,0,DROP_H), z=10,
	})
	changedEvent.Parent = wrap

	local header = btn(wrap,{
		name="DHead", text=selected, font=Enum.Font.BuilderSansMedium, size=12,
		colorKey="bg", tcKey="text", xa=Enum.TextXAlignment.Left,
		sz=UDim2.new(1,0,0,DROP_H), z=11,
	})
	header.TextTruncate = Enum.TextTruncate.AtEnd
	pad(header, 8, 22, 0, 0)
	rnd(header,6)
	brd(header,"border",1)

	local arrow
	if lucide then
		arrow = img(header,{
			name="Arr", img=getLucide("chevron-down", 16),
			colorKey="sub", sz=UDim2.new(0,14,0,14), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(0,0.5), z=12,
		})
	else
		arrow = lbl(header,{
			text="v", font=Enum.Font.BuilderSansBold, size=11, colorKey="sub",
			sz=UDim2.new(0,16,1,0), pos=UDim2.new(1,2,0,0), z=12,
			xa=Enum.TextXAlignment.Center,
		})
	end

	local listZ = 150
	local listFrame = inst("ScrollingFrame",{
		Name="DList", BackgroundColor3=K.raised, BorderSizePixel=0,
		Size=UDim2.new(0,popW,0,0), Position=UDim2.new(1,0,0,DROP_H+2), AnchorPoint=Vector2.new(1,0),
		ClipsDescendants=true, ZIndex=listZ,
		ScrollBarThickness=4, ScrollBarImageColor3=K.border,
		ScrollingDirection=Enum.ScrollingDirection.Y,
		CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y
	}, wrap)
	registerThemeProp(listFrame, "BackgroundColor3", "raised")
	registerThemeProp(listFrame, "ScrollBarImageColor3", "border")

	rnd(listFrame,8)
	local listStroke = brd(listFrame,"border",1)
	listFrame.Visible = false

	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Vertical,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0,0),
	}, listFrame)

	local floater
	local function closeList()
		open = false
		if floater then floater.detach() end
		tw(arrow,{Rotation=0},0.15,Enum.EasingStyle.Back):Play()
		tw(listStroke,{Transparency=1},0.13):Play()
		local t = tw(listFrame,{Size=UDim2.new(0,popW,0,0),BackgroundTransparency=1},0.13)
		t.Completed:Once(function() if not open then listFrame.Visible = false end end)
		t:Play()
	end
	floater = mountFloatingPopup(listFrame, wrap, function()
		return popW, math.min(210, #options * 30)
	end, closeList)

	-- option buttons are only built when opened for the first time or when the options list actually changes
	local dirty = true
	local optEntries = {}
	local function syncSelection()
		if dirty then return end
		for i = 1, #optEntries do
			local item = optEntries[i]
			local isSel = (item.opt == selected)
			item.check.Visible = isSel
			local tc = isSel and "white" or "sub"
			item.btn:SetAttribute("tcKey", tc)
			if not item.btn:GetAttribute("Hovered") then
				item.btn.TextColor3 = K[tc]
			end
		end
	end
	local function populateOptions()
		table.clear(optEntries)
		for _, c in ipairs(listFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for i, opt in ipairs(options) do
			local isSel = (opt == selected)
			local ob = btn(listFrame,{
				name="Opt_"..opt, text=opt, font=Enum.Font.BuilderSansMedium, size=13,
				colorKey="raised", tcKey=isSel and "white" or "sub", dynamicTheme=true,
				sz=UDim2.new(1,0,0,30), z=listZ+1,
				xa=Enum.TextXAlignment.Left,
			})
			ob:SetAttribute("tcKey", isSel and "white" or "sub")
			pad(ob,10,0,0,0)
			ob.LayoutOrder = i

			local check = lbl(ob, {
				name = "Check", text = "✓", font = Enum.Font.BuilderSansBold, size = 12, colorKey = "white",
				sz = UDim2.new(0, 20, 1, 0), pos = UDim2.new(1, -24, 0, 0), z = listZ + 2,
				xa = Enum.TextXAlignment.Right,
			})
			check.Visible = isSel
			optEntries[i] = { btn = ob, check = check, opt = opt }

			ob.MouseEnter:Connect(function()
				ob:SetAttribute("Hovered", true)
				tw(ob,{BackgroundColor3=K.border,TextColor3=K.white},0.08):Play()
			end)
			ob.MouseLeave:Connect(function()
				ob:SetAttribute("Hovered", false)
				local tc = ob:GetAttribute("tcKey")
				tw(ob,{BackgroundColor3=K.raised,TextColor3=K[tc]},0.08):Play()
			end)
			ob.MouseButton1Click:Connect(function()
				selected = opt
				header.Text = opt
				syncSelection()
				closeList()
				changedEvent:Fire(selected)
			end)
		end
	end

	local function refreshList()
		if open then populateOptions(); dirty = false else dirty = true end
	end

	header.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		open = not open
		if open then
			if dirty then populateOptions(); dirty = false end
			LIST_W, popW = calcWidths(options)
			wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
			floater.attach()
			listFrame.Visible = true
			listFrame.BackgroundTransparency = 1
			listStroke.Transparency = 1
			local targetH = math.min(210, #options * 30)
			tw(listFrame,{Size=UDim2.new(0,popW,0,targetH),BackgroundTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
			tw(listStroke,{Transparency=0},0.16):Play()
			tw(arrow,{Rotation=180},0.18,Enum.EasingStyle.Back):Play()
		else
			closeList()
		end
	end)

	return {
		frame = wrap,
		getValue = function() return selected end,
		setValue = function(opt)
			if type(opt) == "number" then
				selected = options[opt] or selected
			elseif type(opt) == "string" then
				selected = opt
			end
			header.Text = selected
			syncSelection()
			changedEvent:Fire(selected)
		end,
		setOptions = function(newOpts)
			-- scripts refresh player lists on a timer, most of the time nothing changed
			if sameList(lastOpts, newOpts) then options = newOpts return end
			lastOpts = table.clone(newOpts)
			options = newOpts
			local found = false
			for _, opt in ipairs(options) do
				if opt == selected then
					found = true
					break
				end
			end
			if not found then
				selected = options[1] or ""
				header.Text = selected
				changedEvent:Fire(selected)
			end
			LIST_W, popW = calcWidths(options)
			wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
			refreshList()
			if open then
				local targetH = math.min(210, #options * 30)
				floater.reposition()
				tw(listFrame,{Size=UDim2.new(0,popW,0,targetH)},0.18):Play()
			end
		end,
		changed = changedEvent.Event,
		close = closeList,
	}
end


local function makeMultiDropdown(parent, options, defaultSelected, onOpenStart, maxWidth)
	local lastOpts = table.clone(options)
	local selected = {}
	if type(defaultSelected) == "table" then
		for k, v in pairs(defaultSelected) do
			if type(k) == "number" then
				selected[v] = true
			else
				selected[k] = v
			end
		end
	elseif type(defaultSelected) == "string" then
		selected[defaultSelected] = true
	end

	local open = false
	local changedEvent = Instance.new("BindableEvent")

	local DROP_H = 28
	local MAX_W = maxWidth or 134
	local LIST_W = 104

	local function getHeaderText()
		local tbl = {}
		for _, opt in ipairs(options) do
			if selected[opt] then
				table.insert(tbl, opt)
			end
		end
		if #tbl == 0 then
			return "None"
		else
			return table.concat(tbl, ", ")
		end
	end

	local function calcWidths(optsText)
		local headW = 96
		local popMaxW = 140
		pcall(function()
			for _, txt in ipairs(optsText) do
				local bHead = TextService:GetTextSize(txt, 12, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
				if bHead.X + 42 > headW then headW = bHead.X + 42 end
				local bPop = TextService:GetTextSize(txt, 13, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
				if bPop.X + 48 > popMaxW then popMaxW = bPop.X + 48 end
			end
			local b2 = TextService:GetTextSize(getHeaderText(), 12, Enum.Font.BuilderSansMedium, Vector2.new(10000, 30))
			if b2.X + 42 > headW then headW = b2.X + 42 end
		end)
		local listW = math.clamp(headW, 96, MAX_W)
		local vpMax = math.max(240, ((camera and camera.ViewportSize.X) or 1920) - 24)
		return listW, math.min(math.max(listW, popMaxW), vpMax)
	end
	local popW = 140
	LIST_W, popW = calcWidths(options)

	local wrap = frame(parent,{
		name="DropdownWrap", colorKey="bg", trans=1,
		size=UDim2.new(0,LIST_W,0,DROP_H), z=10,
	})
	changedEvent.Parent = wrap

	local header = btn(wrap,{
		name="DHead", text=getHeaderText(), font=Enum.Font.BuilderSansMedium, size=12,
		colorKey="bg", tcKey="text", xa=Enum.TextXAlignment.Left,
		sz=UDim2.new(1,0,0,DROP_H), z=11,
	})
	header.TextTruncate = Enum.TextTruncate.AtEnd
	pad(header, 8, 22, 0, 0)
	rnd(header,6)
	brd(header,"border",1)

	local arrow
	if lucide then
		arrow = img(header,{
			name="Arr", img=getLucide("chevron-down", 16),
			colorKey="sub", sz=UDim2.new(0,14,0,14), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(0,0.5), z=12,
		})
	else
		arrow = lbl(header,{
			text="v", font=Enum.Font.BuilderSansBold, size=11, colorKey="sub",
			sz=UDim2.new(0,16,1,0), pos=UDim2.new(1,2,0,0), z=12,
			xa=Enum.TextXAlignment.Center,
		})
	end

	local listZ = 150
	local listFrame = inst("ScrollingFrame",{
		Name="DList", BackgroundColor3=K.raised, BorderSizePixel=0,
		Size=UDim2.new(0,popW,0,0), Position=UDim2.new(1,0,0,DROP_H+2), AnchorPoint=Vector2.new(1,0),
		ClipsDescendants=true, ZIndex=listZ,
		ScrollBarThickness=4, ScrollBarImageColor3=K.border,
		ScrollingDirection=Enum.ScrollingDirection.Y,
		CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y
	}, wrap)
	registerThemeProp(listFrame, "BackgroundColor3", "raised")
	registerThemeProp(listFrame, "ScrollBarImageColor3", "border")

	rnd(listFrame,8)
	local listStroke = brd(listFrame,"border",1)
	listFrame.Visible = false

	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Vertical,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0,0),
	}, listFrame)

	local floater
	local function closeList()
		open = false
		if floater then floater.detach() end
		tw(arrow,{Rotation=0},0.15,Enum.EasingStyle.Back):Play()
		tw(listStroke,{Transparency=1},0.13):Play()
		local t = tw(listFrame,{Size=UDim2.new(0,popW,0,0),BackgroundTransparency=1},0.13)
		t.Completed:Once(function() if not open then listFrame.Visible = false end end)
		t:Play()
	end
	floater = mountFloatingPopup(listFrame, wrap, function()
		return popW, math.min(210, #options * 30)
	end, closeList)

	-- option buttons are only built while the list is open, player lists change on every join/leave
	local dirty = true
	local function populateOptions()
		for _, c in ipairs(listFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for i, opt in ipairs(options) do
			local isSel = not not selected[opt]
			local ob = btn(listFrame,{
				name="Opt_"..opt, text=opt, font=Enum.Font.BuilderSansMedium, size=13,
				colorKey="raised", tcKey=isSel and "white" or "sub", dynamicTheme=true,
				sz=UDim2.new(1,0,0,30), z=listZ+1,
				xa=Enum.TextXAlignment.Left,
			})
			ob:SetAttribute("tcKey", isSel and "white" or "sub")
			pad(ob,10,0,0,0)
			ob.LayoutOrder = i

			local check = lbl(ob, {
				name = "Check", text = "✓", font = Enum.Font.BuilderSansBold, size = 12, colorKey = "white",
				sz = UDim2.new(0, 20, 1, 0), pos = UDim2.new(1, -24, 0, 0), z = listZ + 2,
				xa = Enum.TextXAlignment.Right,
			})
			check.Visible = isSel

			ob.MouseEnter:Connect(function()
				ob:SetAttribute("Hovered", true)
				tw(ob,{BackgroundColor3=K.border},0.08):Play()
			end)
			ob.MouseLeave:Connect(function()
				ob:SetAttribute("Hovered", false)
				tw(ob,{BackgroundColor3=K.raised},0.08):Play()
			end)
			ob.MouseButton1Click:Connect(function()
				selected[opt] = not selected[opt]
				check.Visible = not not selected[opt]
				ob:SetAttribute("tcKey", selected[opt] and "white" or "sub")
				ob.TextColor3 = selected[opt] and K.white or K.sub
				header.Text = getHeaderText()
				changedEvent:Fire(selected)
			end)
		end
	end
	
	local function refreshList()
		if open then populateOptions(); dirty = false else dirty = true end
	end

	header.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		open = not open
		if open then
			if dirty then populateOptions(); dirty = false end
			LIST_W, popW = calcWidths(options)
			wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
			floater.attach()
			listFrame.Visible = true
			listFrame.BackgroundTransparency = 1
			listStroke.Transparency = 1
			local targetH = math.min(210, #options * 30)
			tw(listFrame,{Size=UDim2.new(0,popW,0,targetH),BackgroundTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
			tw(listStroke,{Transparency=0},0.16):Play()
			tw(arrow,{Rotation=180},0.18,Enum.EasingStyle.Back):Play()
		else
			closeList()
		end
	end)

	return {
		frame = wrap,
		getValue = function() return selected end,
		setValue = function(newSelected)
			selected = {}
			if type(newSelected) == "table" then
				for k, v in pairs(newSelected) do
					if type(k) == "number" then
						selected[v] = true
					else
						selected[k] = v
					end
				end
			elseif type(newSelected) == "string" then
				selected[newSelected] = true
			end
			header.Text = getHeaderText()
			refreshList()
			changedEvent:Fire(selected)
		end,
		setOptions = function(newOpts)
			if sameList(lastOpts, newOpts) then options = newOpts return end
			lastOpts = table.clone(newOpts)
			options = newOpts
			local newSelected = {}
			local validOpts = {}
			for _, opt in ipairs(options) do
				validOpts[opt] = true
			end
			for opt, val in pairs(selected) do
				if validOpts[opt] then
					newSelected[opt] = val
				end
			end
			selected = newSelected
			header.Text = getHeaderText()
			LIST_W, popW = calcWidths(options)
			wrap.Size = UDim2.new(0, LIST_W, 0, DROP_H)
			refreshList()
			if open then
				local targetH = math.min(210, #options * 30)
				floater.reposition()
				tw(listFrame,{Size=UDim2.new(0,popW,0,targetH)},0.18):Play()
			end
			changedEvent:Fire(selected)
		end,
		changed = changedEvent.Event,
		close = closeList,
	}
end


local function makeTextBox(parent, placeholder, defaultText, width)
	local changedEvent = Instance.new("BindableEvent")

	local box = inst("TextBox",{
		Name = "InputBox",
		AutoLocalize = false,
		BackgroundColor3 = K.bg,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Font = Enum.Font.BuilderSansMedium,
		Text = defaultText or "",
		PlaceholderText = placeholder or "Type here...",
		PlaceholderColor3 = K.muted,
		TextColor3 = K.text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(0,width or 124,0,28),
		ZIndex = 10,
	}, parent)
	changedEvent.Parent = box
	rnd(box,6)
	brd(box,"border",1)
	pad(box,8,8,0,0)

	box.Focused:Connect(function()
		tw(box,{BackgroundColor3=K.border},0.1):Play()
	end)
	box.FocusLost:Connect(function(enterPressed)
		tw(box,{BackgroundColor3=K.bg},0.1):Play()
		changedEvent:Fire(box.Text, enterPressed)
	end)

	registerThemeProp(box, "BackgroundColor3", "bg")
	registerThemeProp(box, "PlaceholderColor3", "muted")
	registerThemeProp(box, "TextColor3", "text")

	return {
		frame = box,
		getText = function() return box.Text end,
		setText = function(t)
			box.Text = t
			changedEvent:Fire(box.Text, false)
		end,
		changed = changedEvent.Event,
	}
end

local function makeColorPicker(parent, defaultColor, onOpenStart)
	local col = defaultColor or Color3.new(1,1,1)
	local h, s, v = col:ToHSV()
	local changedEvent = Instance.new("BindableEvent")
	local open = false

	local PICKER_H = 28
	local wrap = frame(parent, {
		name="CPWrap", colorKey="bg", trans=1,
		size=UDim2.new(0, 48, 0, PICKER_H), z=10,
	})
	changedEvent.Parent = wrap

	local preview = btn(wrap, {
		name="Preview", text="", color=col,
		sz=UDim2.new(1,0,0,22), pos=UDim2.new(0,0,0.5,0), anchor=Vector2.new(0,0.5), z=11,
	})
	rnd(preview, 6)
	brd(preview, "border", 1)

	local PANEL_W, PANEL_H = 200, 170
	local panel = inst("CanvasGroup", {
		Name="Panel", BackgroundColor3=K.raised, GroupTransparency=1,
		ClipsDescendants=true,
		Size=UDim2.new(0, PANEL_W, 0, PANEL_H), Position=UDim2.new(1, -PANEL_W, 0, PICKER_H + 2), ZIndex=150,
	}, wrap)
	registerThemeProp(panel, "BackgroundColor3", "raised")
	local panelScale = inst("UIScale", { Scale = 0.92 }, panel)

	rnd(panel, 8)
	brd(panel, "border", 1)
	panel.Visible = false

	local svMap = inst("TextButton", {
		Name="SVMap", BackgroundColor3=Color3.fromHSV(h,1,1), Text="",
		Size=UDim2.new(1, -16, 0, 100), Position=UDim2.new(0, 8, 0, 8), ZIndex=101, AutoButtonColor=false,
	}, panel)
	rnd(svMap, 6)

	local wg = frame(svMap, { name="WhiteGrad", size=UDim2.fromScale(1,1), color=Color3.new(1,1,1), z=102 })
	rnd(wg, 6)
	inst("UIGradient", { Color=ColorSequence.new(Color3.new(1,1,1)), Transparency=NumberSequence.new{ NumberSequenceKeypoint.new(0,0), NumberSequenceKeypoint.new(1,1) } }, wg)

	local bg = frame(svMap, { name="BlackGrad", size=UDim2.fromScale(1,1), color=Color3.new(0,0,0), z=103 })
	rnd(bg, 6)
	inst("UIGradient", { Color=ColorSequence.new(Color3.new(0,0,0)), Rotation=90, Transparency=NumberSequence.new{ NumberSequenceKeypoint.new(0,1), NumberSequenceKeypoint.new(1,0) } }, bg)

	local svCursor = frame(bg, {
		size=UDim2.new(0,12,0,12), trans=1, anchor=Vector2.new(0.5,0.5), pos=UDim2.new(s,0,1-v,0), z=105
	})
	rnd(svCursor, 99)
	brd(svCursor, Color3.new(1,1,1), 2)

	local hueTrack = inst("TextButton", {
		Name="HueTrack", BackgroundColor3=Color3.new(1,1,1), Text="",
		Size=UDim2.new(1, -16, 0, 14), Position=UDim2.new(0, 8, 0, 116), ZIndex=101, AutoButtonColor=false,
	}, panel)
	rnd(hueTrack, 7)

	local rainbow = ColorSequence.new{
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255,0,0)), ColorSequenceKeypoint.new(0.167, Color3.fromRGB(255,255,0)),
		ColorSequenceKeypoint.new(0.333, Color3.fromRGB(0,255,0)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0,255,255)),
		ColorSequenceKeypoint.new(0.667, Color3.fromRGB(0,0,255)), ColorSequenceKeypoint.new(0.833, Color3.fromRGB(255,0,255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255,0,0))
	}
	inst("UIGradient", {Color=rainbow}, hueTrack)

	local hCursor = frame(hueTrack, {
		size=UDim2.new(0,5,1,4), pos=UDim2.new(h,0,0.5,0), anchor=Vector2.new(0.5,0.5), color=Color3.new(1,1,1), z=105
	})
	rnd(hCursor, 2)
	brd(hCursor, Color3.new(0,0,0), 1)

	local hexSwatch = inst("Frame", {
		Name="HexSwatch", BackgroundColor3=col, BorderSizePixel=0,
		Size=UDim2.new(0,20,0,20), Position=UDim2.new(0,8,0,134), ZIndex=101,
	}, panel)
	rnd(hexSwatch, 6)
	brd(hexSwatch, "border", 1)

	local lastHue = -1
	local function updateColor(silence)
		col = Color3.fromHSV(h, s, v)
		preview.BackgroundColor3 = col
		hexSwatch.BackgroundColor3 = col
		if h ~= lastHue then
			lastHue = h
			svMap.BackgroundColor3 = Color3.fromHSV(h,1,1)
			hCursor.Position = UDim2.new(math.clamp(h,0,1), 0, 0.5, 0)
		end
		svCursor.Position = UDim2.new(math.clamp(s,0,1), 0, math.clamp(1-v,0,1), 0)
		if not silence then changedEvent:Fire(col) end
	end
	
	local dragSV, dragH = false, false
	
	local function updateSV(inp)
		local w, hh = svMap.AbsoluteSize.X, svMap.AbsoluteSize.Y
		if w <= 0 or hh <= 0 then return end
		local posX = math.clamp(inp.Position.X - svMap.AbsolutePosition.X, 0, w)
		local posY = math.clamp(inp.Position.Y - svMap.AbsolutePosition.Y, 0, hh)
		local ns = posX / w
		local nv = 1 - (posY / hh)
		if ns == s and nv == v then return end
		s, v = ns, nv
		updateColor()
	end

	local function updateH(inp)
		local w = hueTrack.AbsoluteSize.X
		if w <= 0 then return end
		local posX = math.clamp(inp.Position.X - hueTrack.AbsolutePosition.X, 0, w)
		local nh = posX / w
		if nh == h then return end
		h = nh
		updateColor()
	end
	
	-- only listen to global input while dragging
	local dragTouch = nil
	local dragConns = {}
	local function stopDrag()
		dragSV = false; dragH = false; dragTouch = nil
		for _, c in ipairs(dragConns) do c:Disconnect() end
		table.clear(dragConns)
	end
	local function startDrag(startInp)
		if #dragConns > 0 then return end
		dragTouch = (startInp and startInp.UserInputType == Enum.UserInputType.Touch) and startInp or nil
		dragConns[1] = UIS.InputChanged:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseMovement or (inp.UserInputType == Enum.UserInputType.Touch and (not dragTouch or inp == dragTouch)) then
				if dragSV then updateSV(inp) end
				if dragH then updateH(inp) end
			end
		end)
		dragConns[2] = UIS.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1 or (inp.UserInputType == Enum.UserInputType.Touch and (not dragTouch or inp == dragTouch)) then
				stopDrag()
			end
		end)
	end

	svMap.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragSV = true; updateSV(inp); startDrag(inp) end
	end)
	hueTrack.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then dragH = true; updateH(inp); startDrag(inp) end
	end)
	wrap.Destroying:Connect(stopDrag)
	
	local floater
	local function closeCP()
		open = false
		if floater then floater.detach() end
		tw(panel,{GroupTransparency=1},0.12):Play()
		local st = tw(panelScale,{Scale=0.92},0.12)
		st.Completed:Once(function() if not open then panel.Visible = false end end)
		st:Play()
	end
	floater = mountFloatingPopup(panel, wrap, function()
		return PANEL_W, PANEL_H
	end, closeCP)

	preview.MouseButton1Click:Connect(function()
		if not open and onOpenStart then pcall(onOpenStart) end
		open = not open
		if open then
			floater.attach()
			panel.Visible = true
			panel.GroupTransparency = 1
			panelScale.Scale = 0.92
			tw(panel,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
			tw(panelScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
		else
			closeCP()
		end
	end)

	local hexBox = inst("TextBox", {
		BackgroundColor3 = K.bg, BorderSizePixel=0, TextColor3=K.text,
		Font = Enum.Font.Code, TextSize=11, Size=UDim2.new(1,-46,0,20),
		Position=UDim2.new(0,34,0,134), ZIndex=101, ClearTextOnFocus=false
	}, panel)
	rnd(hexBox, 6)
	brd(hexBox, "border", 1)
	registerThemeProp(hexBox, "BackgroundColor3", "bg")
	registerThemeProp(hexBox, "TextColor3", "text")
	
	local function updateHex()
		hexBox.Text = string.format("#%02X%02X%02X", math.floor(col.R*255+0.5), math.floor(col.G*255+0.5), math.floor(col.B*255+0.5))
	end
	changedEvent.Event:Connect(updateHex)
	updateHex()
	updateColor(true)

	return {
		frame = wrap,
		getValue = function() return col end,
		setValue = function(nc)
			col = nc
			h,s,v = col:ToHSV()
			updateColor(false)
		end,
		changed = changedEvent.Event,
		close = closeCP
	}
end


local VantixUI = {}
VantixUI.Debug = false

local function safeCall(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and VantixUI.Debug then warn("[VantixUI] callback error: " .. tostring(err)) end
end

local function guarded(fn)
	return function(...) safeCall(fn, ...) end
end
VantixUI.Themes = THEMES

-- panels close together with the main window
local VantixPanels = {}
local function closeVantixPanels()
	for _, p in ipairs(VantixPanels) do pcall(function() p:Destroy() end) end
	table.clear(VantixPanels)
end

function VantixUI:SetTheme(name)
	setTheme(name)
end

function VantixUI:GetTheme()
	return activeThemeName
end

function VantixUI:SetAccentColor(color)
	setAccentColor(color)
end

function VantixUI:GetAccentColor()
	return K.white
end

function VantixUI:CreateWindow(config)
	config = config or {}
	if config.Theme and THEMES[config.Theme] then
		setTheme(config.Theme)
	end
	if config.AccentColor then
		setAccentColor(config.AccentColor)
	end
	local allDropdownClosers = {}
	local allToggles = {}
	local function disableAllToggles()
		for _, t in ipairs(allToggles) do
			pcall(function()
				if t:Get() then
					if t._offNoAnim then t._offNoAnim() else t:Set(false) end
				end
			end)
		end
	end
	local MOBILE = isMobile()
	local vp = camera.ViewportSize
	local WIN_W, WIN_H
	if MOBILE then
		WIN_W = math.min(vp.X - 20, 680)
		WIN_H = math.min(vp.Y - 40, 420)
	else
		WIN_W  = config.Size and math.clamp(config.Size[1], 200, vp.X - 20) or math.min(vp.X - 20, 780)
		WIN_H  = config.Size and math.clamp(config.Size[2], 200, vp.Y - 40) or math.min(vp.Y - 40, 480)
	end
	local SIDE_W = math.clamp(math.floor(WIN_W * 0.24), 90, 174)
	local TITLE  = config.Title or "Vantix"
	local LOGO   = (config.Logo or config.LogoID) and tostring(config.Logo or config.LogoID) or LOGO_ASSET

	-- gethui -> cloneref(CoreGui) -> CoreGui
	local guiParent = CoreGui
	pcall(function()
		if typeof(gethui) == "function" then
			guiParent = gethui()
		elseif typeof(cloneref) == "function" then
			guiParent = cloneref(CoreGui)
		end
	end)

	-- the window has a random name, the old one is found through getgenv (or the old fixed name)
	local existing = getgenv().VantixUIGui
	if typeof(existing) ~= "Instance" or not existing.Parent then existing = nil end
	existing = existing or guiParent:FindFirstChild("VantixUI") or CoreGui:FindFirstChild("VantixUI")
	if existing then existing:Destroy() end
	closeVantixPanels()


	local sg = inst("ScreenGui",{
		Name=randomName(), ResetOnSpawn=false,
		IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		DisplayOrder=999,
	}, guiParent)
	getgenv().VantixUIGui = sg

	local liveConns = {}
	local visListeners = {}
	local function bind(signal, fn)
		local c = signal:Connect(fn)
		table.insert(liveConns, c)
		return c
	end

	local activeDrags = {}
	local function windowDrag(onMove, onEnd, startInp)
		local stop
		stop = trackDrag(onMove, function()
			activeDrags[stop] = nil
			if onEnd then onEnd() end
		end, startInp)
		activeDrags[stop] = true
	end

	local sinkGui, cursorSink, setCursorStep
	-- X button, Destroy, re-exec: turn everything off
	local tornDown = false
	local function teardown()
		if tornDown then return end
		tornDown = true
		if cursorSink then pcall(function() cursorSink.Visible = false end) end
		if setCursorStep then pcall(setCursorStep, false) end
		if sinkGui then pcall(function() sinkGui:Destroy() end) end
		disableAllToggles()
		closeVantixPanels()
		for _, c in ipairs(liveConns) do pcall(function() c:Disconnect() end) end
		table.clear(liveConns)
		for _, fn in ipairs(visListeners) do pcall(fn, "Destroy") end
		table.clear(visListeners)
		for stop in pairs(activeDrags) do pcall(stop) end
		pcall(pruneThemeUpdaters)
	end
	sg.Destroying:Connect(teardown)

	-- Separate lower ScreenGui (DisplayOrder = 997 < ESPPreview 998 < Main sg 999) so full-screen input sink blocks game clicks/shooting without covering Win or ESPPreview
	sinkGui = inst("ScreenGui",{
		Name=randomName(), ResetOnSpawn=false,
		IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		DisplayOrder=997, Enabled=false,
	}, guiParent)
	VantixPanels[#VantixPanels + 1] = sinkGui

	cursorSink = inst("TextButton",{
		Name="CursorSink", Modal=false, Active=true, Text="", AutoButtonColor=false,
		BackgroundTransparency=1, Size=UDim2.fromScale(1,1),
		Position=UDim2.fromScale(0,0), ZIndex=1, Visible=false,
	}, sinkGui)

	-- Clean pointer cursor rendered above all Vantix panels when in first person or when a game locks/hides the mouse
	local customCursor = frame(sg,{
		name="VantixCustomCursor", trans=1,
		size=UDim2.fromOffset(64, 64),
		pos=UDim2.fromOffset(0, 0),
		anchor=Vector2.new(0.5, 0.5),
		z=9999,
	})
	customCursor.Visible = false
	inst("ImageLabel",{
		Name="Pointer",
		BackgroundTransparency=1,
		Image="rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png",
		ImageColor3=Color3.fromRGB(255, 255, 255),
		Size=UDim2.fromScale(1, 1),
		ZIndex=9999,
	}, customCursor)

	pcall(function() RunService:UnbindFromRenderStep("VantixUICursorFree") end)
	local GuiService = game:GetService("GuiService")
	local CAS = game:GetService("ContextActionService")
	local blockActionName = "VantixUIInputBlock_" .. sg.Name
	local cursorBound = false
	local cursorStepName = "VantixUICursorFree" .. sg.Name
	local cursorConns = {}
	local gameLocked = false
	local ourIconHidden = false
	local savedBeh, savedIcon = nil, nil
	local stuckMoves = 0
	local lastMovePos = nil
	local virtualLocked = false
	local vScreenPos = Vector2.zero
	local gotDeltaThisFrame = false
	local pressedVirtualBtn = nil

	local function getCursorInset()
		local ok, ins = pcall(function() return GuiService:GetGuiInset() end)
		return (ok and ins) and ins or Vector2.zero
	end

	local function isFirstPersonCamera()
		if player.CameraMode == Enum.CameraMode.LockFirstPerson then
			return true
		end
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - cam.Focus.Position).Magnitude < 1.5 then
			return true
		end
		return false
	end

	local function isPointVisibleOnObj(obj, gx, gy, stopRoot)
		local p = obj.AbsolutePosition
		local s = obj.AbsoluteSize
		if gx < p.X or gx > p.X + s.X or gy < p.Y or gy > p.Y + s.Y then
			return false
		end
		local cur = obj
		while cur and cur ~= stopRoot do
			if cur:IsA("GuiObject") then
				if not cur.Visible then return false end
				if cur ~= obj and cur.ClipsDescendants then
					local cp = cur.AbsolutePosition
					local cs = cur.AbsoluteSize
					if gx < cp.X or gx > cp.X + cs.X or gy < cp.Y or gy > cp.Y + cs.Y then
						return false
					end
				end
			elseif cur:IsA("ScreenGui") then
				if not cur.Enabled then return false end
			end
			cur = cur.Parent
		end
		return true
	end

	local function findTopGuiAt(gx, gy, wantScroll)
		local roots = { sg }
		for _, panelSg in ipairs(VantixPanels) do
			if panelSg and panelSg.Parent and panelSg ~= sg and panelSg.Enabled then
				table.insert(roots, panelSg)
			end
		end
		local best, bestZ, bestOrder = nil, -1e9, -1
		local seq = 0
		for _, root in ipairs(roots) do
			for _, d in ipairs(root:GetDescendants()) do
				seq = seq + 1
				if d ~= cursorSink and d ~= customCursor and not d:IsDescendantOf(customCursor) then
					local match = wantScroll and d:IsA("ScrollingFrame") or (d:IsA("GuiButton") or d:IsA("TextBox"))
					if match and d.Visible and d.Active and isPointVisibleOnObj(d, gx, gy, root) then
						local z = d.ZIndex
						if z > bestZ or (z == bestZ and seq > bestOrder) then
							best, bestZ, bestOrder = d, z, seq
						end
					end
				end
			end
		end
		return best
	end

	local function syncVirtualPos(pos)
		local curVp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1920, 1080)
		vScreenPos = Vector2.new(
			math.clamp(pos.X, 0, math.max(1, curVp.X - 2)),
			math.clamp(pos.Y, 0, math.max(1, curVp.Y - 2))
		)
		local inset = getCursorInset()
		virtualCursorState.screenPos = vScreenPos
		virtualCursorState.guiPos = vScreenPos - inset
		if customCursor.Visible then
			customCursor.Position = UDim2.fromOffset(math.floor(vScreenPos.X + 0.5), math.floor(vScreenPos.Y + 0.5))
		end
	end

	local function hideCustomCursorAndRestoreIcon()
		customCursor.Visible = false
		if ourIconHidden then
			ourIconHidden = false
			pcall(function() UIS.OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.None end)
			pcall(function()
				UIS.MouseIconEnabled = (savedIcon ~= nil) and savedIcon or true
			end)
		end
	end

	local function stepCursor()
		if not cursorBound or tornDown then return end
		if MOBILE then
			customCursor.Visible = false
			return
		end
		if GuiService.MenuIsOpen then
			if sinkGui then sinkGui.Enabled = false end
			cursorSink.Modal = false
			virtualLocked = false
			virtualCursorState.locked = false
			hideCustomCursorAndRestoreIcon()
			return
		end

		local beh = UIS.MouseBehavior
		local rmbHeld = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		local behLocked = (beh == Enum.MouseBehavior.LockCenter) or (beh == Enum.MouseBehavior.LockCurrentPosition and not rmbHeld)
		local iconDisabledByGame = (not ourIconHidden) and (not UIS.MouseIconEnabled)

		if behLocked or iconDisabledByGame then
			if not gameLocked then
				savedBeh = behLocked and beh or (savedBeh or Enum.MouseBehavior.Default)
				if iconDisabledByGame then
					savedIcon = false
				elseif savedIcon == nil and not ourIconHidden then
					savedIcon = UIS.MouseIconEnabled
				end
			end
			gameLocked = true
		end

		local fpNow = isFirstPersonCamera()
		if fpNow and savedBeh == nil then
			savedBeh = beh
			if not ourIconHidden then savedIcon = UIS.MouseIconEnabled end
		end

		local needsUnlock = gameLocked or fpNow
		cursorSink.Modal = needsUnlock
		if sinkGui then sinkGui.Enabled = needsUnlock end

		-- Fallback: if the game still forces LockCenter every frame over our unlock, drive a virtual cursor via mouse delta
		if needsUnlock and stuckMoves >= 8 then
			if not virtualLocked then
				virtualLocked = true
				virtualCursorState.locked = true
				local curLoc = UIS:GetMouseLocation()
				if curLoc.X <= 1 and curLoc.Y <= 1 then
					local curVp = (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1920, 1080)
					curLoc = curVp * 0.5
				end
				syncVirtualPos(curLoc)
			else
				if not gotDeltaThisFrame then
					local d = UIS:GetMouseDelta()
					if d.X ~= 0 or d.Y ~= 0 then
						syncVirtualPos(vScreenPos + d)
					end
				end
			end
			gotDeltaThisFrame = false
		else
			if virtualLocked then
				virtualLocked = false
				virtualCursorState.locked = false
			end
			syncVirtualPos(UIS:GetMouseLocation())
		end

		local wantsCustom = (config.CustomCursor ~= false) and (config.CustomCursor == true or gameLocked or fpNow or virtualLocked)
		if wantsCustom then
			if ourIconHidden and UIS.MouseIconEnabled then savedIcon = true end
			customCursor.Position = UDim2.fromOffset(math.floor(vScreenPos.X + 0.5), math.floor(vScreenPos.Y + 0.5))
			customCursor.Visible = true
			ourIconHidden = true
			pcall(function() UIS.MouseIconEnabled = false end)
			pcall(function() UIS.OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.ForceHide end)
		else
			hideCustomCursorAndRestoreIcon()
		end
	end

	setCursorStep = function(on)
		if on == cursorBound then return end
		cursorBound = on
		if on then
			gameLocked = false
			savedBeh = nil
			savedIcon = nil
			stuckMoves = 0
			lastMovePos = nil
			virtualLocked = false
			virtualCursorState.locked = false
			pressedVirtualBtn = nil

			local initBeh = UIS.MouseBehavior
			local initIcon = UIS.MouseIconEnabled
			local initRmb = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
			local initLocked = (initBeh == Enum.MouseBehavior.LockCenter) or (initBeh == Enum.MouseBehavior.LockCurrentPosition and not initRmb)
			if initLocked or not initIcon or isFirstPersonCamera() then
				savedBeh = initBeh
				savedIcon = initIcon
				if initLocked or not initIcon then
					gameLocked = true
				end
			end

			RunService:BindToRenderStep(cursorStepName, Enum.RenderPriority.Last.Value + 10, stepCursor)
			if not MOBILE then
				pcall(function()
					CAS:BindActionAtPriority(
						blockActionName,
						function()
							if GuiService.MenuIsOpen or not cursorBound or not (gameLocked or virtualLocked or isFirstPersonCamera()) then
								return Enum.ContextActionResult.Pass
							end
							return Enum.ContextActionResult.Sink
						end,
						false,
						Enum.ContextActionPriority.High.Value + 50000,
						Enum.UserInputType.MouseButton1,
						Enum.UserInputType.MouseButton2,
						Enum.UserInputType.MouseButton3,
						Enum.UserInputType.MouseWheel
					)
				end)
			end
			table.insert(cursorConns, UIS:GetPropertyChangedSignal("MouseBehavior"):Connect(function()
				if cursorBound and not GuiService.MenuIsOpen then
					local b = UIS.MouseBehavior
					local rmb = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
					if b == Enum.MouseBehavior.LockCenter or (b == Enum.MouseBehavior.LockCurrentPosition and not rmb) then
						if not gameLocked then
							savedBeh = b
							if savedIcon == nil and not ourIconHidden then savedIcon = UIS.MouseIconEnabled end
						end
						gameLocked = true
					end
				end
			end))
			table.insert(cursorConns, UIS:GetPropertyChangedSignal("MouseIconEnabled"):Connect(function()
				if cursorBound and not GuiService.MenuIsOpen and not ourIconHidden and not UIS.MouseIconEnabled then
					gameLocked = true
					savedIcon = false
				end
			end))
			table.insert(cursorConns, UIS.InputChanged:Connect(function(inp)
				if inp.UserInputType == MOUSE_MOVE and (inp.Delta.X ~= 0 or inp.Delta.Y ~= 0)
					and not UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
					local pos = Vector2.new(inp.Position.X, inp.Position.Y)
					local vpSize = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
					local atEdge = pos.X <= 2 or pos.Y <= 2 or pos.X >= vpSize.X - 3 or pos.Y >= vpSize.Y - 3
					if lastMovePos and (pos - lastMovePos).Magnitude < 0.5 and not atEdge then
						stuckMoves = stuckMoves + 1
					else
						stuckMoves = 0
					end
					lastMovePos = pos
				end
				if not virtualLocked or GuiService.MenuIsOpen then return end
				if inp.UserInputType == MOUSE_MOVE then
					if inp.Delta.X ~= 0 or inp.Delta.Y ~= 0 then
						gotDeltaThisFrame = true
						syncVirtualPos(vScreenPos + Vector2.new(inp.Delta.X, inp.Delta.Y))
					end
				elseif inp.UserInputType == Enum.UserInputType.MouseWheel then
					local sc = findTopGuiAt(virtualCursorState.guiPos.X, virtualCursorState.guiPos.Y, true)
					if sc then
						local maxY = math.max(0, sc.AbsoluteCanvasSize.Y - sc.AbsoluteWindowSize.Y)
						sc.CanvasPosition = Vector2.new(sc.CanvasPosition.X, math.clamp(sc.CanvasPosition.Y - inp.Position.Z * 48, 0, maxY))
					end
				end
			end))
			table.insert(cursorConns, UIS.InputBegan:Connect(function(inp)
				if not virtualLocked or GuiService.MenuIsOpen or inp.UserInputType ~= MOUSE1 then return end
				local target = findTopGuiAt(virtualCursorState.guiPos.X, virtualCursorState.guiPos.Y, false)
				if target then
					if target:IsA("TextBox") then
						pcall(function() target:CaptureFocus() end)
					elseif target:IsA("GuiButton") then
						pressedVirtualBtn = target
						if typeof(firesignal) == "function" then
							pcall(firesignal, target.MouseButton1Down, virtualCursorState.guiPos.X, virtualCursorState.guiPos.Y)
						end
					end
				end
			end))
			table.insert(cursorConns, UIS.InputEnded:Connect(function(inp)
				if inp.UserInputType ~= MOUSE1 or not pressedVirtualBtn then return end
				local btn = pressedVirtualBtn
				pressedVirtualBtn = nil
				if not virtualLocked then return end
				local cur = findTopGuiAt(virtualCursorState.guiPos.X, virtualCursorState.guiPos.Y, false)
				if typeof(firesignal) == "function" then
					pcall(firesignal, btn.MouseButton1Up, virtualCursorState.guiPos.X, virtualCursorState.guiPos.Y)
					if cur == btn then
						pcall(firesignal, btn.MouseButton1Click)
						pcall(firesignal, btn.Activated)
					end
				end
			end))
			stepCursor()
		else
			pcall(function() CAS:UnbindAction(blockActionName) end)
			pcall(function() RunService:UnbindFromRenderStep(cursorStepName) end)
			for _, c in ipairs(cursorConns) do pcall(function() c:Disconnect() end) end
			table.clear(cursorConns)
			virtualLocked = false
			virtualCursorState.locked = false
			stuckMoves = 0
			lastMovePos = nil
			pressedVirtualBtn = nil
			local restoreIcon = savedIcon
			gameLocked = false
			savedBeh, savedIcon = nil, nil
			cursorSink.Modal = false
			if sinkGui then sinkGui.Enabled = false end
			customCursor.Visible = false
			if ourIconHidden then
				ourIconHidden = false
				pcall(function() UIS.OverrideMouseIconBehavior = Enum.OverrideMouseIconBehavior.None end)
				pcall(function()
					UIS.MouseIconEnabled = restoreIcon ~= false
				end)
			end
		end
	end
	cursorSink:GetPropertyChangedSignal("Visible"):Connect(function()
		if not cursorSink.Visible and sinkGui then sinkGui.Enabled = false end
		setCursorStep(cursorSink.Visible)
	end)
	sg.Destroying:Connect(function() setCursorStep(false) end)

	local win = frame(sg,{
		name="Win", colorKey="bg",
		size=UDim2.new(0,WIN_W,0,0),
		pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5),
		z=2,
	})
	win.Active = true
	brd(win, "border", 1)
	rnd(win, 10)
	if Silvester.active then Silvester.createSky(win, 2) end

	local outerGlow = frame(win,{
		name="OuterGlow", colorKey="white", trans=0.93,
		size=UDim2.new(1,10,1,10), pos=UDim2.new(0,-5,0,-5),
		z=1,
	})
	rnd(outerGlow, 14)

	local minWinW, minWinH = math.min(WIN_W, MOBILE and 280 or 520), math.min(WIN_H, MOBILE and 240 or 360)
	local maxWinW, maxWinH = 1280, 820
	-- keep user resize during the intro
	local userResized, introTween = false, nil

	local resizeHandle = frame(win,{
		name="ResizeHandle", colorKey="white", trans=1,
		size=UDim2.new(0,26,0,26),
		pos=UDim2.new(1, -5, 1, -5), anchor=Vector2.new(0,0),
		z=20, clip=true,
	})
	local resizeCurve = frame(resizeHandle,{
		name="Curve", colorKey="bg", trans=1,
		size=UDim2.new(0,36,0,36), pos=UDim2.new(0,-18,0,-18), z=20,
	})
	rnd(resizeCurve, 99)
	local resizeStrk = inst("UIStroke", {Color=K.white, Thickness=3, Transparency=0.62}, resizeCurve)
	registerThemeProp(resizeStrk, "Color", "white")

	-- drag handle under the window
	local grabLine = frame(win,{
		name="GrabLine", colorKey="white", trans=0.62,
		size=UDim2.new(0.4, 0, 0, 3),
		pos=UDim2.new(0.5, 0, 1, 10), anchor=Vector2.new(0.5, 0), z=20,
	})
	rnd(grabLine, 99)

	local grabHandle = inst("TextButton",{
		Name="GrabHandle", BackgroundTransparency=1, Text="", AutoButtonColor=false,
		Size=UDim2.new(0.4, 24, 0, 22), Position=UDim2.new(0.5, 0, 1, 2), AnchorPoint=Vector2.new(0.5, 0), ZIndex=21,
	}, win)
	do
		local gDrag, gds, gws
		grabHandle.MouseEnter:Connect(function() tw(grabLine,{BackgroundTransparency=0.25},0.12):Play() end)
		grabHandle.MouseLeave:Connect(function() if not gDrag then tw(grabLine,{BackgroundTransparency=0.62},0.12):Play() end end)
		grabHandle.InputBegan:Connect(function(inp)
			if (inp.UserInputType==MOUSE1 or inp.UserInputType==TOUCH) and not gDrag then
				gDrag=true; gds=inp.Position; gws=win.Position
				windowDrag(function(m)
					local d=m.Position-gds
					win.Position=UDim2.new(gws.X.Scale,gws.X.Offset+d.X,gws.Y.Scale,gws.Y.Offset+d.Y)
				end, function()
					gDrag=false; tw(grabLine,{BackgroundTransparency=0.62},0.12):Play()
				end, inp)
			end
		end)
	end

	local resizeBtn = inst("TextButton",{
		BackgroundTransparency=1, Text="",
		Size=UDim2.new(0,44,0,44),
		Position=UDim2.new(1, 10, 1, 10), AnchorPoint=Vector2.new(0.5,0.5),
		ZIndex=25, AutoButtonColor=false,
	}, win)

	do
		local rDragging   = false
		local rStartInput = Vector2.zero
		local rStartSize  = Vector2.zero

		local function onResize(inp)
			local dx = inp.Position.X - rStartInput.X
			local dy = inp.Position.Y - rStartInput.Y
			local curVp = camera.ViewportSize
			local curMaxW = math.min(maxWinW, math.max(minWinW, curVp.X - 12))
			local curMaxH = math.min(maxWinH, math.max(minWinH, curVp.Y - 24))
			local nw = math.clamp(rStartSize.X + dx, minWinW, curMaxW)
			local nh = math.clamp(rStartSize.Y + dy, minWinH, curMaxH)
			userResized = true
			if introTween then pcall(function() introTween:Cancel() end); introTween = nil end
			win.Size = UDim2.new(0, nw, 0, nh)
		end

		resizeBtn.InputBegan:Connect(function(inp)
			if (inp.UserInputType == MOUSE1 or inp.UserInputType == TOUCH) and not rDragging then
				rDragging   = true
				rStartInput = Vector2.new(inp.Position.X, inp.Position.Y)
				rStartSize  = Vector2.new(win.AbsoluteSize.X, win.AbsoluteSize.Y)
				windowDrag(onResize, function() rDragging = false end, inp)
			end
		end)

		resizeBtn.MouseEnter:Connect(function()
			tw(resizeStrk, {Transparency=0.2}, 0.1):Play()
		end)
		resizeBtn.MouseLeave:Connect(function()
			tw(resizeStrk, {Transparency=0.62}, 0.1):Play()
		end)
	end

	local loadLayer = frame(win,{name="Load", colorKey="bg", z=30, clip=true})
	rnd(loadLayer, 10)

	local logoWrap = frame(loadLayer,{
		name="LW", colorKey="bg", trans=1,
		size=UDim2.new(0,140,0,105),
		pos=UDim2.new(0.5,0,0.5,-12), anchor=Vector2.new(0.5,0.5), z=31,
	})

	local logoImg = inst("ImageLabel",{
		Name="LogoMark", BackgroundTransparency=1,
		Image=assetImage(LOGO), ImageTransparency=1,
		ImageColor3=K.logoTop, ScaleType=Enum.ScaleType.Fit,
		Size=UDim2.fromScale(0.8,0.8),
		Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
		ZIndex=32,
	}, logoWrap)
	local logoScale = inst("UIScale", {Scale=0.72}, logoImg)
	local logoGrad = inst("UIGradient",{Rotation=90,Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,   K.logoTop),
		ColorSequenceKeypoint.new(0.45,K.logoMid),
		ColorSequenceKeypoint.new(1,   K.logoBot),
	})}, logoImg)
	registerThemeUpdater(function()
		logoGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0,   K.logoTop),
			ColorSequenceKeypoint.new(0.45,K.logoMid),
			ColorSequenceKeypoint.new(1,   K.logoBot),
		})
	end, logoGrad, true, { "logoTop", "logoMid", "logoBot" })

	local loadSub=lbl(loadLayer,{
		text=string.upper(TITLE),font=Enum.Font.BuilderSans,
		size=12,colorKey="muted",trans=1,
		sz=UDim2.new(0,260,0,18),pos=UDim2.new(0.5,0,0.5,36),anchor=Vector2.new(0.5,0),
		xa=Enum.TextXAlignment.Center,z=32,
	})

	local shimF=frame(loadLayer,{name="Shim",colorKey="white",trans=1,z=35})
	local shimG=inst("UIGradient",{
		Rotation=45,
		Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(0.42,1),
			NumberSequenceKeypoint.new(0.5,0.82),NumberSequenceKeypoint.new(0.58,1),
			NumberSequenceKeypoint.new(1,1),
		}),
	},shimF)

	local body

	local titlebar = frame(win,{
		name="Titlebar", colorKey="bg", trans=Silvester.active and 1 or 0,
		size=UDim2.new(1,0,0,38), z=5,
	})
	rnd(titlebar, 10)
	titlebar.Visible = false

	frame(titlebar,{
		name="Div", colorKey="border",
		size=UDim2.new(1,0,0,1), pos=UDim2.new(0,0,1,-1), z=6,
	})

	local titleLbl = lbl(titlebar,{
		text=TITLE, font=Enum.Font.BuilderSansBold, size=16, colorKey="white",
		sz=UDim2.new(0,200,1,0), pos=UDim2.new(0,16,0,0), z=6,
	})
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local tagContainer = frame(titlebar,{
		name="TagContainer", colorKey="bg", trans=1,
		size=UDim2.new(0,300,1,0),
		pos=UDim2.new(0, SIDE_W + 16, 0, 0), z=6,
	})
	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Horizontal,
		SortOrder=Enum.SortOrder.LayoutOrder,
		VerticalAlignment=Enum.VerticalAlignment.Center,
		Padding=UDim.new(0,8),
	},tagContainer)

	local ctrlFrame = frame(titlebar,{
		name="Controls", colorKey="bg", trans=1,
		size=UDim2.new(0,80,0,32),
		pos=UDim2.new(1,-10,0.5,0), anchor=Vector2.new(1,0.5), z=6,
	})
	inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Horizontal,
		SortOrder=Enum.SortOrder.LayoutOrder,
		HorizontalAlignment=Enum.HorizontalAlignment.Right,
		VerticalAlignment=Enum.VerticalAlignment.Center,
		Padding=UDim.new(0,6),
	},ctrlFrame)

	local function makeCtrlBtn(iconName, name, isClose)
		local b = btn(ctrlFrame, {
			name=name, colorKey="raised", trans=1,
			sz=UDim2.new(0,30,0,30), z=7,
		})
		rnd(b, 6)
		b:SetAttribute("colorKey", "raised")
		b:SetAttribute("tcKey", "text")
		local ic = img(b,{
			name="Icon", img=getLucide(iconName, 18),
			colorKey="sub", sz=UDim2.new(0,19,0,19), pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=8
		})
		b.MouseEnter:Connect(function()
			b:SetAttribute("Hovered", true)
			tw(b,{BackgroundTransparency=0, BackgroundColor3=isClose and Color3.fromRGB(220,60,60) or K.border},0.1):Play()
			tw(ic,{ImageColor3=K.white},0.1):Play()
		end)
		b.MouseLeave:Connect(function()
			b:SetAttribute("Hovered", false)
			tw(b,{BackgroundTransparency=1, BackgroundColor3=K.raised},0.1):Play()
			tw(ic,{ImageColor3=K.sub},0.1):Play()
		end)
		return b
	end

	local closeBtn = makeCtrlBtn("x","Close", true)
	local minBtn   = makeCtrlBtn("minus","Minimize", false)
	minBtn.LayoutOrder   = 1
	closeBtn.LayoutOrder = 2

	closeBtn.MouseButton1Click:Connect(function()
		if win:GetAttribute("Closing") then return end
		win:SetAttribute("Closing", true)
		teardown()

		local winScale = Instance.new("UIScale")
		winScale.Scale = 1
		winScale.Parent = win

		local t = tw(winScale, {Scale = 0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t:Play()

		pcall(function()
			tw(outerGlow, {BackgroundTransparency = 1}, 0.15):Play()
		end)

		task.delay(0.25, function()
			sg:Destroy()
		end)
	end)

	local pillText = "Open " .. TITLE
	local pillTextX = lucide and 33 or 10
	local pillTextPad = 14
	local pillW = 156
	pcall(function()
		local w = TextService:GetTextSize(pillText, 12, Enum.Font.BuilderSansMedium, Vector2.new(1000, 30)).X
		pillW = math.max(140, w + 41 + pillTextX + pillTextPad)
	end)

	local minOverlay = frame(sg, {
		name="MinOverlay", colorKey="bg",
		size=UDim2.new(0, pillW, 0, 38),
		pos=UDim2.new(0.5, 0, 0.05, 0), anchor=Vector2.new(0.5, 0.5), z=100
	})
	rnd(minOverlay, 14)
	brd(minOverlay, "borderHi", 1)
	minOverlay.Visible = false

	local minGlow = frame(minOverlay,{
		name="OuterGlow", colorKey="white", trans=0.93,
		size=UDim2.new(1,10,1,10), pos=UDim2.new(0,-5,0,-5),
		z=99,
	})
	rnd(minGlow, 18)

	local dragArea = inst("TextButton", {
		Name="DragArea", BackgroundTransparency=1, Text="",
		Size=UDim2.new(0, 40, 1, 0), Position=UDim2.new(0,0,0,0), ZIndex=102, AutoButtonColor=false
	}, minOverlay)

	local dragIcon, dragIconProp
	if lucide then
		dragIcon = img(dragArea, {
			img=getLucide("move", 16), colorKey="sub",
			sz=UDim2.new(0,16,0,16), pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=103
		})
		dragIconProp = "ImageColor3"
	else
		dragIcon = lbl(dragArea,{text="+",font=Enum.Font.BuilderSansMedium,size=16,colorKey="sub",sz=UDim2.fromScale(1,1),xa=Enum.TextXAlignment.Center,ya=Enum.TextYAlignment.Center,z=103})
		dragIconProp = "TextColor3"
	end
	dragArea.MouseEnter:Connect(function() tw(dragIcon,{[dragIconProp]=K.white},0.1):Play() end)
	dragArea.MouseLeave:Connect(function() tw(dragIcon,{[dragIconProp]=K.sub},0.1):Play() end)

	frame(minOverlay,{name="Sep", colorKey="border", size=UDim2.new(0,1,0,18), pos=UDim2.new(0,40,0.5,0), anchor=Vector2.new(0,0.5), z=102})

	local clickArea = inst("TextButton", {
		Name="ClickArea", BackgroundTransparency=1, Text="",
		Size=UDim2.new(1, -41, 1, 0), Position=UDim2.new(0,41,0,0), ZIndex=102, AutoButtonColor=false
	}, minOverlay)

	if lucide then
		img(clickArea, {
			img=getLucide("layout-dashboard", 16), colorKey="white",
			sz=UDim2.new(0,16,0,16), pos=UDim2.new(0,10,0.5,0), anchor=Vector2.new(0,0.5), z=103
		})
	end

	lbl(clickArea, {
		text=pillText, font=Enum.Font.BuilderSansMedium, size=12, colorKey="white",
		sz=UDim2.new(1,-(pillTextX + pillTextPad),1,0), pos=UDim2.new(0, pillTextX,0,0), xa=Enum.TextXAlignment.Left, z=103
	})

	clickArea.MouseEnter:Connect(function() tw(minOverlay,{BackgroundColor3=K.raised},0.12):Play() end)
	clickArea.MouseLeave:Connect(function() tw(minOverlay,{BackgroundColor3=K.bg},0.12):Play() end)

	-- stay below the topbar inset
	local topInset = 36
	pcall(function() topInset = game:GetService("GuiService"):GetGuiInset().Y end)
	local savedMinPos = UDim2.new(0.5, 0, 0, topInset + 70)
	do
		local d_dragging = false
		local ds, ws
		dragArea.InputBegan:Connect(function(inp)
			if (inp.UserInputType==MOUSE1 or inp.UserInputType==TOUCH) and not d_dragging then
				d_dragging=true; ds=inp.Position; ws=minOverlay.Position
				windowDrag(function(m)
					local d = m.Position - ds
					minOverlay.Position = UDim2.new(ws.X.Scale, ws.X.Offset + d.X, ws.Y.Scale, ws.Y.Offset + d.Y)
					savedMinPos = minOverlay.Position
				end, function() d_dragging=false end, inp)
			end
		end)
	end
	local minimized = false
	local animating = false
	local requireOpenButton = UIS.TouchEnabled and (not UIS.KeyboardEnabled or not UIS.MouseEnabled)
	local showOpenButton = requireOpenButton or (config.ShowOpenButton ~= false)
	local openButtonListeners = {}
	local winRestorePos = win.Position

	local function setShowOpenButton(enabled)
		enabled = enabled == true
		if requireOpenButton then enabled = true end
		if tornDown then
			showOpenButton = enabled
			return
		end
		if enabled == showOpenButton then return end
		showOpenButton = enabled
		if not showOpenButton then
			minOverlay.Visible = false
		elseif minimized and not animating then
			minOverlay.Position = savedMinPos
			minOverlay.ZIndex = 1000
			minOverlay.BackgroundTransparency = 0
			minOverlay.Visible = true
		end
		for _, listener in ipairs(openButtonListeners) do
			pcall(listener, showOpenButton)
		end
	end

	local function doMinimize()
		if minimized or animating then return end
		animating = true
		minimized = true
		for _, fn in ipairs(visListeners) do pcall(fn, "Minimize") end
		cursorSink.Visible = false
		for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
		resizeBtn.Visible = false
		resizeHandle.Visible = false
		win.ClipsDescendants = true
		tw(outerGlow, {BackgroundTransparency=1}, 0.1):Play()
		local curSize = win.Size
		local saveX = (curSize.X.Offset > 0) and curSize.X.Offset or WIN_W
		local saveY = (curSize.Y.Offset > 0) and curSize.Y.Offset or WIN_H
		win:SetAttribute("RestoreSizeX", saveX)
		win:SetAttribute("RestoreSizeY", saveY)
		winRestorePos = win.Position

		if showOpenButton then
			minOverlay.Visible = true
			minOverlay.ZIndex = 1000
			minOverlay.BackgroundTransparency = 0
			minOverlay.Position = UDim2.new(savedMinPos.X.Scale, savedMinPos.X.Offset, savedMinPos.Y.Scale, savedMinPos.Y.Offset - 40)
			tw(minOverlay, {Position = savedMinPos}, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out):Play()
		else
			minOverlay.Visible = false
		end

		-- shrink towards the pill (or collapse in place when the pill is hidden)
		local t = tw(win, {
			Size = UDim2.new(0, showOpenButton and pillW or curSize.X.Offset, 0, 0),
			Position = showOpenButton and savedMinPos or winRestorePos,
			BackgroundTransparency = 1,
		}, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
		t.Completed:Once(function()
			win.Visible = false
			win.ClipsDescendants = false
			win.Position = winRestorePos
			if not showOpenButton then minOverlay.Visible = false end
			animating = false
		end)
		t:Play()
	end

	local function restoreWin()
		minOverlay.Visible = false
		win.Visible = true
		cursorSink.Visible = true
		resizeBtn.Visible = true
		resizeHandle.Visible = true
		win.ClipsDescendants = true
		local rW = win:GetAttribute("RestoreSizeX") or WIN_W
		local rH = win:GetAttribute("RestoreSizeY") or WIN_H
		if config.Size and not MOBILE then
			rW = win:GetAttribute("RestoreSizeX") or math.clamp(config.Size[1], 200, vp.X - 20)
			rH = win:GetAttribute("RestoreSizeY") or math.clamp(config.Size[2], 200, vp.Y - 40)
		end
		-- grow back out of the pill (or restore in place when the pill is hidden)
		if showOpenButton then
			win.Size = UDim2.new(0, pillW, 0, 0)
			win.Position = savedMinPos
		else
			win.Size = UDim2.new(0, rW, 0, 0)
			win.Position = winRestorePos
		end
		win.BackgroundTransparency = 1
		local tr = tw(win,{
			Size = UDim2.new(0, rW, 0, rH),
			Position = winRestorePos,
			BackgroundTransparency = 0,
		}, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		tr.Completed:Once(function()
			win.ClipsDescendants = false
			tw(outerGlow, {BackgroundTransparency=0.93}, 0.15):Play()
			minimized = false
			animating = false
		end)
		tr:Play()
	end

	local function doRestore()
		if not minimized or animating then return end
		animating = true
		for _, fn in ipairs(visListeners) do pcall(fn, "Restore") end

		if minOverlay.Visible then
			local tp = tw(minOverlay, {Position = UDim2.new(savedMinPos.X.Scale, savedMinPos.X.Offset, savedMinPos.Y.Scale, savedMinPos.Y.Offset - 40)}, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			tp.Completed:Once(restoreWin)
			tp:Play()
		else
			restoreWin()
		end
	end

	minBtn.MouseButton1Click:Connect(doMinimize)
	clickArea.MouseButton1Click:Connect(doRestore)


	local toggleKey = Enum.KeyCode.RightShift
	local function setToggleKey(key)
		toggleKey = key
	end
	local capturing = false

	if getgenv().VantixUIToggleConn then
		pcall(function() getgenv().VantixUIToggleConn:Disconnect() end)
	end
	getgenv().VantixUIToggleConn = bind(UIS.InputBegan, function(inp)
		if toggleKey and inp.KeyCode == toggleKey and not capturing and not UIS:GetFocusedTextBox() then
			if minimized then doRestore() else doMinimize() end
		end
	end)

	-- Drag
	local dragging,ds,ws
	titlebar.InputBegan:Connect(function(inp)
		if (inp.UserInputType==MOUSE1 or inp.UserInputType==TOUCH) and not dragging then
			dragging=true; ds=inp.Position; ws=win.Position
			windowDrag(function(m)
				local d=m.Position-ds
				win.Position=UDim2.new(ws.X.Scale,ws.X.Offset+d.X,ws.Y.Scale,ws.Y.Offset+d.Y)
			end, function() dragging=false end, inp)
		end
	end)

	local followBar = frame(win,{
		name="FollowBar", colorKey="white", trans=0.6,
		size=UDim2.new(0,50,0,4),
		pos=UDim2.new(0.5,0,1,10), anchor=Vector2.new(0.5,0),
		z=3,
	})
	rnd(followBar, 99)
	followBar.Visible = false

	body = frame(win,{
		name="Body", colorKey="bg", trans=1,
		size=UDim2.new(1,0,1,-38), pos=UDim2.new(0,0,0,38),
		z=4, clip=true,
	})
	rnd(body, 10)
	body.Visible=false

	local sidebar
	local sidebarScroll
	local navBtns = {}
	local tabs = {}
	local activePage = nil
	allDropdownClosers = {}

	local function setNav(page)
		activePage = page
		for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
		for name, nb in pairs(navBtns) do
			local active = (name == page)
			tw(nb.accent,{BackgroundTransparency=active and 0 or 1},0.15):Play()
			nb.lbl.Font = active and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
			nb.lbl:SetAttribute("tcKey", active and "white" or "sub")
			tw(nb.lbl,{TextColor3=active and K.white or K.sub},0.15):Play()
			if nb.icon then
				nb.icon:SetAttribute("tcKey", active and "white" or "sub")
				tw(nb.icon,{ImageColor3=active and K.white or K.sub},0.15):Play()
			end
			if nb.bg then
				tw(nb.bg,{BackgroundTransparency=active and 0 or 1},0.15):Play()
			end
			if nb.stroke then
				tw(nb.stroke,{Transparency=active and 0.35 or 1},0.15):Play()
			end
		end
		for name, tab in pairs(tabs) do
			tab.content.Visible = (name == page)
		end
	end

	local searchQuery = ""
	local function applySearch()
		local q = string.lower(searchQuery)
		local searching = q ~= ""
		for name, tab in pairs(tabs) do
			local hits = 0
			if tab.cards then
				for _, cardData in ipairs(tab.cards) do
					local cardHit = not searching or string.find(cardData.titleText, q, 1, true) ~= nil
					local itemHits = 0
					for _, it in ipairs(cardData.items) do
						local hit = cardHit or string.find(it.text, q, 1, true) ~= nil
						it.inst.Visible = hit
						if hit and searching then
							itemHits += 1
						end
					end
					if searching and cardHit and itemHits == 0 then
						hits += 1
					else
						hits += itemHits
					end
					cardData.frame.Visible = not searching or (itemHits > 0 or cardHit)
				end
			end
			local nb = navBtns[name]
			if nb then
				local fade = (searching and hits == 0) and 0.6 or 0
				nb.lbl.TextTransparency = fade
				if nb.icon then nb.icon.ImageTransparency = fade end
			end
		end
	end

	local searchBtn = makeCtrlBtn("search", "Search", false)
	searchBtn.LayoutOrder = 0
	ctrlFrame.Size = UDim2.new(0, 116, 0, 32)
	local searchIc = searchBtn:FindFirstChild("Icon")
	if searchIc then searchIc.Size = UDim2.new(0,16,0,16) end

	local searchBox = inst("TextBox",{
		Name="SearchBox", AutoLocalize=false,
		BackgroundColor3=K.bg, BorderSizePixel=0,
		Font=Enum.Font.BuilderSansMedium, Text="", PlaceholderText="Search",
		PlaceholderColor3=K.muted, TextColor3=K.text, TextSize=13,
		TextXAlignment=Enum.TextXAlignment.Left, ClearTextOnFocus=false,
		TextTruncate=Enum.TextTruncate.AtEnd, ClipsDescendants=true,
		Size=UDim2.new(0,0,0,28), Position=UDim2.new(1,-132,0.5,0), AnchorPoint=Vector2.new(1,0.5),
		ZIndex=7, Visible=false, TextEditable=false,
	}, titlebar)
	rnd(searchBox, 6)
	local searchStroke = brd(searchBox, "border", 1)
	pad(searchBox, 10, 10, 0, 0)
	registerThemeProp(searchBox, "BackgroundColor3", "bg")
	registerThemeProp(searchBox, "PlaceholderColor3", "muted")
	registerThemeProp(searchBox, "TextColor3", "text")

	local searchOpen = false
	local function paintSearchBtn()
		if searchOpen then
			tw(searchBtn,{BackgroundTransparency=0, BackgroundColor3=K.border},0.1):Play()
			if searchIc then tw(searchIc,{ImageColor3=K.white},0.1):Play() end
		else
			tw(searchBtn,{BackgroundTransparency=1},0.1):Play()
			if searchIc then tw(searchIc,{ImageColor3=K.sub},0.1):Play() end
		end
	end
	searchBtn.MouseLeave:Connect(function() task.defer(paintSearchBtn) end)

	local tagLayout = tagContainer:FindFirstChildOfClass("UIListLayout")
	local function searchFit()
		local right = titlebar.AbsoluteSize.X - 132
		local tagsRight = tagContainer.AbsolutePosition.X - titlebar.AbsolutePosition.X + (tagLayout and tagLayout.AbsoluteContentSize.X or 0)
		local w = right - tagsRight - 10
		if w >= 100 then return math.min(190, w), true end
		return 190, false
	end
	titlebar:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if not searchOpen then return end
		local w, fits = searchFit()
		searchBox.Size = UDim2.new(0, w, 0, 28)
		tagContainer.Visible = fits
	end)

	local function setSearchOpen(on)
		if on == searchOpen then return end
		searchOpen = on
		paintSearchBtn()
		if on then
			local w, fits = searchFit()
			searchBox.TextEditable = true
			searchBox.Visible = true
			tagContainer.Visible = fits
			tw(searchBox,{Size=UDim2.new(0,w,0,28)},0.2):Play()
			searchBox:CaptureFocus()
		else
			searchBox:ReleaseFocus()
			searchBox.TextEditable = false
			searchBox.Text = ""
			local t = tw(searchBox,{Size=UDim2.new(0,0,0,28)},0.15)
			t.Completed:Once(function()
				if not searchOpen then searchBox.Visible = false; tagContainer.Visible = true end
			end)
			t:Play()
		end
	end
	searchBtn.MouseButton1Click:Connect(function() setSearchOpen(not searchOpen) end)
	searchBox.Focused:Connect(function()
		if not searchOpen then searchBox:ReleaseFocus() return end
		searchStroke.Color = K.borderHi
	end)
	searchBox.FocusLost:Connect(function()
		searchStroke.Color = K.border
		task.delay(0.15, function()
			if searchOpen and searchBox.Text == "" and not searchBox:IsFocused() then setSearchOpen(false) end
		end)
	end)
	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		searchQuery = searchBox.Text
		applySearch()
	end)

	local function keyName(k)
		if not k or k == Enum.KeyCode.Unknown then return "None" end
		if k == Enum.UserInputType.MouseButton1 then return "MB1" end
		if k == Enum.UserInputType.MouseButton2 then return "MB2" end
		if k == Enum.UserInputType.MouseButton3 then return "MB3" end
		return k.Name
	end

	local popTarget
	local boundByKey = {}
	local function registerToggleBind(bindObj, oldKey, newKey)
		if oldKey and boundByKey[oldKey] then
			local list = boundByKey[oldKey]
			for i = #list, 1, -1 do
				if list[i] == bindObj then table.remove(list, i); break end
			end
			if #list == 0 then boundByKey[oldKey] = nil end
		end
		if newKey and newKey ~= Enum.KeyCode.Unknown then
			local list = boundByKey[newKey]
			if not list then list = {}; boundByKey[newKey] = list end
			list[#list + 1] = bindObj
		end
	end

	local popBackdrop = inst("TextButton",{
		Name="KeyPopBackdrop", BackgroundTransparency=1, Text="", AutoButtonColor=false,
		Size=UDim2.fromScale(1,1), ZIndex=400, Visible=false,
	}, sg)

	local pop = frame(sg,{name="KeyPop", colorKey="raised", size=UDim2.new(0,200,0,0), z=401})
	pop.AutomaticSize = Enum.AutomaticSize.Y
	pop.Visible = false
	rnd(pop, 8)
	brd(pop, "border", 1)
	pad(pop, 10, 10, 8, 10)
	inst("UIListLayout",{SortOrder=Enum.SortOrder.LayoutOrder, Padding=UDim.new(0,6)}, pop)

	local popTitle = lbl(pop,{text="Keybind", font=Enum.Font.BuilderSansBold, size=13, colorKey="white", sz=UDim2.new(1,0,0,18), z=402})
	popTitle.TextTruncate = Enum.TextTruncate.AtEnd
	popTitle.LayoutOrder = 1

	local keyRow = frame(pop,{name="KeyRow", trans=1, size=UDim2.new(1,0,0,26), z=402})
	keyRow.LayoutOrder = 2
	lbl(keyRow,{text="Key", size=12, colorKey="sub", sz=UDim2.new(0,60,1,0), z=403})
	local popKeyBtn = btn(keyRow,{
		name="Key", text="None", size=12, colorKey="bg", tcKey="text",
		sz=UDim2.new(0,110,0,26), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(1,0.5), z=403,
	})
	rnd(popKeyBtn, 6)
	brd(popKeyBtn, "border", 1)

	local modeRow = frame(pop,{name="ModeRow", trans=1, size=UDim2.new(1,0,0,26), z=402})
	modeRow.LayoutOrder = 3
	lbl(modeRow,{text="Mode", size=12, colorKey="sub", sz=UDim2.new(0,60,1,0), z=403})
	local seg = frame(modeRow,{name="Seg", colorKey="bg", size=UDim2.new(0,110,0,26), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(1,0.5), z=403})
	rnd(seg, 6)
	brd(seg, "border", 1)
	local modeBtns = {}
	for i, m in ipairs({"Toggle", "Hold"}) do
		local b = btn(seg,{
			name=m, text=m, size=12, colorKey="bg", tcKey="sub",
			sz=UDim2.new(0.5,-3,1,-6), pos=UDim2.new(i==1 and 0 or 0.5, i==1 and 3 or 0, 0, 3), z=404,
		})
		rnd(b, 4)
		modeBtns[m] = b
	end

	local popHint = lbl(pop,{text="Esc removes the key", size=11, colorKey="muted", sz=UDim2.new(1,0,0,14), z=402})
	popHint.LayoutOrder = 4

	local function paintPop()
		if not popTarget then return end
		popKeyBtn.Text = capturing and "..." or keyName(popTarget.getKey())
		for m, b in pairs(modeBtns) do
			local on = popTarget.getMode() == m
			b:SetAttribute("colorKey", on and "white" or "bg")
			b:SetAttribute("tcKey", on and "black" or "sub")
			b.BackgroundColor3 = on and K.white or K.bg
			b.TextColor3 = on and K.black or K.sub
		end
	end

	local popFollow
	local function closeKeyPop()
		capturing = false
		popTarget = nil
		if popFollow then popFollow:Disconnect(); popFollow = nil end
		pop.Visible = false
		popBackdrop.Visible = false
	end
	table.insert(allDropdownClosers, closeKeyPop)

	local function placePop(anchor, scroller)
		local ap, as = anchor.AbsolutePosition, anchor.AbsoluteSize
		if scroller then
			local sp, ss = scroller.AbsolutePosition, scroller.AbsoluteSize
			local cy = ap.Y + as.Y/2
			if cy < sp.Y or cy > sp.Y + ss.Y then
				pop.Visible = false
				return
			end
		end
		local vp = camera.ViewportSize
		local x = math.clamp(ap.X + as.X - 200, 4, vp.X - 204)
		local y = ap.Y + as.Y + 4
		if y + 124 > vp.Y then y = ap.Y - 128 end
		pop.Position = UDim2.fromOffset(x, y)
		pop.Visible = true
	end

	local function openKeyPop(target, anchor)
		for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
		popTarget = target
		popTitle.Text = target.title
		paintPop()
		local scroller = anchor:FindFirstAncestorWhichIsA("ScrollingFrame")
		placePop(anchor, scroller)
		popBackdrop.Visible = true
		popFollow = anchor:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			placePop(anchor, scroller)
		end)
	end

	local MOUSE_BINDS = {
		[Enum.UserInputType.MouseButton1] = "MB1",
		[Enum.UserInputType.MouseButton2] = "MB2",
		[Enum.UserInputType.MouseButton3] = "MB3",
	}
	local captureAt = 0
	popBackdrop.MouseButton1Click:Connect(closeKeyPop)
	popKeyBtn.MouseButton1Click:Connect(function()
		capturing = true
		captureAt = os.clock()
		paintPop()
	end)
	for m, b in pairs(modeBtns) do
		b.MouseButton1Click:Connect(function()
			if popTarget then popTarget.setMode(m); paintPop() end
		end)
	end

	bind(UIS.InputBegan, function(inp)
		if capturing then
			if not popTarget then capturing = false return end
			local isMouse = MOUSE_BINDS[inp.UserInputType] ~= nil
			if isMouse and inp.UserInputType == Enum.UserInputType.MouseButton1 and (os.clock() - captureAt) < 0.08 then
				return
			end
			if inp.KeyCode == Enum.KeyCode.Unknown and not isMouse then return end
			local k
			if isMouse then
				k = inp.UserInputType
			elseif inp.KeyCode ~= Enum.KeyCode.Escape and inp.KeyCode ~= Enum.KeyCode.Backspace then
				k = inp.KeyCode
			end
			popTarget.setKey(k)
			task.defer(function()
				capturing = false
				paintPop()
			end)
			return
		end
		local focused = UIS:GetFocusedTextBox()
		if focused and not (focused == searchBox and not searchOpen) then return end
		local list = boundByKey[inp.KeyCode] or (MOUSE_BINDS[inp.UserInputType] and boundByKey[inp.UserInputType])
		if list then
			for i = 1, #list do list[i].press(true) end
		end
	end)
	bind(UIS.InputEnded, function(inp)
		local list = boundByKey[inp.KeyCode] or (MOUSE_BINDS[inp.UserInputType] and boundByKey[inp.UserInputType])
		if list then
			for i = 1, #list do
				local t = list[i]
				if t.getMode() == "Hold" then t.press(false) end
			end
		end
	end)
	local keyboardless = UIS.TouchEnabled and not UIS.KeyboardEnabled

	if true then
		sidebar = frame(body,{
			name="Sidebar", colorKey="bg", trans=1,
			size=UDim2.new(0,SIDE_W,1,0), z=5,
		})
		rnd(sidebar, 10)
		frame(win,{
			name="SidebarSep",colorKey="border",
			size=UDim2.new(0,1,1,0),pos=UDim2.new(0,SIDE_W-1,0,0),z=15,
		})
		
		local profileH = 68

		sidebarScroll = inst("ScrollingFrame", {
			Name="SidebarScroll", Size=UDim2.new(1,0,1,-profileH), Position=UDim2.new(0,0,0,0),
			BackgroundTransparency=1, BorderSizePixel=0,
			ScrollBarThickness=0,
			ScrollingDirection=Enum.ScrollingDirection.Y,
			CanvasSize=UDim2.new(0,0,0,0),
			AutomaticCanvasSize=Enum.AutomaticSize.Y,
			ZIndex=6,
		}, sidebar)
		inst("UIListLayout", {
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,4),
		}, sidebarScroll)
		pad(sidebarScroll, 6, 6, 8, 8)

		local profileSection = frame(sidebar,{
			name="Profile", colorKey="bg", trans=1,
			size=UDim2.new(1,-1,0,profileH),
			pos=UDim2.new(0,0,1,0), anchor=Vector2.new(0,1),
			z=6,
		})

		frame(profileSection,{
			name="PSep", colorKey="border",
			size=UDim2.new(1,-16,0,1), pos=UDim2.new(0,8,0,0), z=7,
		})

		local AVA = 46
		local avatarHolder = frame(profileSection,{
			name="Avatar", colorKey="raised",
			size=UDim2.new(0,AVA,0,AVA),
			pos=UDim2.new(0,8,0.5,0), anchor=Vector2.new(0,0.5),
			z=7,
		})
		rnd(avatarHolder,99)
		brd(avatarHolder,"border",1)

		local avatarImg = inst("ImageLabel",{
			BackgroundTransparency=1, Image="",
			Size=UDim2.fromScale(1,1), ZIndex=8,
			ScaleType=Enum.ScaleType.Crop,
		}, avatarHolder)
		rnd(avatarImg,99)

		local statusDot = frame(profileSection,{
			name="OnlineDot", color=Color3.fromRGB(68, 210, 115),
			size=UDim2.new(0,10,0,10), pos=UDim2.new(0,8+AVA-9,0.5,AVA/2-9), z=10,
		})
		rnd(statusDot, 99)
		brd(statusDot, "bg", 2)

		local txtX = AVA + 16
		local nameLbl = lbl(profileSection,{
			text=player.DisplayName,
			font=Enum.Font.BuilderSansBold, size=14, colorKey="text",
			sz=UDim2.new(1,-txtX-4,0,18),
			pos=UDim2.new(0,txtX,0.5,-15), z=7,
		})
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local execLbl = lbl(profileSection,{
			text=config.ProfileSubtitle == "Username" and ("@" .. player.Name) or "",
			font=Enum.Font.BuilderSansMedium, size=12, colorKey="muted",
			sz=UDim2.new(1,-txtX-4,0,15),
			pos=UDim2.new(0,txtX,0.5,4), z=7,
		})
		execLbl.TextTruncate = Enum.TextTruncate.AtEnd

		task.spawn(function()
			local ok, thumb = pcall(function()
				return Players:GetUserThumbnailAsync(
					player.UserId,
					Enum.ThumbnailType.AvatarBust,
					Enum.ThumbnailSize.Size100x100
				)
			end)
			if ok and type(thumb) == "string" then avatarImg.Image = thumb end

			if config.ProfileSubtitle ~= "Username" then
				local execName = "Unknown"
				pcall(function()
					if identifyexecutor then
						execName = identifyexecutor()
					elseif getexecutorname then
						execName = getexecutorname()
					end
				end)
				execLbl.Text = execName
			end
		end)
	end

	local contentX = SIDE_W
	local contentArea = frame(body,{
		name="ContentArea", colorKey="bg", trans=1,
		size=UDim2.new(1,-contentX,1,0), pos=UDim2.new(0,contentX,0,0),
		clip=true, z=5,
	})
	rnd(contentArea, 10)

	do
		local BG_H = MOBILE and 150 or 220
		local BG_W = MOBILE and 470 or 680
		local bgGrad = ColorSequence.new({
			ColorSequenceKeypoint.new(0,   K.logoTop),
			ColorSequenceKeypoint.new(0.45,K.logoMid),
			ColorSequenceKeypoint.new(1,   K.logoBot),
		})
		-- background logo
		local bgWrap = frame(contentArea,{
			name="BgLogo", colorKey="bg", trans=1,
			size=UDim2.new(0,BG_W,0,BG_H),
			pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=1,
		})
		local bgImg = inst("ImageLabel",{
			Name="BgMark", BackgroundTransparency=1,
			Image=assetImage(LOGO), ImageColor3=K.white, ImageTransparency=0.88,
			ScaleType=Enum.ScaleType.Fit,
			Size=UDim2.fromScale(1,1), Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=1,
		}, bgWrap)
		local grad = inst("UIGradient",{Rotation=90,Color=bgGrad},bgImg)
		registerThemeUpdater(function()
			bgImg.ImageColor3 = K.white
			grad.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0,   K.logoTop),
				ColorSequenceKeypoint.new(0.45,K.logoMid),
				ColorSequenceKeypoint.new(1,   K.logoBot),
			})
		end, bgImg, true, { "white", "logoTop", "logoMid", "logoBot" })

		local bgScale = inst("UIScale",{Scale=1}, bgWrap)
		local _baseContentW = WIN_W - contentX
		contentArea:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			bgScale.Scale = math.max(1, contentArea.AbsoluteSize.X / _baseContentW)
		end)
	end

	local Window = { Gui = sg }
	local tabCount = 0
	local sidebarOrder = 0
	local tagCount = 0

	function Window:AddCategory(title)
		if not sidebarScroll then return end
		sidebarOrder = sidebarOrder + 1
		local cat = frame(sidebarScroll,{
			name="Cat_"..tostring(title or ""), trans=1,
			size=UDim2.new(1,0,0,24), z=6,
		})
		cat.LayoutOrder = sidebarOrder
		lbl(cat,{
			text=string.upper(tostring(title or "")),
			font=Enum.Font.BuilderSansBold, size=10, colorKey="muted",
			sz=UDim2.new(1,-8,0,14), pos=UDim2.new(0,8,0,6), z=7,
			ya=Enum.TextYAlignment.Center,
		}).TextTruncate = Enum.TextTruncate.AtEnd
		return cat
	end
	Window.AddSidebarCategory = Window.AddCategory

	local tooltipBg = frame(sg, {
		name="TooltipBg", colorKey="raised", z=179,
		size=UDim2.new(0,0,0,26),
	})
	tooltipBg.Visible = false
	tooltipBg.AutomaticSize = Enum.AutomaticSize.X
	rnd(tooltipBg, 5)
	brd(tooltipBg, "borderHi", 1)

	local tooltipLbl = lbl(tooltipBg, {
		name="Tooltip", text="", font=Enum.Font.BuilderSansMedium, size=12,
		colorKey="text", sz=UDim2.new(1,0,1,0),
		wrap=false, xa=Enum.TextXAlignment.Left, ya=Enum.TextYAlignment.Center,
		z=180,
	})
	pad(tooltipLbl, 8, 8, 0, 0)

	local function tooltipPos(x, y)
		local vpX, vpY = camera.ViewportSize.X, camera.ViewportSize.Y
		local w = tooltipBg.AbsoluteSize.X
		local px = math.clamp(x + 16, 4, vpX - w - 4)
		local py = math.clamp(y + 20, 4, vpY - 30)
		tooltipBg.Position = UDim2.fromOffset(px, py)
	end
	local function showTooltip(text, x, y)
		if not text or text == "" then return end
		tooltipLbl.Text = text
		tooltipBg.Visible = true
		tooltipPos(x, y)
	end
	local function moveTooltip(x, y)
		if tooltipBg.Visible then tooltipPos(x, y) end
	end
	local function hideTooltip()
		tooltipBg.Visible = false
	end

	function Window:CreateTag(text, bgColor, textColor, iconName, copyButton)
		tagCount = tagCount + 1
		if Silvester.active then bgColor, textColor = K.white, nil end
		local accent = bgColor
		local tWrap = frame(tagContainer,{
			name="Tag_"..text, colorKey="raised",
			size=UDim2.new(0,0,0,22), z=6,
		})
		tWrap.AutomaticSize = Enum.AutomaticSize.X
		tWrap.LayoutOrder = tagCount
		rnd(tWrap, 6)
		brd(tWrap, accent and shade(accent, 0.85) or "border", 1)

		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
			VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,4),
		}, tWrap)
		inst("UIPadding",{
			PaddingLeft=UDim.new(0,7), PaddingRight=UDim.new(0,7)
		}, tWrap)

		if iconName and lucide then
			local ic = img(tWrap,{
				name="Icon", img=getLucide(iconName, 14),
				color=accent, colorKey=not accent and "sub" or nil,
				sz=UDim2.new(0,13,0,13), z=7,
			})
			ic.LayoutOrder = 0
		end

		local tLbl = lbl(tWrap,{
			text=text, font=Enum.Font.BuilderSansMedium, size=12,
			color=textColor, colorKey=not textColor and "text" or nil,
			sz=UDim2.new(0,0,0,0), z=7, xa=Enum.TextXAlignment.Center, ya=Enum.TextYAlignment.Center,
		})
		tLbl.AutomaticSize = Enum.AutomaticSize.XY
		tLbl.LayoutOrder = 1

		if copyButton then
			tWrap.Active = true

			tWrap.MouseEnter:Connect(function(x, y) showTooltip("Click to copy", x, y) end)
			tWrap.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
			tWrap.MouseLeave:Connect(hideTooltip)

			tWrap.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				if setclipboard then
					setclipboard(text)
				elseif toclipboard then
					toclipboard(text)
				else
					return
				end
				showTooltip("Copied!", input.Position.X, input.Position.Y)
				task.delay(0.8, hideTooltip)
			end)
		end
	end

	local riskyAcknowledged = false

	local riskyModalOpen = false
	local riskyQueue = {}

	local function showRiskyConfirm(onYes, onNo, customText)
		if riskyAcknowledged then
			if onYes then onYes() end
			return
		end
		if riskyModalOpen then
			table.insert(riskyQueue, {onYes, onNo, customText})
			return
		end
		riskyModalOpen = true

		local backdrop = inst("TextButton", {
			Name="RiskyBackdrop", BackgroundColor3=Color3.new(0,0,0),
			BackgroundTransparency=1, Text="", AutoButtonColor=false,
			Size=UDim2.fromScale(1,1), ZIndex=500,
		}, sg)

		local card = inst("CanvasGroup", {
			Name="RiskyCard", BackgroundColor3=K.bg, GroupTransparency=1,
			Size=UDim2.new(0,320,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=501,
		}, backdrop)
		rnd(card,12)
		brd(card,"borderHi",1)
		registerThemeProp(card, "BackgroundColor3", "bg")
		local cardScale = inst("UIScale", {Scale=0.9}, card)
		pad(card,18,18,18,18)
		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,14),
		}, card)

		local iconLoaded = lucide and getLucide("triangle-alert", 22) ~= ""

		local header = inst("Frame",{
			Name="Header", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0, iconLoaded and 40 or 20), LayoutOrder=1, ZIndex=502,
		}, card)

		if iconLoaded then
			local iconBox = inst("Frame",{
				Name="IconBox", BackgroundColor3=RISKY, BackgroundTransparency=0.85,
				Size=UDim2.new(0,40,0,40), ZIndex=503,
			}, header)
			rnd(iconBox,10)
			img(iconBox,{
				name="Ic", img=getLucide("triangle-alert", 22),
				color=RISKY, sz=UDim2.new(0,22,0,22),
				pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=504,
			})
		end

		lbl(header,{
			text="Risky Feature", font=Enum.Font.BuilderSansBold, size=16, colorKey="text",
			sz=UDim2.new(1,iconLoaded and -52 or 0,0,20),
			pos=UDim2.new(0,iconLoaded and 52 or 0,0.5,0), anchor=Vector2.new(0,0.5), z=503,
		})

		local body = lbl(card,{
			text=customText or "Red features can get you detected or break stuff. Only turn them on if you know what they do.",
			font=Enum.Font.BuilderSans, size=13, colorKey="sub", wrap=true,
			sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=502, ya=Enum.TextYAlignment.Top,
		})
		body.LayoutOrder = 2
		body.AutomaticSize = Enum.AutomaticSize.Y

		local btnRow = inst("Frame",{
			Name="Btns", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0,36), LayoutOrder=3, ZIndex=502,
		}, card)

		local noBtn = btn(btnRow,{
			name="No", text="Cancel", font=Enum.Font.BuilderSansMedium, size=13,
			colorKey="raised", tcKey="sub",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(0,0,0,0), z=503,
		})
		rnd(noBtn,7)
		noBtn.MouseEnter:Connect(function() tw(noBtn,{BackgroundColor3=K.border},0.1):Play() end)
		noBtn.MouseLeave:Connect(function() tw(noBtn,{BackgroundColor3=K.raised},0.1):Play() end)

		local yesBtn = btn(btnRow,{
			name="Yes", text="I Understand", font=Enum.Font.BuilderSansBold, size=13,
			colorKey="white", tcKey="black",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(1,0,0,0), anchor=Vector2.new(1,0), z=503,
		})
		rnd(yesBtn,7)
		yesBtn.MouseEnter:Connect(function() tw(yesBtn,{BackgroundColor3=shade(K.white,0.85)},0.1):Play() end)
		yesBtn.MouseLeave:Connect(function() tw(yesBtn,{BackgroundColor3=K.white},0.1):Play() end)

		local function close(confirmed)
			riskyModalOpen = false
			tw(backdrop,{BackgroundTransparency=1},0.12):Play()
			tw(card,{GroupTransparency=1},0.12):Play()
			local st = tw(cardScale,{Scale=0.92},0.12)
			st.Completed:Once(function() backdrop:Destroy() end)
			st:Play()

			if confirmed then
				riskyAcknowledged = true
				if onYes then onYes() end
			elseif onNo then
				onNo()
			end

			local nextItem = table.remove(riskyQueue, 1)
			if nextItem then
				task.defer(showRiskyConfirm, nextItem[1], nextItem[2], nextItem[3])
			end
		end

		noBtn.MouseButton1Click:Connect(function() close(false) end)
		yesBtn.MouseButton1Click:Connect(function() close(true) end)
		backdrop.MouseButton1Click:Connect(function() close(false) end)

		tw(backdrop,{BackgroundTransparency=0.45},0.16):Play()
		tw(card,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
		tw(cardScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
	end

	local betaAcknowledged = false

	local betaModalOpen = false
	local betaQueue = {}

	local function showBetaConfirm(onYes, onNo, customText)
		if betaAcknowledged then
			if onYes then onYes() end
			return
		end
		if betaModalOpen then
			table.insert(betaQueue, {onYes, onNo, customText})
			return
		end
		betaModalOpen = true

		local backdrop = inst("TextButton", {
			Name="BetaBackdrop", BackgroundColor3=Color3.new(0,0,0),
			BackgroundTransparency=1, Text="", AutoButtonColor=false,
			Size=UDim2.fromScale(1,1), ZIndex=500,
		}, sg)

		local card = inst("CanvasGroup", {
			Name="BetaCard", BackgroundColor3=K.bg, GroupTransparency=1,
			Size=UDim2.new(0,320,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=501,
		}, backdrop)
		rnd(card,12)
		brd(card,"borderHi",1)
		registerThemeProp(card, "BackgroundColor3", "bg")
		local cardScale = inst("UIScale", {Scale=0.9}, card)
		pad(card,18,18,18,18)
		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,14),
		}, card)

		local iconLoaded = lucide and getLucide("flask-conical", 22) ~= ""

		local header = inst("Frame",{
			Name="Header", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0, iconLoaded and 40 or 20), LayoutOrder=1, ZIndex=502,
		}, card)

		if iconLoaded then
			local iconBox = inst("Frame",{
				Name="IconBox", BackgroundColor3=BETA, BackgroundTransparency=0.85,
				Size=UDim2.new(0,40,0,40), ZIndex=503,
			}, header)
			rnd(iconBox,10)
			img(iconBox,{
				name="Ic", img=getLucide("flask-conical", 22),
				color=BETA, sz=UDim2.new(0,22,0,22),
				pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=504,
			})
		end

		lbl(header,{
			text="Beta Feature", font=Enum.Font.BuilderSansBold, size=16, colorKey="text",
			sz=UDim2.new(1,iconLoaded and -52 or 0,0,20),
			pos=UDim2.new(0,iconLoaded and 52 or 0,0.5,0), anchor=Vector2.new(0,0.5), z=503,
		})

		local body = lbl(card,{
			text=customText or "Yellow features are still being tested and can be buggy or change at any time.",
			font=Enum.Font.BuilderSans, size=13, colorKey="sub", wrap=true,
			sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=502, ya=Enum.TextYAlignment.Top,
		})
		body.LayoutOrder = 2
		body.AutomaticSize = Enum.AutomaticSize.Y

		local btnRow = inst("Frame",{
			Name="Btns", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0,36), LayoutOrder=3, ZIndex=502,
		}, card)

		local noBtn = btn(btnRow,{
			name="No", text="Cancel", font=Enum.Font.BuilderSansMedium, size=13,
			colorKey="raised", tcKey="sub",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(0,0,0,0), z=503,
		})
		rnd(noBtn,7)
		noBtn.MouseEnter:Connect(function() tw(noBtn,{BackgroundColor3=K.border},0.1):Play() end)
		noBtn.MouseLeave:Connect(function() tw(noBtn,{BackgroundColor3=K.raised},0.1):Play() end)

		local yesBtn = btn(btnRow,{
			name="Yes", text="I Understand", font=Enum.Font.BuilderSansBold, size=13,
			colorKey="white", tcKey="black",
			sz=UDim2.new(0.5,-4,1,0), pos=UDim2.new(1,0,0,0), anchor=Vector2.new(1,0), z=503,
		})
		rnd(yesBtn,7)
		yesBtn.MouseEnter:Connect(function() tw(yesBtn,{BackgroundColor3=shade(K.white,0.85)},0.1):Play() end)
		yesBtn.MouseLeave:Connect(function() tw(yesBtn,{BackgroundColor3=K.white},0.1):Play() end)

		local function close(confirmed)
			betaModalOpen = false
			tw(backdrop,{BackgroundTransparency=1},0.12):Play()
			tw(card,{GroupTransparency=1},0.12):Play()
			local st = tw(cardScale,{Scale=0.92},0.12)
			st.Completed:Once(function() backdrop:Destroy() end)
			st:Play()

			if confirmed then
				betaAcknowledged = true
				if onYes then onYes() end
			elseif onNo then
				onNo()
			end

			local nextItem = table.remove(betaQueue, 1)
			if nextItem then
				task.defer(showBetaConfirm, nextItem[1], nextItem[2], nextItem[3])
			end
		end

		noBtn.MouseButton1Click:Connect(function() close(false) end)
		yesBtn.MouseButton1Click:Connect(function() close(true) end)
		backdrop.MouseButton1Click:Connect(function() close(false) end)

		tw(backdrop,{BackgroundTransparency=0.45},0.16):Play()
		tw(card,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
		tw(cardScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
	end

	-- why a locked feature cannot be used (missing executor function and so on); just an OK button
	local function showLockedNotice(reason)
		local backdrop = inst("TextButton", {
			Name="LockedBackdrop", BackgroundColor3=Color3.new(0,0,0),
			BackgroundTransparency=1, Text="", AutoButtonColor=false,
			Size=UDim2.fromScale(1,1), ZIndex=500,
		}, sg)

		local card = inst("CanvasGroup", {
			Name="LockedCard", BackgroundColor3=K.bg, GroupTransparency=1,
			Size=UDim2.new(0,320,0,0), AutomaticSize=Enum.AutomaticSize.Y,
			Position=UDim2.fromScale(0.5,0.5), AnchorPoint=Vector2.new(0.5,0.5),
			ZIndex=501,
		}, backdrop)
		rnd(card,12)
		brd(card,"borderHi",1)
		local cardScale = inst("UIScale", {Scale=0.9}, card)
		pad(card,18,18,18,18)
		inst("UIListLayout",{
			FillDirection=Enum.FillDirection.Vertical,
			SortOrder=Enum.SortOrder.LayoutOrder,
			Padding=UDim.new(0,14),
		}, card)

		local iconLoaded = lucide and getLucide("lock", 22) ~= ""
		local header = inst("Frame",{
			Name="Header", BackgroundTransparency=1,
			Size=UDim2.new(1,0,0, iconLoaded and 40 or 20), LayoutOrder=1, ZIndex=502,
		}, card)
		if iconLoaded then
			local iconBox = inst("Frame",{
				Name="IconBox", BackgroundColor3=K.sub, BackgroundTransparency=0.85,
				Size=UDim2.new(0,40,0,40), ZIndex=503,
			}, header)
			rnd(iconBox,10)
			img(iconBox,{
				name="Ic", img=getLucide("lock", 22),
				colorKey="sub", sz=UDim2.new(0,22,0,22),
				pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=504,
			})
		end
		lbl(header,{
			text="Locked", font=Enum.Font.BuilderSansBold, size=16, colorKey="text",
			sz=UDim2.new(1,iconLoaded and -52 or 0,0,20),
			pos=UDim2.new(0,iconLoaded and 52 or 0,0.5,0), anchor=Vector2.new(0,0.5), z=503,
		})

		local body = lbl(card,{
			text=reason, font=Enum.Font.BuilderSans, size=13, colorKey="sub", wrap=true,
			sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=502, ya=Enum.TextYAlignment.Top,
		})
		body.LayoutOrder = 2
		body.AutomaticSize = Enum.AutomaticSize.Y

		local okBtn = btn(card,{
			name="Ok", text="OK", font=Enum.Font.BuilderSansBold, size=13,
			colorKey="white", tcKey="black",
			sz=UDim2.new(1,0,0,36), pos=UDim2.new(0,0,0,0), z=503,
		})
		okBtn.LayoutOrder = 3
		rnd(okBtn,7)

		local function close()
			tw(backdrop,{BackgroundTransparency=1},0.12):Play()
			tw(card,{GroupTransparency=1},0.12):Play()
			local st = tw(cardScale,{Scale=0.92},0.12)
			st.Completed:Once(function() backdrop:Destroy() end)
			st:Play()
		end
		okBtn.MouseButton1Click:Connect(close)
		backdrop.MouseButton1Click:Connect(close)

		tw(backdrop,{BackgroundTransparency=0.45},0.16):Play()
		tw(card,{GroupTransparency=0},0.16,Enum.EasingStyle.Quint):Play()
		tw(cardScale,{Scale=1},0.2,Enum.EasingStyle.Back):Play()
	end

	local DEFAULT_LOCK_REASON = "Your executor is lacking functions to support this feature."

	local function attachElementMethods(target, container, itemBucket, getMaxCtrlW, onRowAdded)
		local rowCounter = 0
		local hasRows = false

		local function nextOrder()
			rowCounter = rowCounter + 1
			return rowCounter
		end

		local function makeRow(title, subtitle, iconName, risky, tooltipText, beta)
			local isFirst = not hasRows
			hasRows = true
			local orderInCard = nextOrder()
			local accentColor = risky and RISKY or beta and BETA or nil
			local rowH = subtitle and 46 or 36
			local r = frame(container,{
				name="Row_"..title, colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,rowH), z=7,
			})
			r.LayoutOrder = orderInCard
			table.insert(itemBucket, {inst=r, text=string.lower(title .. " " .. (subtitle or ""))})
			if onRowAdded then onRowAdded() end

			if not isFirst then
				frame(r,{
					name="Div", colorKey="border", trans=0.6,
					size=UDim2.new(1,-ROW_PAD*2,0,1), pos=UDim2.new(0,ROW_PAD,0,0), z=8,
				})
			end

			if tooltipText and tooltipText ~= "" then
				r.MouseEnter:Connect(function(x, y) showTooltip(tooltipText, x, y) end)
				r.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
				r.MouseLeave:Connect(hideTooltip)
			end

			local textOffset = (iconName and lucide) and (ROW_PAD+24) or ROW_PAD

			if iconName and lucide then
				img(r,{
					name="Icon", img=getLucide(iconName, 18),
					color=accentColor, colorKey=not accentColor and "sub" or nil,
					sz=UDim2.new(0,17,0,17), pos=UDim2.new(0,ROW_PAD,0.5,0), anchor=Vector2.new(0,0.5), z=8,
				})
			end

			local titleLbl = lbl(r,{
				name="Title", text=title, font=Enum.Font.BuilderSansMedium, size=13,
				color=accentColor, colorKey=not accentColor and "text" or nil,
				sz=UDim2.new(0.6,0,0,18),
				pos=UDim2.new(0,textOffset,0, subtitle and 6 or 9), z=8,
			})
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
			if subtitle then
				local subLbl = lbl(r,{
					name="Sub", text=subtitle, font=Enum.Font.BuilderSans, size=11, colorKey="muted",
					sz=UDim2.new(0.6,0,0,14), pos=UDim2.new(0,textOffset,0,24), z=8,
				})
				subLbl.TextTruncate = Enum.TextTruncate.AtEnd
			end

			r:SetAttribute("TextX", textOffset)
			return r
		end

		local function fitRow(r, ctrl)
			local textX = r:GetAttribute("TextX") or ROW_PAD
			local titleLbl = r:FindFirstChild("Title")
			local subLbl = r:FindFirstChild("Sub")
			local function apply()
				local wOff = -(textX + ctrl.Size.X.Offset + ROW_PAD + 8)
				if titleLbl then titleLbl.Size = UDim2.new(1, wOff, 0, titleLbl.Size.Y.Offset) end
				if subLbl then subLbl.Size = UDim2.new(1, wOff, 0, subLbl.Size.Y.Offset) end
			end
			apply()
			ctrl:GetPropertyChangedSignal("Size"):Connect(apply)
		end

		local function makeLockBadge(r, ctrl, fadeTarget)
			fadeTarget = fadeTarget or ctrl
			local pill = frame(r,{
				name="Locked", colorKey="raised", trans=0,
				size=UDim2.new(0,0,0,20), pos=UDim2.new(1,0,0.5,0), anchor=Vector2.new(1,0.5), z=9,
			})
			pill.AutomaticSize = Enum.AutomaticSize.X
			pill.Visible = false
			rnd(pill,99)
			pad(pill,7,7,0,0)
			inst("UIListLayout",{
				FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
				VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,4),
			}, pill)
			if lucide and getLucide("lock", 12) ~= "" then
				img(pill,{
					name="Ic", img=getLucide("lock", 12), colorKey="muted",
					sz=UDim2.new(0,11,0,11), z=10,
				}).LayoutOrder = 1
			end
			local t = lbl(pill,{
				text="Locked", font=Enum.Font.BuilderSansMedium, size=10, colorKey="muted",
				sz=UDim2.new(0,0,1,0), z=10,
			})
			t.AutomaticSize = Enum.AutomaticSize.X
			t.LayoutOrder = 2

			return function(on)
				pill.Visible = on
				pill.Position = UDim2.new(1, -(ROW_PAD + ctrl.Size.X.Offset + 6), 0.5, 0)
				local fade = on and 0.55 or 0
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.TextTransparency = fade end
				end
				local icon = r:FindFirstChild("Icon")
				if icon then icon.ImageTransparency = fade end
				if fadeTarget:IsA("GuiObject") then fadeTarget.BackgroundTransparency = on and 0.5 or 0 end
				local textX = r:GetAttribute("TextX") or ROW_PAD
				local extra = on and ((pill.AbsoluteSize.X > 0 and pill.AbsoluteSize.X or 58) + 6) or 0
				for _, n in ipairs({"Title", "Sub"}) do
					local l = r:FindFirstChild(n)
					if l then l.Size = UDim2.new(1, -(textX + ctrl.Size.X.Offset + ROW_PAD + 8 + extra), 0, l.Size.Y.Offset) end
				end
			end
		end

		local function makeSliderRow(title, iconName, risky, tooltipText, beta)
			local isFirst = not hasRows
			hasRows = true
			local orderInCard = nextOrder()
			local accentColor = risky and RISKY or beta and BETA or nil
			local r = frame(container,{
				name="SlRow_"..title, colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,52), z=7,
			})
			r.LayoutOrder = orderInCard
			table.insert(itemBucket, {inst=r, text=string.lower(title)})
			if onRowAdded then onRowAdded() end

			if not isFirst then
				frame(r,{
					name="Div", colorKey="border", trans=0.6,
					size=UDim2.new(1,-ROW_PAD*2,0,1), pos=UDim2.new(0,ROW_PAD,0,0), z=8,
				})
			end

			if tooltipText and tooltipText ~= "" then
				r.MouseEnter:Connect(function(x, y) showTooltip(tooltipText, x, y) end)
				r.MouseMoved:Connect(function(x, y) moveTooltip(x, y) end)
				r.MouseLeave:Connect(hideTooltip)
			end

			local textOffset = (iconName and lucide) and (ROW_PAD+24) or ROW_PAD

			if iconName and lucide then
				img(r,{
					name="Icon", img=getLucide(iconName, 18),
					color=accentColor, colorKey=not accentColor and "sub" or nil,
					sz=UDim2.new(0,17,0,17), pos=UDim2.new(0,ROW_PAD,0,8), z=8,
				})
			end

			lbl(r,{
				text=title, font=Enum.Font.BuilderSansMedium, size=13,
				color=accentColor, colorKey=not accentColor and "text" or nil,
				sz=UDim2.new(1,-(textOffset + ROW_PAD + 84),0,18), pos=UDim2.new(0,textOffset,0,8), z=8,
			}).TextTruncate = Enum.TextTruncate.AtEnd

			return r
		end

		function target:AddToggle(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Toggle", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			local lockReason = opts.Locked and (typeof(opts.Locked)=="string" and opts.Locked or DEFAULT_LOCK_REASON) or nil
			local flagGuard = opts.Risky and function(proceed) showRiskyConfirm(proceed, nil, typeof(opts.Risky)=="string" and opts.Risky or nil) end
				or opts.Beta and function(proceed) showBetaConfirm(proceed, nil, typeof(opts.Beta)=="string" and opts.Beta or nil) end
				or nil
			local function guard(proceed)
				if lockReason then showLockedNotice(lockReason) return end
				if flagGuard then flagGuard(proceed) else proceed() end
			end
			local ctl = frame(r,{
				name="Ctl", trans=1,
				size=UDim2.new(0,40,0,22), pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=9,
			})
			inst("UIListLayout",{
				FillDirection=Enum.FillDirection.Horizontal, SortOrder=Enum.SortOrder.LayoutOrder,
				HorizontalAlignment=Enum.HorizontalAlignment.Right, VerticalAlignment=Enum.VerticalAlignment.Center,
				Padding=UDim.new(0,5),
			}, ctl)
			local tog = makeToggle(ctl, (not lockReason) and opts.Default or false, guard)
			tog.frame.LayoutOrder = 2
			tog.frame.ZIndex = 9

			local bindKey = typeof(opts.Keybind) == "EnumItem" and opts.Keybind ~= Enum.KeyCode.Unknown and opts.Keybind or nil
			local bindMode = opts.KeyMode == "Hold" and "Hold" or "Toggle"
			local keyChanged = Instance.new("BindableEvent")
			local modeChanged = Instance.new("BindableEvent")
			local chip, chipLbl, dots, bindObj
			local spacer = opts.Keybind == false and not keyboardless

			local function refreshCtl()
				local w = 40
				if dots or spacer then w += 24 end
				if opts.Keybind ~= false and not keyboardless then
					if bindKey then
						if not chip then
							chip = frame(ctl,{name="KeyChip", colorKey="bg", size=UDim2.new(0,26,0,19), z=10})
							chip.LayoutOrder = 1
							rnd(chip, 5)
							brd(chip, "border", 1)
							chipLbl = lbl(chip,{text="", size=10, colorKey="sub", xa=Enum.TextXAlignment.Center, z=11})
						end
						local txt = bindMode == "Hold" and ("Hold " .. keyName(bindKey)) or keyName(bindKey)
						chipLbl.Text = txt
						local tx = 26
						pcall(function() tx = TextService:GetTextSize(txt, 10, Enum.Font.BuilderSansMedium, Vector2.new(1000, 19)).X + 12 end)
						chip.Size = UDim2.new(0, tx, 0, 19)
						chip.Visible = true
						w += tx + 5
					elseif chip then
						chip.Visible = false
					end
				end
				ctl.Size = UDim2.new(0, w, 0, 22)
			end

			keyChanged.Parent = ctl
			modeChanged.Parent = ctl
			if opts.Keybind ~= false and not keyboardless then
				dots = btn(ctl,{name="KeyMenu", text=lucide and "" or "...", size=12, colorKey="raised", tcKey="muted", trans=1, sz=UDim2.new(0,19,0,22), z=10})
				dots.LayoutOrder = 3
				rnd(dots, 5)
				local dotsIc
				if lucide then
					dotsIc = img(dots,{img=getLucide("ellipsis-vertical", 14), colorKey="muted", sz=UDim2.new(0,14,0,14), pos=UDim2.new(0.5,0,0.5,0), anchor=Vector2.new(0.5,0.5), z=11})
				end
				dots.MouseEnter:Connect(function()
					tw(dots,{BackgroundTransparency=0, BackgroundColor3=K.border},0.1):Play()
					if dotsIc then tw(dotsIc,{ImageColor3=K.white},0.1):Play() end
				end)
				dots.MouseLeave:Connect(function()
					tw(dots,{BackgroundTransparency=1},0.1):Play()
					if dotsIc then tw(dotsIc,{ImageColor3=K.muted},0.1):Play() end
				end)

				bindObj = {
					title = opts.Title or "Toggle",
					getKey = function() return bindKey end,
					getMode = function() return bindMode end,
					setKey = function(k)
						if k == Enum.KeyCode.Unknown then k = nil end
						local prev = bindKey
						bindKey = k
						registerToggleBind(bindObj, prev, k)
						refreshCtl()
						keyChanged:Fire(k or Enum.KeyCode.Unknown)
					end,
					setMode = function(m)
						bindMode = m == "Hold" and "Hold" or "Toggle"
						refreshCtl()
						modeChanged:Fire(bindMode)
					end,
					press = function(down)
						if lockReason then return end
						if bindMode == "Hold" then
							if down ~= tog.getState() then tog.request(down) end
						elseif down then
							tog.request(not tog.getState())
						end
					end,
				}
				if bindKey then registerToggleBind(bindObj, nil, bindKey) end
				dots.MouseButton1Click:Connect(function() openKeyPop(bindObj, dots) end)
			end
			if spacer then
				frame(ctl,{name="KeySpace", trans=1, size=UDim2.new(0,19,0,22), z=9}).LayoutOrder = 3
			end
			refreshCtl()
			fitRow(r, ctl)
			local showLock = makeLockBadge(r, ctl, tog.frame)

			if opts.Callback then
				tog.changed:Connect(guarded(opts.Callback))
			end

			local toggleObj = {
				SetKeybind = function(_, key, mode)
					if not bindObj then return end
					if mode then bindObj.setMode(mode) end
					bindObj.setKey(key)
				end,
				GetKeybind = function() return bindKey, bindMode end,
				Keybind = {
					Get = function() return bindKey or Enum.KeyCode.Unknown end,
					Set = function(_, key) if bindObj then bindObj.setKey(key) end end,
					Changed = keyChanged.Event,
				},
				KeyMode = {
					Get = function() return bindMode end,
					Set = function(_, mode) if bindObj then bindObj.setMode(mode) end end,
					Changed = modeChanged.Event,
				},
				Set = function(_, state)
					withUIMainIdentity(function()
						if state and lockReason then return end
						if tog.getState() ~= state then
							local okAnim = pcall(tog.set, state, true)
							if not okAnim then pcall(tog.set, state, false) end
						end
						if opts.Callback then
							safeCall(opts.Callback, state)
						end
					end)
				end,
				_offNoAnim = function()
					withUIMainIdentity(function()
						if tog.getState() then pcall(tog.set, false, false) end
						if opts.Callback then safeCall(opts.Callback, false) end
					end)
				end,
				Get = function()
					return tog.getState()
				end,
				Changed = tog.changed,
				Lock = function(_, reason)
					withUIMainIdentity(function()
						lockReason = typeof(reason)=="string" and reason or DEFAULT_LOCK_REASON
						if tog.getState() then
							pcall(tog.set, false, true)
							if opts.Callback then safeCall(opts.Callback, false) end
						end
						showLock(true)
					end)
				end,
				Unlock = function()
					lockReason = nil
					showLock(false)
				end,
				IsLocked = function()
					return lockReason ~= nil
				end,
			}
			if lockReason then showLock(true) end
			table.insert(allToggles, toggleObj)
			return toggleObj
		end

		function target:AddSlider(opts)
			opts = opts or {}
			local minV = opts.Min or 0
			local maxV = opts.Max or 100
			local initVal = opts.Default ~= nil and opts.Default or minV
			local decimals = opts.Decimals or opts.Rounding
			local showMax = opts.ShowMax ~= false
			local suffix = opts.Suffix or ""

			local r = makeSliderRow(opts.Title or "Slider", opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			local sl = makeSlider(r, minV, maxV, initVal, decimals)
			sl.frame.Position = UDim2.new(0,ROW_PAD,0,26)
			sl.frame.Size     = UDim2.new(1,-ROW_PAD*2,sl.frame.Size.Y.Scale,sl.frame.Size.Y.Offset)
			sl.frame.ZIndex   = 8

			local function fmtNum(n)
				if decimals then
					return (string.format("%." .. tostring(decimals) .. "f", n):gsub("(%..-)0+$", "%1"):gsub("%.$", ""))
				end
				return tostring(math.round(n))
			end
			local function fmtLabel(n)
				local vStr = fmtNum(n) .. suffix
				if showMax then
					return vStr .. " / " .. fmtNum(maxV) .. suffix
				end
				return vStr
			end

			local valLbl = lbl(r,{
				text=fmtLabel(initVal),
				font=Enum.Font.BuilderSansBold, size=12, colorKey="sub",
				sz=UDim2.new(0,82,0,18),
				pos=UDim2.new(1,-ROW_PAD,0,8), anchor=Vector2.new(1,0),
				xa=Enum.TextXAlignment.Right, z=9,
			})
			valLbl.TextTruncate = Enum.TextTruncate.AtEnd
			local shown = valLbl.Text
			sl.changed:Connect(function(v)
				local s = fmtLabel(v)
				if s ~= shown then shown = s; valLbl.Text = s end
			end)

			if opts.Callback then
				sl.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, value)
					sl.setValue(value)
				end,
				Get = function()
					return sl.getValue()
				end,
				Changed = sl.changed,
			}
		end

		function target:AddButton(opts)
			opts = opts or {}
			local fullW = opts.FullWidth == true
			if fullW then
				local isFirst = not hasRows
				hasRows = true
				local orderInCard = nextOrder()
				local wrap = frame(container,{
					name="BtnRow", trans=1, size=UDim2.new(1,0,0,36), z=7,
				})
				wrap.LayoutOrder = orderInCard
				local btnText = opts.Text or opts.Title or opts.ButtonText or "Button"
				table.insert(itemBucket, {inst=wrap, text=string.lower(btnText)})
				if not isFirst then
					frame(wrap,{
						name="Div", colorKey="border", trans=0.6,
						size=UDim2.new(1,-ROW_PAD*2,0,1), pos=UDim2.new(0,ROW_PAD,0,0), z=8,
					})
				end
				local ab = btn(wrap,{
					text=btnText, font=Enum.Font.BuilderSansMedium, size=12,
					colorKey="bg", tcKey="white",
					sz=UDim2.new(1,-ROW_PAD*2,0,26), pos=UDim2.new(0.5,0,0.5,1), anchor=Vector2.new(0.5,0.5), z=9,
				})
				rnd(ab,6)
				brd(ab,"border",1)
				ab.MouseEnter:Connect(function() ab:SetAttribute("Hovered", true); tw(ab,{BackgroundColor3=K.border},0.1):Play() end)
				ab.MouseLeave:Connect(function() ab:SetAttribute("Hovered", false); tw(ab,{BackgroundColor3=K.bg},0.1):Play() end)
				ab.MouseButton1Click:Connect(function()
					if opts.Callback then safeCall(opts.Callback) end
				end)
				return ab
			end

			local r = makeRow(opts.Title or "Button", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local btnText = opts.ButtonText or opts.Text or "Execute"
			local bW = 64
			pcall(function() bW = math.clamp(TextService:GetTextSize(btnText, 12, Enum.Font.BuilderSansMedium, Vector2.new(1000, 26)).X + 20, 62, 124) end)

			local ab = btn(r,{
				text=btnText, font=Enum.Font.BuilderSansMedium, size=12,
				colorKey="bg", tcKey="white",
				sz=UDim2.new(0,bW,0,26), pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=9,
			})
			rnd(ab,6)
			brd(ab,"border",1)
			fitRow(r, ab)

			ab.MouseEnter:Connect(function()
				ab:SetAttribute("Hovered", true)
				tw(ab,{BackgroundColor3=K.border},0.1):Play()
			end)
			ab.MouseLeave:Connect(function()
				ab:SetAttribute("Hovered", false)
				tw(ab,{BackgroundColor3=K.bg},0.1):Play()
			end)
			local function fireButton()
				if opts.Callback then safeCall(opts.Callback) end
				tw(ab,{BackgroundColor3=K.white,TextColor3=K.black},0.08):Play()
				task.delay(0.16,function()
					tw(ab,{BackgroundColor3=K.bg,TextColor3=K.white},0.12):Play()
				end)
			end
			local lockReason = opts.Locked and (typeof(opts.Locked)=="string" and opts.Locked or DEFAULT_LOCK_REASON) or nil
			local showLock = makeLockBadge(r, ab)
			if lockReason then showLock(true) end
			ab.MouseButton1Click:Connect(function()
				if lockReason then
					showLockedNotice(lockReason)
				elseif opts.Risky then
					showRiskyConfirm(fireButton, nil, typeof(opts.Risky)=="string" and opts.Risky or nil)
				elseif opts.Beta then
					showBetaConfirm(fireButton, nil, typeof(opts.Beta)=="string" and opts.Beta or nil)
				else
					fireButton()
				end
			end)

			return ab
		end

		function target:AddLabel(text, iconName)
			local isFirst = not hasRows
			hasRows = true
			local orderInCard = nextOrder()
			local r = frame(container,{
				name="LblRow", colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,28), z=7,
			})
			r.LayoutOrder = orderInCard
			table.insert(itemBucket, {inst=r, text=string.lower(text or "")})
			if onRowAdded then onRowAdded() end

			if not isFirst then
				frame(r,{
					name="Div", colorKey="border", trans=0.6,
					size=UDim2.new(1,-ROW_PAD*2,0,1), pos=UDim2.new(0,ROW_PAD,0,0), z=8,
				})
			end

			local textOffset = (iconName and lucide) and (ROW_PAD+24) or ROW_PAD

			if iconName and lucide then
				img(r,{
					name="Icon", img=getLucide(iconName, 16),
					colorKey="sub", sz=UDim2.new(0,16,0,16), pos=UDim2.new(0,ROW_PAD,0.5,0), anchor=Vector2.new(0,0.5), z=8,
				})
			end

			local l = lbl(r,{
				text=text or "", font=Enum.Font.BuilderSans, size=12, colorKey="sub",
				sz=UDim2.new(1,-(textOffset + ROW_PAD),1,0), pos=UDim2.new(0,textOffset,0,0), z=8,
			})
			l.TextTruncate = Enum.TextTruncate.AtEnd

			local shown = l.Text
			return {
				Set = function(_, newText)
					if newText ~= shown then shown = newText; l.Text = newText end
				end,
				Get = function() return l.Text end,
			}
		end

		function target:AddSubheader(text)
			local orderInCard = nextOrder()
			hasRows = false
			local r = frame(container,{
				name="Subhdr", trans=1,
				size=UDim2.new(1,0,0,24), z=7,
			})
			r.LayoutOrder = orderInCard
			table.insert(itemBucket, {inst=r, text=string.lower(text or "")})
			if onRowAdded then onRowAdded() end

			lbl(r,{
				text=text or "", font=Enum.Font.BuilderSansMedium, size=12, colorKey="muted",
				sz=UDim2.new(1,-ROW_PAD*2,1,0), pos=UDim2.new(0,ROW_PAD,0,2), z=8,
				ya=Enum.TextYAlignment.Bottom,
			}).TextTruncate = Enum.TextTruncate.AtEnd
			return r
		end
		target.AddSectionHeader = target.AddSubheader

		function target:AddDivider()
			local orderInCard = nextOrder()
			hasRows = false
			local r = frame(container,{
				name="Divider", trans=1,
				size=UDim2.new(1,0,0,10), z=7,
			})
			r.LayoutOrder = orderInCard
			frame(r,{
				name="Line", colorKey="border", trans=0.5,
				size=UDim2.new(1,-ROW_PAD*2,0,1), pos=UDim2.new(0,ROW_PAD,0.5,0), anchor=Vector2.new(0,0.5), z=8,
			})
			return r
		end
		target.AddSeparator = target.AddDivider

		function target:AddConsole(opts)
			opts = opts or {}
			local orderInCard = nextOrder()
			hasRows = true
			local h = opts.Height or 120
			local titleH = opts.Title and 22 or 0

			local wrap = frame(container,{
				name="ConsoleRow", colorKey="bg", trans=1,
				size=UDim2.new(1,0,0,h+titleH+10), z=7,
			})
			wrap.LayoutOrder = orderInCard
			table.insert(itemBucket, {inst=wrap, text=string.lower(opts.Title or "console")})
			pad(wrap, ROW_PAD, ROW_PAD, 4, 6)
			if onRowAdded then onRowAdded() end

			if opts.Title then
				lbl(wrap,{
					text=opts.Title, font=Enum.Font.BuilderSansMedium, size=12, colorKey="text",
					sz=UDim2.new(1,0,0,18), pos=UDim2.new(0,0,0,0), z=8,
				})
			end

			local box = frame(wrap,{
				name="Box", colorKey="bg", clip=true,
				size=UDim2.new(1,0,0,h), pos=UDim2.new(0,0,0,titleH), z=8,
			})
			rnd(box,7)
			brd(box,"border",1)

			local out = inst("ScrollingFrame",{
				Name="Out", BackgroundTransparency=1, BorderSizePixel=0,
				Size=UDim2.new(1,-14,1,-10), Position=UDim2.new(0,7,0,5),
				CanvasSize=UDim2.new(0,0,0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y,
				ScrollBarThickness=3, ScrollBarImageColor3=K.border,
				ZIndex=9,
			}, box)

			local textLbl = lbl(out,{
				text=opts.Text or "", font=Enum.Font.Code, size=11, colorKey="sub", wrap=true,
				sz=UDim2.new(1,0,0,0), pos=UDim2.new(0,0,0,0), z=10,
				xa=Enum.TextXAlignment.Left, ya=Enum.TextYAlignment.Top,
			})
			textLbl.AutomaticSize = Enum.AutomaticSize.Y

			local maxLines = opts.MaxLines or 300
			local lines = opts.Text and opts.Text ~= "" and string.split(opts.Text, "\n") or {}

			local redrawQueued = false
			local function redraw()
				if redrawQueued then return end
				redrawQueued = true
				task.defer(function()
					redrawQueued = false
					textLbl.Text = table.concat(lines, "\n")
					task.defer(function()
						out.CanvasPosition = Vector2.new(0, math.max(0, textLbl.AbsoluteSize.Y - out.AbsoluteSize.Y))
					end)
				end)
			end

			return {
				Write = function(_, line)
					table.insert(lines, tostring(line))
					while #lines > maxLines do table.remove(lines, 1) end
					redraw()
				end,
				Set = function(_, newText)
					lines = newText ~= "" and string.split(tostring(newText), "\n") or {}
					redraw()
				end,
				Get = function() return table.concat(lines, "\n") end,
				Clear = function() lines = {}; redraw() end,
			}
		end

		function target:AddDropdown(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Dropdown", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local onOpenStart = function()
				for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
			end

			local optionsList = opts.Options or opts.List or {"Option 1"}
			local dd = makeDropdown(r, optionsList, opts.Default or 1, onOpenStart, getMaxCtrlW())
			dd.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			dd.frame.AnchorPoint = Vector2.new(1,0.5)
			dd.frame.ZIndex = 10
			fitRow(r, dd.frame)

			table.insert(allDropdownClosers, dd.close)

			if opts.Callback then
				dd.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, val) dd.setValue(val) end,
				Get = function() return dd.getValue() end,
				SetOptions = function(_, newOpts) dd.setOptions(newOpts) end,
				Refresh = function(_, newOpts) dd.setOptions(newOpts) end,
				Changed = dd.changed,
			}
		end

		function target:AddMultiDropdown(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Multi Dropdown", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local onOpenStart = function()
				for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
			end

			local optionsList = opts.Options or opts.List or {"Option 1"}
			local dd = makeMultiDropdown(r, optionsList, opts.Default or {}, onOpenStart, getMaxCtrlW())
			dd.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			dd.frame.AnchorPoint = Vector2.new(1,0.5)
			dd.frame.ZIndex = 10
			fitRow(r, dd.frame)

			table.insert(allDropdownClosers, dd.close)

			if opts.Callback then
				dd.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, val) dd.setValue(val) end,
				Get = function() return dd.getValue() end,
				SetOptions = function(_, newOpts) dd.setOptions(newOpts) end,
				Refresh = function(_, newOpts) dd.setOptions(newOpts) end,
				Changed = dd.changed,
			}
		end

		function target:AddTextBox(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Input", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)

			local tb = makeTextBox(r, opts.Placeholder, opts.Default, opts.Width or getMaxCtrlW())
			tb.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			tb.frame.AnchorPoint = Vector2.new(1,0.5)
			tb.frame.ZIndex = 10
			fitRow(r, tb.frame)

			if opts.Callback then
				tb.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, text) tb.setText(text) end,
				Get = function() return tb.getText() end,
				Changed = tb.changed,
			}
		end
		target.AddInput = target.AddTextBox

		function target:AddColorPicker(opts)
			opts = opts or {}
			local r = makeRow(opts.Title or "Color Picker", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			
			local defaultColor = opts.Default or Color3.fromRGB(255,255,255)
			if type(opts.Default) == "string" then
				pcall(function() defaultColor = Color3.fromHex(opts.Default) end)
			end

			local onOpenStart = function()
				for _, closer in ipairs(allDropdownClosers) do pcall(closer) end
			end

			local cp = makeColorPicker(r, defaultColor, onOpenStart)
			cp.frame.Position   = UDim2.new(1,-ROW_PAD,0.5,0)
			cp.frame.AnchorPoint = Vector2.new(1,0.5)
			cp.frame.ZIndex = 10
			fitRow(r, cp.frame)

			table.insert(allDropdownClosers, cp.close)

			if opts.Callback then
				cp.changed:Connect(guarded(opts.Callback))
			end

			return {
				Set = function(_, color) cp.setValue(color) end,
				Get = function() return cp.getValue() end,
				Changed = cp.changed,
			}
		end

		function target:AddKeybind(opts)
			opts = opts or {}
			local currentKey = opts.Default or Enum.KeyCode.Unknown
			local r = makeRow(opts.Title or "Keybind", opts.Subtitle, opts.Icon, opts.Risky, opts.Tooltip, opts.Beta)
			local changedEvent = Instance.new("BindableEvent")

			local function keyLabel(key)
				if not key or key == Enum.KeyCode.Unknown then return "None" end
				if MOUSE_BINDS[key] then return MOUSE_BINDS[key] end
				return key.Name
			end
			local function matches(inp)
				if not currentKey or currentKey == Enum.KeyCode.Unknown then return false end
				if currentKey.EnumType == Enum.UserInputType then
					return inp.UserInputType == currentKey
				end
				return inp.KeyCode == currentKey
			end

			local keyBtn = btn(r,{
				text = keyLabel(currentKey),
				font=Enum.Font.BuilderSansMedium, size=12,
				colorKey="bg", tcKey="sub",
				sz=UDim2.new(0,76,0,26),
				pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=10,
			})
			changedEvent.Parent = keyBtn
			rnd(keyBtn,6)
			brd(keyBtn,"border",1)
			fitRow(r, keyBtn)

			local listening = false
			local listenAt = 0
			keyBtn.MouseButton1Click:Connect(function()
				if listening then
					listening = false
					keyBtn.Text = keyLabel(currentKey)
					keyBtn:SetAttribute("Hovered", false)
					tw(keyBtn,{BackgroundColor3=K.bg},0.1):Play()
					return
				end
				listening = true
				listenAt = os.clock()
				keyBtn.Text = "..."
				keyBtn:SetAttribute("Hovered", true)
				tw(keyBtn,{BackgroundColor3=K.border},0.1):Play()
			end)

			bind(UIS.InputBegan, function(inp, gpe)
				if not listening then
					if matches(inp) and not UIS:GetFocusedTextBox() and opts.Callback then
						if opts.Risky then
							showRiskyConfirm(function() safeCall(opts.Callback) end, nil, typeof(opts.Risky)=="string" and opts.Risky or nil)
						elseif opts.Beta then
							showBetaConfirm(function() safeCall(opts.Callback) end, nil, typeof(opts.Beta)=="string" and opts.Beta or nil)
						else
							safeCall(opts.Callback)
						end
					end
					return
				end
				local isMouse = MOUSE_BINDS[inp.UserInputType] ~= nil
				if isMouse and inp.UserInputType == Enum.UserInputType.MouseButton1 and (os.clock() - listenAt) < 0.08 then
					return
				end
				if inp.KeyCode ~= Enum.KeyCode.Unknown or isMouse then
					if inp.KeyCode == Enum.KeyCode.Escape or inp.KeyCode == Enum.KeyCode.Backspace then
						currentKey = Enum.KeyCode.Unknown
					elseif isMouse then
						currentKey = inp.UserInputType
					else
						currentKey = inp.KeyCode
					end
					keyBtn.Text = keyLabel(currentKey)
					listening = false
					keyBtn:SetAttribute("Hovered", false)
					tw(keyBtn,{BackgroundColor3=K.bg},0.1):Play()
					changedEvent:Fire(currentKey)
				end
			end)

			return {
				Set = function(_, key)
					currentKey = key
					keyBtn.Text = keyLabel(key)
					changedEvent:Fire(currentKey)
				end,
				Get = function() return currentKey end,
				Changed = changedEvent.Event,
			}
		end

		function target:AddToggleKey(opts)
			opts = opts or {}
			local keys = opts.Keys or {
				"RightShift", "LeftShift", "RightControl", "LeftControl", "RightAlt", "LeftAlt",
				"Insert", "Delete", "Home", "End", "PageUp", "PageDown",
				"F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8", "F9", "F10", "F11", "F12",
			}
			local current = (toggleKey and toggleKey.Name) or keys[1]
			local present = false
			for _, k in ipairs(keys) do if k == current then present = true break end end
			if not present then table.insert(keys, 1, current) end
			return self:AddDropdown({
				Title    = opts.Title or "UI Toggle Key",
				Subtitle = opts.Subtitle,
				Icon     = opts.Icon or "keyboard",
				Options  = keys,
				Default  = current,
				Callback = function(sel)
					local ok, key = pcall(function() return Enum.KeyCode[sel] end)
					if ok and key then
						setToggleKey(key)
						if opts.Callback then safeCall(opts.Callback, key) end
					end
				end,
			})
		end

		function target:AddOpenButtonToggle(opts)
			opts = opts or {}
			local lockMsg = requireOpenButton and (opts.Locked or "Mobile devices need the on-screen menu button because there is no keyboard toggle key.") or opts.Locked
			if not requireOpenButton and opts.Default ~= nil then
				setShowOpenButton(not opts.Default)
			elseif requireOpenButton then
				setShowOpenButton(true)
			end
			local userCb = opts.Callback
			local syncing = false
			local toggleOpts = {
				Title    = opts.Title or "Hide On-Screen Menu Button",
				Subtitle = opts.Subtitle or "Hide the floating button when minimized (menu key only)",
				Icon     = opts.Icon or "eye-off",
				Default  = not showOpenButton,
				Locked   = lockMsg,
				Keybind  = opts.Keybind ~= nil and opts.Keybind or false,
				KeyMode  = opts.KeyMode,
				Tooltip  = opts.Tooltip,
				Callback = function(hidden)
					if syncing then return end
					setShowOpenButton(not hidden)
					if hidden and not requireOpenButton and not tornDown then
						Window:Notify({
							Title = TITLE,
							Text = toggleKey and ("Open button hidden - press " .. toggleKey.Name .. " to toggle the menu") or "Open button hidden - set a UI Toggle Key to reopen the menu",
							Icon = "eye-off",
							Duration = 3,
						})
					end
					if userCb then safeCall(userCb, hidden) end
				end,
			}
			local tgl = self:AddToggle(toggleOpts)
			table.insert(openButtonListeners, function(shown)
				local hidden = not shown
				if tgl:Get() ~= hidden then
					syncing = true
					tgl:Set(hidden)
					syncing = false
				end
			end)
			return tgl
		end
	end

	function Window:AddTab(tabNameOrOpts, iconName, subtitle)
		local tabOpts = type(tabNameOrOpts) == "table" and tabNameOrOpts or {
			Title = tabNameOrOpts,
			Icon = iconName,
			Subtitle = subtitle,
		}
		local tabName = tabOpts.Title or tabOpts.Name or "Tab"
		iconName = tabOpts.Icon
		subtitle = tabOpts.Subtitle

		tabCount = tabCount + 1
		sidebarOrder = sidebarOrder + 1
		local tabKey = tabName

		local tabContent = frame(contentArea,{
			name="Tab_"..tabName, colorKey="bg", trans=1,
			size=UDim2.fromScale(1,1), z=5,
		})
		tabContent.Visible = false

		local hdrIconOffset = (iconName and lucide and getLucide(iconName, 18) ~= "") and 26 or 0
		if hdrIconOffset > 0 then
			img(tabContent,{
				name="PageIcon", img=getLucide(iconName, 18), colorKey="white",
				sz=UDim2.new(0,17,0,17), pos=UDim2.new(0,16,0,subtitle and 10 or 15), z=6,
			})
		end

		local pageHdr = lbl(tabContent,{
			name="PageHdr", text=tabName,
			font=Enum.Font.BuilderSansBold, size=MOBILE and 16 or 15, colorKey="white",
			sz=UDim2.new(1,-(32 + hdrIconOffset),0,20),
			pos=UDim2.new(0,16 + hdrIconOffset,0,subtitle and 7 or 14), z=6,
		})
		pageHdr.TextTruncate = Enum.TextTruncate.AtEnd

		if subtitle and subtitle ~= "" then
			local subHdr = lbl(tabContent,{
				name="PageSub", text=subtitle,
				font=Enum.Font.BuilderSans, size=11, colorKey="muted",
				sz=UDim2.new(1,-32,0,14), pos=UDim2.new(0,16,0,27), z=6,
			})
			subHdr.TextTruncate = Enum.TextTruncate.AtEnd
		end

		frame(tabContent,{
			name="HDiv",colorKey="border",
			size=UDim2.new(1,-20,0,1),pos=UDim2.new(0,10,0,46),z=6,
		})

		local scroll = inst("ScrollingFrame",{
			Name="Scroll",
			Size=UDim2.new(1,0,1,-48), Position=UDim2.new(0,0,0,48),
			BackgroundTransparency=1, BorderSizePixel=0,
			ScrollBarThickness=2, ScrollBarImageColor3=K.border,
			VerticalScrollBarInset=Enum.ScrollBarInset.ScrollBar,
			ScrollingDirection=Enum.ScrollingDirection.Y,
			CanvasSize=UDim2.new(0,0,0,0),
			AutomaticCanvasSize=Enum.AutomaticSize.Y,
			ZIndex=6,
		},tabContent)
		registerThemeProp(scroll, "ScrollBarImageColor3", "border")
		pad(scroll,0,0,10,18)

		local columnsWrap = frame(scroll,{
			name="Columns", trans=1,
			size=UDim2.new(1,0,0,0), z=6, clip=false,
		})
		columnsWrap.AutomaticSize = Enum.AutomaticSize.Y
		pad(columnsWrap,14,14,0,0)

		local numCols = math.clamp(math.floor(tabOpts.Columns or 2), 1, 6)
		local cols = {}
		local colCounts = {}
		local cards = {}
		local relayoutColumns

		local function ensureCol(idx)
			idx = math.clamp(math.floor(idx), 1, 6)
			if idx > numCols then numCols = idx end
			for i = 1, numCols do
				if not cols[i] then
					local c = frame(columnsWrap,{
						name="Col_"..i, trans=1,
						size=UDim2.new(0.5,-5,0,0), z=7, clip=false,
					})
					c.AutomaticSize = Enum.AutomaticSize.Y
					inst("UIListLayout",{
						FillDirection=Enum.FillDirection.Vertical,
						SortOrder=Enum.SortOrder.LayoutOrder,
						Padding=UDim.new(0,10),
					}, c)
					cols[i] = c
					colCounts[i] = 0
					c:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayoutColumns)
				end
			end
			return cols[idx]
		end

		relayoutColumns = function()
			local availW = columnsWrap.AbsoluteSize.X - 28
			if availW <= 0 then
				availW = math.max(200, contentArea.AbsoluteSize.X - 28)
			end
			local gap = numCols >= 3 and 8 or 10
			local colsPerRow = numCols
			if availW < numCols * 185 then
				colsPerRow = math.max(1, math.floor((availW + gap) / 190))
			end
			colsPerRow = math.clamp(colsPerRow, 1, numCols)

			local rows = math.ceil(numCols / colsPerRow)
			local rowY = 0
			for r = 1, rows do
				local startIdx = (r - 1) * colsPerRow + 1
				local endIdx = math.min(numCols, startIdx + colsPerRow - 1)
				local maxRowH = 0
				for cIdx = startIdx, endIdx do
					local colFrame = cols[cIdx]
					if colFrame then
						local c = cIdx - startIdx
						local wOffset = -(gap * (colsPerRow - 1) / colsPerRow)
						local xOffset = c * (gap / colsPerRow)
						colFrame.Size = UDim2.new(1 / colsPerRow, wOffset, 0, 0)
						colFrame.Position = UDim2.new(c / colsPerRow, xOffset, 0, rowY)
						if colFrame.AbsoluteSize.Y > maxRowH then
							maxRowH = colFrame.AbsoluteSize.Y
						end
					end
				end
				rowY = rowY + maxRowH + (maxRowH > 0 and gap or 0)
			end
		end

		ensureCol(numCols)
		columnsWrap:GetPropertyChangedSignal("AbsoluteSize"):Connect(relayoutColumns)
		task.defer(relayoutColumns)

		if sidebar then
			local nb = frame(sidebarScroll,{
				name="NB_"..tabName, colorKey="raised", trans=1,
				size=UDim2.new(1,0,0,34), z=6,
			})
			nb.LayoutOrder = sidebarOrder
			rnd(nb,7)
			local nbStroke = brd(nb, "border", 1)
			nbStroke.Transparency = 1

			local accent=frame(nb,{
				name="Accent",colorKey="white",trans=1,
				size=UDim2.new(0,3,0,16),pos=UDim2.new(0,0,0.5,0),anchor=Vector2.new(0,0.5),z=8,
			})
			rnd(accent,99)

			local nl=lbl(nb,{
				text=tabName,font=Enum.Font.BuilderSansMedium,size=SIDE_W < 140 and 12 or 14,colorKey="sub",
				sz=UDim2.new(1,-((iconName and lucide) and (SIDE_W < 140 and 34 or 42) or 16),1,0),
				pos=UDim2.new(0,(iconName and lucide) and (SIDE_W < 140 and 30 or 36) or (SIDE_W < 140 and 8 or 14),0,0),z=7,
			})
			nl.TextTruncate = Enum.TextTruncate.AtEnd

			local iconImg
			if iconName and lucide then
				iconImg = img(nb,{
					name="Icon", img=getLucide(iconName, 18),
					colorKey="sub", sz=UDim2.new(0,SIDE_W < 140 and 15 or 17,0,SIDE_W < 140 and 15 or 17), pos=UDim2.new(0,SIDE_W < 140 and 9 or 12,0.5,0), anchor=Vector2.new(0,0.5), z=7,
				})
			end

			local tbb=inst("TextButton",{
				BackgroundTransparency=1,Text="",
				Size=UDim2.fromScale(1,1),ZIndex=9,AutoButtonColor=false,
			},nb)
			tbb.MouseButton1Click:Connect(function() setNav(tabKey) end)

			navBtns[tabKey]={bg=nb,stroke=nbStroke,accent=accent,lbl=nl,icon=iconImg}
		end

		tabs[tabKey] = { content=tabContent, scroll=scroll, cards=cards }

		if tabCount == 1 then
			task.defer(function() setNav(tabKey) end)
		end

		local Tab = {}
		local cardCounter = 0
		local defaultCard = nil
		local stock = {}
		local routed = nil

		function Tab:SetColumns(n)
			n = math.clamp(math.floor(n or 2), 1, 6)
			ensureCol(n)
			relayoutColumns()
		end

		function Tab:AddCard(titleOrOpts)
			local opts = type(titleOrOpts) == "table" and titleOrOpts or { Title = titleOrOpts }
			local title = opts.Title or opts.Name or "Section"
			local cardSub = opts.Subtitle
			local cardIcon = opts.Icon
			local collapsible = opts.Collapsible == true

			local targetCol = 1
			if type(opts.Column) == "number" then
				targetCol = math.clamp(math.floor(opts.Column), 1, 6)
			elseif type(opts.Side) == "number" then
				targetCol = math.clamp(math.floor(opts.Side), 1, 6)
			elseif opts.Side == "Left" then
				targetCol = 1
			elseif opts.Side == "Right" then
				targetCol = 2
			elseif opts.Side == "Center" or opts.Side == "Middle" then
				targetCol = numCols >= 3 and 2 or 1
			else
				local bestIdx, bestCount = 1, math.huge
				for i = 1, numCols do
					local cnt = colCounts[i] or 0
					if cnt < bestCount then
						bestCount = cnt
						bestIdx = i
					end
				end
				targetCol = bestIdx
			end

			local colFrame = ensureCol(targetCol)
			colCounts[targetCol] = (colCounts[targetCol] or 0) + 1
			cardCounter = cardCounter + 1

			local cardFrame = frame(colFrame,{
				name="Card_"..title, colorKey="surface", trans=Silvester.active and Silvester.panelTransparency or 0,
				size=UDim2.new(1,0,0,0), z=7, clip=false,
			})
			cardFrame.LayoutOrder = cardCounter
			cardFrame.AutomaticSize = Enum.AutomaticSize.Y
			rnd(cardFrame, 9)
			local cardStroke = brd(cardFrame, "border", 1)
			cardStroke.Transparency = 0.35
			inst("UIListLayout",{
				FillDirection=Enum.FillDirection.Vertical,
				SortOrder=Enum.SortOrder.LayoutOrder,
				Padding=UDim.new(0,0),
			}, cardFrame)

			local hdrH = cardSub and 44 or 34
			local cardHdr = frame(cardFrame,{
				name="Header", trans=1,
				size=UDim2.new(1,0,0,hdrH), z=8,
			})
			cardHdr.LayoutOrder = 1

			local hdrIconOff = (cardIcon and lucide and getLucide(cardIcon, 16) ~= "") and 22 or 0
			if hdrIconOff > 0 then
				img(cardHdr,{
					name="Icon", img=getLucide(cardIcon, 16), colorKey="white",
					sz=UDim2.new(0,15,0,15), pos=UDim2.new(0,ROW_PAD,0,cardSub and 9 or 10), z=9,
				})
			end

			local titleLbl = lbl(cardHdr,{
				name="Title", text=title, font=Enum.Font.BuilderSansBold, size=13, colorKey="text",
				sz=UDim2.new(1,-(ROW_PAD*2 + hdrIconOff + (collapsible and 24 or 0)),0,18),
				pos=UDim2.new(0,ROW_PAD + hdrIconOff,0,cardSub and 6 or 8), z=9,
			})
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

			if cardSub and cardSub ~= "" then
				local subLbl = lbl(cardHdr,{
					name="Sub", text=cardSub, font=Enum.Font.BuilderSans, size=11, colorKey="muted",
					sz=UDim2.new(1,-(ROW_PAD*2 + hdrIconOff),0,14),
					pos=UDim2.new(0,ROW_PAD + hdrIconOff,0,23), z=9,
				})
				subLbl.TextTruncate = Enum.TextTruncate.AtEnd
			end

			frame(cardHdr,{
				name="HDiv", colorKey="border", trans=0.55,
				size=UDim2.new(1,0,0,1), pos=UDim2.new(0,0,1,-1), z=9,
			})

			local cardBody = frame(cardFrame,{
				name="Body", trans=1,
				size=UDim2.new(1,0,0,0), z=7, clip=false,
			})
			cardBody.LayoutOrder = 2
			cardBody.AutomaticSize = Enum.AutomaticSize.Y
			pad(cardBody, 0, 0, 2, 6)
			inst("UIListLayout",{
				FillDirection=Enum.FillDirection.Vertical,
				SortOrder=Enum.SortOrder.LayoutOrder,
				Padding=UDim.new(0,0),
			}, cardBody)

			if collapsible then
				local collapsed = false
				local chev
				if lucide and getLucide("chevron-down", 14) ~= "" then
					chev = img(cardHdr,{
						name="Chev", img=getLucide("chevron-down", 14), colorKey="sub",
						sz=UDim2.new(0,14,0,14), pos=UDim2.new(1,-ROW_PAD,0.5,0), anchor=Vector2.new(1,0.5), z=10,
					})
				end
				local cBtn = inst("TextButton",{
					BackgroundTransparency=1, Text="", Size=UDim2.fromScale(1,1), ZIndex=10, AutoButtonColor=false,
				}, cardHdr)
				cBtn.MouseButton1Click:Connect(function()
					collapsed = not collapsed
					cardBody.Visible = not collapsed
					if chev then tw(chev, {Rotation = collapsed and -90 or 0}, 0.16):Play() end
				end)
			end

			local cardItems = {}
			local cardData = {
				frame = cardFrame,
				titleText = string.lower(title),
				items = cardItems,
				column = targetCol,
			}
			table.insert(cards, cardData)

			local Card = { Instance = cardFrame }
			attachElementMethods(Card, cardBody, cardItems, function()
				local cw = cardFrame.AbsoluteSize.X
				if cw <= 0 then return 124 end
				return math.clamp(math.floor(cw * 0.45), 76, 134)
			end)

			-- scripts replace tab:AddToggle and co. to register everything for their config,
			-- so controls on a card go through the tab's method once it was replaced
			local direct = table.clone(Card)
			Card._direct = direct
			for name, stockFn in pairs(stock) do
				Card[name] = function(_, ...)
					if Tab[name] == stockFn then return direct[name](Card, ...) end
					routed = Card
					local el = Tab[name](Tab, ...)
					routed = nil
					return el
				end
			end

			function Card:SetTitle(newTitle)
				titleLbl.Text = tostring(newTitle or "")
				cardData.titleText = string.lower(titleLbl.Text)
			end
			function Card:SetVisible(on)
				cardFrame.Visible = on ~= false
			end
			function Card:Destroy()
				cardFrame:Destroy()
			end

			relayoutColumns()
			return Card
		end

		Tab.AddSection = Tab.AddCard
		function Tab:AddLeftCard(titleOrOpts, icon)
			local opts = type(titleOrOpts) == "table" and table.clone(titleOrOpts) or { Title = titleOrOpts, Icon = icon }
			opts.Column = 1
			return self:AddCard(opts)
		end
		function Tab:AddRightCard(titleOrOpts, icon)
			local opts = type(titleOrOpts) == "table" and table.clone(titleOrOpts) or { Title = titleOrOpts, Icon = icon }
			opts.Column = 2
			return self:AddCard(opts)
		end
		Tab.AddLeftSection = Tab.AddLeftCard
		Tab.AddRightSection = Tab.AddRightCard

		local function getDefaultCard()
			if not defaultCard then
				defaultCard = Tab:AddCard({ Title = "General", Icon = iconName })
			end
			return defaultCard
		end

		for _, methodName in ipairs({
			"AddToggle", "AddSlider", "AddButton", "AddLabel", "AddSubheader", "AddSectionHeader",
			"AddConsole", "AddDropdown", "AddMultiDropdown", "AddTextBox", "AddInput",
			"AddColorPicker", "AddKeybind", "AddToggleKey", "AddOpenButtonToggle",
		}) do
			stock[methodName] = function(_, ...)
				local c = routed or getDefaultCard()
				routed = nil
				if Tab[methodName] ~= stock[methodName] then return c._direct[methodName](c, ...) end
				return c[methodName](c, ...)
			end
			Tab[methodName] = stock[methodName]
		end

		function Tab:AddSeparator()
			defaultCard = nil
		end
		Tab.AddDivider = Tab.AddSeparator

		return Tab
	end

	local notifW = math.min(280, math.max(180, vp.X - 24))
	local notifContainer = frame(sg,{
		name="NotifContainer", color=K.bg, trans=1,
		size=UDim2.new(0, notifW, 1, 0), pos=UDim2.new(1, -(notifW + 12), 0, 0), z=50,
		clip=false
	})
	bind(camera:GetPropertyChangedSignal("ViewportSize"), function()
		local curVp = camera.ViewportSize
		local nw = math.min(280, math.max(180, curVp.X - 24))
		notifContainer.Size = UDim2.new(0, nw, 1, 0)
		notifContainer.Position = UDim2.new(1, -(nw + 12), 0, 0)
		if not minimized and not animating and win.Visible then
			local w = math.clamp(win.AbsoluteSize.X, math.min(minWinW, curVp.X - 16), math.max(240, curVp.X - 16))
			local h = math.clamp(win.AbsoluteSize.Y, math.min(minWinH, curVp.Y - 32), math.max(220, curVp.Y - 32))
			if w ~= win.AbsoluteSize.X or h ~= win.AbsoluteSize.Y then
				win.Size = UDim2.new(0, w, 0, h)
			end
		end
	end)
	
	local notifLayout = inst("UIListLayout",{
		FillDirection=Enum.FillDirection.Vertical,
		HorizontalAlignment=Enum.HorizontalAlignment.Right,
		VerticalAlignment=Enum.VerticalAlignment.Top,
		SortOrder=Enum.SortOrder.LayoutOrder,
		Padding=UDim.new(0, 8),
	}, notifContainer)
	pad(notifContainer, 0, 0, 24, 0)

	local notifCount = 0

	local muteUntil = 0
	function Window:MuteNotifications(seconds)
		muteUntil = math.max(muteUntil, os.clock() + (seconds or 1))
	end

	function Window:Notify(opts)
		opts = opts or {}
		if os.clock() < muteUntil and not opts.Force and opts.Title ~= "Config" then return end
		local duration = opts.Duration or 3
		local hasTitle = opts.Title and opts.Title ~= ""
		local hasText  = opts.Text  and opts.Text  ~= ""
		local NOTIF_H  = (hasTitle and hasText) and 68 or 46

		if not hasTitle and not hasText then return end

		notifCount = notifCount + 1

		local nf = inst("Frame", {
			Name                   = "NF_" .. notifCount,
			BackgroundTransparency = 1,
			Size                   = UDim2.new(1, 0, 0, 0),
			ClipsDescendants       = false,
			ZIndex                 = 51,
			LayoutOrder            = notifCount,
		}, notifContainer)

		local outerGlow = inst("Frame", {
			Name                   = "OuterGlow",
			BackgroundColor3       = K.white,
			BackgroundTransparency = 1,
			Size                   = UDim2.new(1, 10, 0, NOTIF_H + 10),
			Position               = UDim2.new(0, 23, 0, -5),
			BorderSizePixel        = 0,
			ZIndex                 = 50,
		}, nf)
		rnd(outerGlow, 14)
		registerThemeProp(outerGlow, "BackgroundColor3", "white")

		local card = inst("CanvasGroup", {
			Name                   = "Card",
			BackgroundColor3       = K.bg,
			BackgroundTransparency = 0,
			GroupTransparency      = 1,
			Size                   = UDim2.new(1, 0, 0, NOTIF_H),
			Position               = UDim2.new(0, 28, 0, 0),
			ClipsDescendants       = true,
			ZIndex                 = 52,
		}, nf)
		rnd(card, 10)
		registerThemeProp(card, "BackgroundColor3", "bg")

		local stroke = inst("UIStroke", {
			Color               = K.borderHi,
			Thickness           = 1,
			Transparency        = 0.25,
			ApplyStrokeMode     = Enum.ApplyStrokeMode.Border,
		}, card)
		registerThemeProp(stroke, "Color", "borderHi")

		local cardScale = inst("UIScale", {Scale = 0.94}, card)

		local accent = inst("Frame", {
			Name            = "Accent",
			BackgroundColor3 = K.white,
			BorderSizePixel  = 0,
			Size             = UDim2.new(0, 3, 1, 0),
			ZIndex           = 54,
		}, card)
		rnd(accent, 2)
		registerThemeProp(accent, "BackgroundColor3", "white")

		local iconLoaded = opts.Icon and lucide and getLucide(opts.Icon, 18) ~= ""
		local txtX = iconLoaded and 54 or 14

		if iconLoaded then
			local iconBox = inst("Frame", {
				Name             = "IconBox",
				BackgroundColor3 = K.raised,
				BorderSizePixel  = 0,
				Size             = UDim2.new(0, 32, 0, 32),
				Position         = UDim2.new(0, 12, 0.5, 0),
				AnchorPoint      = Vector2.new(0, 0.5),
				ZIndex           = 54,
			}, card)
			rnd(iconBox, 7)
			registerThemeProp(iconBox, "BackgroundColor3", "raised")
			img(iconBox, {
				name="Ic", img=getLucide(opts.Icon, 18),
				colorKey="white",
				sz=UDim2.new(0, 16, 0, 16),
				pos=UDim2.new(0.5, 0, 0.5, 0), anchor=Vector2.new(0.5, 0.5), z=55,
			})
		end

		if hasTitle and hasText then
			local tl = inst("TextLabel", {
				BackgroundTransparency = 1,
				Text           = opts.Title,
				TextColor3     = K.text,
				Font           = Enum.Font.BuilderSansBold,
				TextSize       = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextTruncate   = Enum.TextTruncate.AtEnd,
				Size           = UDim2.new(1, -txtX - 34, 0, 18),
				Position       = UDim2.new(0, txtX, 0, 10),
				ZIndex         = 53,
			}, card)
			registerThemeProp(tl, "TextColor3", "text")

			local sl = inst("TextLabel", {
				BackgroundTransparency = 1,
				Text           = opts.Text,
				TextColor3     = K.muted,
				Font           = Enum.Font.BuilderSansMedium,
				TextSize       = 11,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextWrapped    = true,
				Size           = UDim2.new(1, -txtX - 34, 0, 28),
				Position       = UDim2.new(0, txtX, 0, 30),
				ZIndex         = 53,
			}, card)
			registerThemeProp(sl, "TextColor3", "muted")
		else
			local single = inst("TextLabel", {
				BackgroundTransparency = 1,
				Text           = hasTitle and opts.Title or opts.Text,
				TextColor3     = K.text,
				Font           = Enum.Font.BuilderSansBold,
				TextSize       = 13,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Center,
				TextWrapped    = true,
				Size           = UDim2.new(1, -txtX - 34, 1, 0),
				Position       = UDim2.new(0, txtX, 0, 0),
				ZIndex         = 53,
			}, card)
			registerThemeProp(single, "TextColor3", "text")
		end

		local xBtn = inst("TextButton", {
			Name                   = "X",
			BackgroundTransparency = 1,
			Text                   = "×",
			TextColor3             = K.sub,
			Font                   = Enum.Font.BuilderSansBold,
			TextSize               = 18,
			Size                   = UDim2.new(0, 26, 0, 26),
			Position               = UDim2.new(1, -30, 0, 4),
			AutoButtonColor        = false,
			ZIndex                 = 55,
		}, card)
		registerThemeProp(xBtn, "TextColor3", "sub")
		xBtn.MouseEnter:Connect(function() tw(xBtn, {TextColor3=K.text}, 0.08):Play() end)
		xBtn.MouseLeave:Connect(function() tw(xBtn, {TextColor3=K.sub}, 0.08):Play() end)

		tw(nf, {Size=UDim2.new(1, 0, 0, NOTIF_H)}, 0.22, Enum.EasingStyle.Quint):Play()
		tw(card, {GroupTransparency=0, Position=UDim2.new(0, 0, 0, 0)}, 0.24, Enum.EasingStyle.Quint):Play()
		tw(outerGlow, {BackgroundTransparency=0.93, Position=UDim2.new(0, -5, 0, -5)}, 0.24, Enum.EasingStyle.Quint):Play()
		tw(cardScale, {Scale=1}, 0.28, Enum.EasingStyle.Back):Play()

		local dismissed = false
		local function dismiss()
			if dismissed then return end
			dismissed = true
			xBtn.Active = false

			local fadeOut = tw(card, {GroupTransparency=1, Position=UDim2.new(0, 34, 0, 0)}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
			fadeOut:Play()
			tw(outerGlow, {BackgroundTransparency=1, Position=UDim2.new(0, 29, 0, -5)}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In):Play()
			tw(cardScale, {Scale=0.92}, 0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.In):Play()

			fadeOut.Completed:Once(function()
				card.Visible = false
				outerGlow.Visible = false
				nf.ClipsDescendants = true
				local shrink = tw(nf, {Size=UDim2.new(1, 0, 0, 0)}, 0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
				shrink:Play()
				shrink.Completed:Once(function() nf:Destroy() end)
			end)
		end

		xBtn.MouseButton1Click:Connect(dismiss)
		task.delay(duration, dismiss)
	end

	function Window:Destroy()
		if win:GetAttribute("Closing") then return end
		win:SetAttribute("Closing", true)
		teardown()

		local winScale = Instance.new("UIScale")
		winScale.Scale = 1
		winScale.Parent = win

		local t = tw(winScale, {Scale = 0}, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		t:Play()

		pcall(function()
			tw(outerGlow, {BackgroundTransparency = 1}, 0.15):Play()
		end)

		task.delay(0.25, function()
			sg:Destroy()
		end)
	end


	-- some executors break the intro tweens, force the reveal
	local revealed = false
	local function reveal()
		if revealed then return end
		revealed = true
		if not userResized then win.Size = UDim2.new(0, WIN_W, 0, WIN_H) end
		titlebar.Visible = true
		body.Visible = true
		cursorSink.Visible = not minimized
		-- under the Silvester look these stay clear so the sky shows through
		if not Silvester.active then
			pcall(function() tw(body,{BackgroundTransparency=0},0.28):Play() end)
			pcall(function() tw(contentArea,{BackgroundTransparency=0},0.28):Play() end)
			if sidebar then pcall(function() tw(sidebar,{BackgroundTransparency=0},0.28):Play() end) end
		end
		pcall(function()
			for _,d in ipairs(loadLayer:GetDescendants()) do
				if d:IsA("TextLabel") then tw(d,{TextTransparency=1},0.2):Play()
				elseif d:IsA("ImageLabel") then tw(d,{ImageTransparency=1},0.2):Play()
				elseif d:IsA("Frame") then tw(d,{BackgroundTransparency=1},0.2):Play() end
			end
			tw(loadLayer,{BackgroundTransparency=1},0.22):Play()
		end)
		task.delay(0.3, function() pcall(function() loadLayer:Destroy() end) end)
	end

	task.spawn(function()
		local ok = pcall(function()
			task.wait(0.05)
			if not userResized then
				introTween = tw(win,{Size=UDim2.new(0,WIN_W,0,WIN_H)},0.38,Enum.EasingStyle.Back,Enum.EasingDirection.Out)
				introTween:Play()
			end
			task.wait(0.28)

			logoImg.Position=UDim2.new(0.5,0,0.5,10)
			tw(logoImg,{ImageTransparency=0,Position=UDim2.new(0.5,0,0.5,0)},0.44,Enum.EasingStyle.Quint):Play()
			tw(logoScale,{Scale=1},0.5,Enum.EasingStyle.Back,Enum.EasingDirection.Out):Play()

			task.delay(0.5,function()
				pcall(function() tw(loadSub,{TextTransparency=0},0.4):Play() end)
			end)

			local shimAt=0.9
			task.delay(shimAt,function()
				pcall(function()
					shimF.BackgroundTransparency=0
					local t0,dur=os.clock(),0.55
					local conn
					conn = bind(RunService.Heartbeat, function()
						if not shimF.Parent then
							if conn then conn:Disconnect() end
							return
						end
						local t=math.min((os.clock()-t0)/dur,1)
						local e=t<.5 and 2*t*t or -1+(4-2*t)*t
						shimG.Offset=Vector2.new(-1+e*2,(-1+e*2)*0.4)
						if t>=1 then conn:Disconnect(); shimF.BackgroundTransparency=1 end
					end)
				end)
			end)

			task.delay(shimAt+0.72, reveal)
		end)
		if not ok then reveal() end
	end)

	task.delay(2.2, reveal)

	local files = isfolder and makefolder and writefile and readfile and isfile
	local ensuredFolders = {}

	local function ensureFolder(dir)
		if not files or ensuredFolders[dir] then return end
		local built
		for _, part in ipairs(string.split(dir, "/")) do
			built = built and (built .. "/" .. part) or part
			if not ensuredFolders[built] then
				if not isfolder(built) then pcall(makefolder, built) end
				ensuredFolders[built] = true
			end
		end
	end

	local function pack(value)
		local t = typeof(value)
		if t == "EnumItem" then
			return { kind = "Enum", enum = tostring(value.EnumType):gsub("^Enum%.", ""), name = value.Name }
		elseif t == "Color3" then
			return { kind = "Color3", rgb = { value.R, value.G, value.B } }
		end
		return { kind = "Raw", value = value }
	end

	local function unpack(stored)
		if type(stored) ~= "table" then return stored, true end
		if stored.kind == "Enum" then
			local ename = type(stored.enum) == "string" and stored.enum:gsub("^Enum%.", "") or ""
			local enum = ename ~= "" and Enum[ename] or nil
			return enum and enum[stored.name], enum ~= nil
		elseif stored.kind == "Color3" then
			local c = stored.rgb
			if type(c) == "table" and c[1] and c[2] and c[3] then
				return Color3.new(c[1], c[2], c[3]), true
			end
			return nil, false
		elseif stored.kind == "Raw" then
			return stored.value, true
		end
		return stored, true
	end

	Window.ConfigManager = {}
	local ConfigManager = Window.ConfigManager
	ConfigManager.Folder = "VantixUI_Configs"

	function ConfigManager:SetFolder(name)
		self.Folder = name
		ensureFolder(name)
	end

	function ConfigManager:GetConfigs()
		local list = {}
		if files and listfiles and isfolder(self.Folder) then
			local ok, entries = pcall(listfiles, self.Folder)
			if ok and entries then
				for _, file in ipairs(entries) do
					local name = file:match("([^/\\]+)%.json$")
					if name then list[#list + 1] = name end
				end
			end
		end
		return list
	end

	function ConfigManager:DeleteConfig(name)
		local path = self.Folder .. "/" .. name .. ".json"
		if files and isfile(path) and delfile then pcall(delfile, path) end
	end

	function ConfigManager:CreateConfig(configName)
		local config = { Name = configName, Elements = {}, _autoSave = true, _loading = false, _savePending = false }

		-- a script that is still starting would write its defaults over the saved settings
		function config:_canAutoSave()
			return self._ready or not (files and isfile(ConfigManager.Folder .. "/" .. self.Name .. ".json"))
		end

		function config:_scheduleAutoSave()
			if not self._autoSave or self._loading or tornDown or self._savePending then return end
			self._savePending = true
			task.delay(0.5, function()
				self._savePending = false
				if self._autoSave and not self._loading and not tornDown and self:_canAutoSave() then
					self:Save()
				end
			end)
		end

		function config:RegisterElement(id, element)
			self.Elements[id] = element
			if type(element) == "table" then
				if typeof(element.Changed) == "RBXScriptSignal" then
					bind(element.Changed, function() self:_scheduleAutoSave() end)
				end
				if type(element.Keybind) == "table" then
					self.Elements[id .. "#key"] = element.Keybind
					if typeof(element.Keybind.Changed) == "RBXScriptSignal" then
						bind(element.Keybind.Changed, function() self:_scheduleAutoSave() end)
					end
					if type(element.KeyMode) == "table" then
						self.Elements[id .. "#mode"] = element.KeyMode
						if typeof(element.KeyMode.Changed) == "RBXScriptSignal" then
							bind(element.KeyMode.Changed, function() self:_scheduleAutoSave() end)
						end
					end
				end
			end
		end

		if player and typeof(player.OnTeleport) == "RBXScriptSignal" then
			bind(player.OnTeleport, function()
				if config._autoSave and not config._loading and not tornDown and config:_canAutoSave() then
					pcall(config.Save, config)
				end
			end)
		end

		function config:Save()
			if not files then return false end
			local path = ConfigManager.Folder .. "/" .. self.Name .. ".json"
			-- keep settings of controls that don't exist right now, some tabs only show up in certain games
			local data
			if isfile(path) then
				pcall(function() data = HttpService:JSONDecode(readfile(path)) end)
			end
			if type(data) ~= "table" then data = {} end
			for id, el in pairs(self.Elements) do
				if el and el.Get then data[id] = pack(el:Get()) end
			end
			ensureFolder(ConfigManager.Folder)
			local ok = pcall(writefile, path, HttpService:JSONEncode(data))
			if ok then ConfigManager:SetLast(self.Name) end
			return ok
		end

		function config:Load()
			self._loaded = true
			self._ready = true
			local path = ConfigManager.Folder .. "/" .. self.Name .. ".json"
			if not (files and isfile(path)) then return false end
			local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
			if not ok or type(data) ~= "table" then return false end
			self._loading = true
			Window:MuteNotifications(1)
			for id, stored in pairs(data) do
				local el = self.Elements[id]
				if el and el.Set then
					local okv, value, valid = pcall(unpack, stored)
					if okv and valid then pcall(el.Set, el, value) end
				end
			end
			self._loading = false
			Window:MuteNotifications(0.6)
			ConfigManager:SetLast(self.Name)
			return true
		end

		return config
	end

	function ConfigManager:GetLast()
		if not files then return nil end
		local path = self.Folder .. "/_last.txt"
		if not isfile(path) then return nil end
		local ok, name = pcall(readfile, path)
		if ok and type(name) == "string" and name ~= "" then return name end
		return nil
	end

	function ConfigManager:SetLast(name)
		if not files then return end
		ensureFolder(self.Folder)
		pcall(writefile, self.Folder .. "/_last.txt", tostring(name))
	end

	function ConfigManager:GetAutoLoad()
		if not files then return true end
		local path = self.Folder .. "/_autoload.txt"
		if not isfile(path) then return true end
		local ok, val = pcall(readfile, path)
		if ok and type(val) == "string" then
			return val ~= "false"
		end
		return true
	end

	function ConfigManager:SetAutoLoad(enabled)
		if not files then return end
		ensureFolder(self.Folder)
		pcall(writefile, self.Folder .. "/_autoload.txt", enabled and "true" or "false")
	end

	function ConfigManager:GetAutoSave()
		if not files then return true end
		local path = self.Folder .. "/_autosave.txt"
		if not isfile(path) then return true end
		local ok, val = pcall(readfile, path)
		if ok and type(val) == "string" then
			return val ~= "false"
		end
		return true
	end

	function ConfigManager:SetAutoSave(enabled)
		if not files then return end
		ensureFolder(self.Folder)
		pcall(writefile, self.Folder .. "/_autosave.txt", enabled and "true" or "false")
	end

	function ConfigManager:UseLast(cfg)
		cfg._useLast = true
		local last = self:GetLast()
		if last and files and isfile(self.Folder .. "/" .. last .. ".json") then cfg.Name = last end
		return cfg.Name
	end

	function ConfigManager:AddConfigSection(tab, cfg, opts)
		opts = opts or {}
		cfg._ready = true
		tab = rawget(tab, "_direct") or tab
		local manager = self
		local function note(text)
			if opts.Notify then safeCall(opts.Notify, text) return end
			Window:Notify({Title = "Config", Text = text, Icon = "save", Duration = 2, Force = true})
		end
		local function load()
			if opts.Load then
				local ok, res = pcall(opts.Load)
				return ok and res
			end
			return cfg:Load()
		end
		local function configs()
			local names = {}
			for _, n in ipairs(manager:GetConfigs()) do
				if not (opts.Exclude and n:match(opts.Exclude)) then names[#names + 1] = n end
			end
			return names
		end
		local function list()
			local names = configs()
			local found = false
			for _, n in ipairs(names) do if n == cfg.Name then found = true break end end
			if not found then table.insert(names, 1, cfg.Name) end
			return names
		end

		local dd = tab:AddDropdown({
			Title = opts.Title or "Config",
			Subtitle = "The last loaded one loads on start",
			Icon = "folder",
			Options = list(),
			Default = cfg.Name,
			Callback = function(name)
				if name == "" or name == cfg.Name then return end
				cfg.Name = name
				manager:SetLast(name)
				note(load() and ("Loaded " .. name) or (name .. " has no saved settings yet"))
			end,
		})
		local nameBox = tab:AddTextBox({Title = "New Config", Icon = "file-plus", Placeholder = "Name..."})
		tab:AddButton({
			Title = "Create Config",
			Subtitle = "Saves the current settings under the new name",
			Icon = "plus",
			Text = "Create",
			Callback = function()
				local n = (tostring(nameBox:Get() or ""):gsub("[^%w%-_ ]", ""))
				n = n:match("^%s*(.-)%s*$")
				if n == "" then note("Enter a name first") return end
				cfg.Name = n
				cfg:Save()
				manager:SetLast(n)
				nameBox:Set("")
				dd:SetOptions(list())
				dd:Set(n)
				note("Created " .. n)
			end,
		})
		tab:AddButton({
			Title = "Save Config",
			Subtitle = "Saves current settings to the selected config",
			Icon = "save",
			Text = "Save",
			Callback = function()
				local ok = cfg:Save()
				note(ok and ("Saved " .. cfg.Name) or "Failed to save config")
			end,
		})
		tab:AddButton({
			Title = "Delete Config",
			Subtitle = "Deletes the selected config",
			Icon = "trash-2",
			Text = "Delete",
			Callback = function()
				local names = configs()
				if #names <= 1 then note("The last config can't be deleted") return end
				local old = cfg.Name
				manager:DeleteConfig(old)
				local nxt = configs()[1]
				cfg.Name = nxt
				manager:SetLast(nxt)
				load()
				dd:SetOptions(list())
				dd:Set(nxt)
				note("Deleted " .. old)
			end,
		})
		cfg._autoSave = manager:GetAutoSave()
		tab:AddToggle({
			Title = "Auto Save Config",
			Subtitle = "Automatically saves settings whenever you change them",
			Icon = "save",
			Default = cfg._autoSave,
			Callback = function(v)
				cfg._autoSave = v
				if not tornDown then
					manager:SetAutoSave(v)
					if v then cfg:Save() end
				end
			end,
		})
		tab:AddToggle({
			Title = "Auto Load Last Config",
			Subtitle = "Automatically loads the last config on startup",
			Icon = "refresh-cw",
			Default = manager:GetAutoLoad(),
			Callback = function(v)
				if not tornDown then
					manager:SetAutoLoad(v)
				end
			end,
		})
		if opts.AutoLoad ~= false and manager:GetAutoLoad() then
			task.defer(function()
				if cfg._loaded then return end
				local last = manager:GetLast()
				if last and files and isfile(manager.Folder .. "/" .. last .. ".json") and cfg.Name ~= last then
					cfg.Name = last
					pcall(function() dd:SetOptions(list()); dd:Set(last) end)
				end
				if files and isfile(manager.Folder .. "/" .. cfg.Name .. ".json") then
					pcall(load)
				end
			end)
		end
		return dd
	end

	function Window:SetTheme(name)
		setTheme(name)
	end

	function Window:GetTheme()
		return activeThemeName
	end

	function Window:Minimize()
		doMinimize()
	end

	function Window:Restore()
		doRestore()
	end

	function Window:Toggle()
		if minimized then doRestore() else doMinimize() end
	end

	function Window:IsMinimized()
		return minimized
	end

	-- nil = no hotkey
	function Window:SetToggleKey(key)
		setToggleKey(key)
	end

	function Window:GetToggleKey()
		return toggleKey
	end

	function Window:SetShowOpenButton(enabled)
		setShowOpenButton(enabled)
	end

	function Window:GetShowOpenButton()
		return showOpenButton
	end

	function Window:CreateESPPreview(previewConfig)
		previewConfig = previewConfig or {}
		local pw = (previewConfig.Size and previewConfig.Size[1]) or 230
		local ph = (previewConfig.Size and previewConfig.Size[2]) or 320
		local sticky = previewConfig.Sticky ~= false
		local prevCfg = table.clone(previewConfig)
		if not prevCfg.Position then
			local rightX = math.floor(vp.X * 0.5 + WIN_W * 0.5 + 12)
			local posX = (rightX + pw <= vp.X - 6) and rightX or math.max(6, vp.X - pw - 10)
			local posY = math.clamp(math.floor(vp.Y * 0.5 - WIN_H * 0.5), 6, math.max(6, vp.Y - ph - 6))
			prevCfg.Position = UDim2.fromOffset(posX, posY)
		end
		local prev = VantixUI:CreateESPPreview(prevCfg)
		prev:_bindSticky(win, function() return minimized end, sticky)

		if previewConfig.FollowWindow ~= false then
			table.insert(visListeners, function(ev)
				if ev == "Minimize" then
					prev:_setWindowHidden(true)
				elseif ev == "Restore" then
					prev:_setWindowHidden(false)
				elseif ev == "Destroy" then
					prev:Destroy()
				end
			end)
		else
			table.insert(visListeners, function(ev)
				if ev == "Destroy" then prev:Destroy() end
			end)
		end
		return prev
	end

	return Window
end

-- panel rows get set on a timer, mostly with the same value
local function textSetter(label)
	local shown = label.Text
	return function(_, v)
		v = tostring(v)
		if v ~= shown then
			shown = v
			label.Text = v
		end
	end
end

function VantixUI:CreateNewWindow(config)
	config = config or {}
	local width = (config.Size and config.Size[1]) or 300
	local title = config.Title or "Panel"
	local minimizable = config.Minimizable == true
	local panelLayout = config.Layout == "Horizontal" and "Horizontal" or "Vertical"

	-- gethui -> cloneref(CoreGui) -> CoreGui
	local parent = CoreGui
	pcall(function()
		if typeof(gethui) == "function" then
			parent = gethui()
		elseif typeof(cloneref) == "function" then
			parent = cloneref(CoreGui)
		end
	end)

	local sg = inst("ScreenGui", {
		Name = randomName(), ResetOnSpawn = false,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 998,
	}, parent)
	VantixPanels[#VantixPanels + 1] = sg

	local card = frame(sg, {
		name = "Card", trans = 1,
		size = UDim2.new(0, width, 0, 0),
		pos = config.Position or UDim2.new(1, -18 - width, 0, 88),
		z = 2,
	})
	card.AutomaticSize = Enum.AutomaticSize.Y

	local cardScale = inst("UIScale", { Scale = 0.94 }, card)
	tw(cardScale, { Scale = 1 }, 0.28, Enum.EasingStyle.Back):Play()

	local glow = frame(card, {
		name = "OuterGlow", colorKey = "white", trans = 1,
		size = UDim2.new(1, 10, 1, 10), pos = UDim2.new(0, -5, 0, -5), z = 1,
	})
	rnd(glow, 14)
	tw(glow, { BackgroundTransparency = 0.93 }, 0.22, Enum.EasingStyle.Quint):Play()

	local panel = inst("CanvasGroup", {
		Name = "Panel", BackgroundColor3 = K.bg, GroupTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0), ZIndex = 2,
	}, card)
	panel.AutomaticSize = Enum.AutomaticSize.Y
	brd(panel, "border", 1)
	rnd(panel, CORNER)
	registerThemeProp(panel, "BackgroundColor3", "bg")
	inst("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	tw(panel, { GroupTransparency = 0 }, 0.22, Enum.EasingStyle.Quint):Play()

	if Silvester.active then
		local sky = Silvester.createSky(card, 2)
		panel.ZIndex = 3
		panel.BackgroundTransparency = Silvester.panelTransparency
		-- the card sizes itself from its children, so the sky follows the panel in pixels
		local function fitSky()
			local size = panel.AbsoluteSize / cardScale.Scale
			sky.Size = UDim2.fromOffset(size.X, size.Y)
		end
		panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSky)
		task.defer(fitSky)
	end

	local header = frame(panel, { name = "Header", colorKey = "surface", size = UDim2.new(1, 0, 0, 38), z = 3 })
	rnd(header, CORNER)
	local headerGlint = inst("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.82),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(K.white),
	}, header)
	registerThemeUpdater(function()
		headerGlint.Color = ColorSequence.new(K.white)
	end, headerGlint, true, "white")
	frame(header, {
		name = "Accent", colorKey = "white",
		size = UDim2.new(1, 0, 0, 2), pos = UDim2.new(0, 0, 1, -2), z = 4,
	})
	local titleLbl = lbl(header, {
		text = title, font = Enum.Font.BuilderSansBold, size = 14,
		sz = UDim2.new(1, minimizable and -86 or -54, 1, 0), pos = UDim2.new(0, 14, 0, 0),
	})

	header.MouseEnter:Connect(function() tw(header, { BackgroundColor3 = K.border }, 0.12):Play() end)
	header.MouseLeave:Connect(function() tw(header, { BackgroundColor3 = K.surface }, 0.12):Play() end)

	local closeBtn = btn(header, {
		name = "Close", colorKey = "raised", trans = 1,
		sz = UDim2.new(0, 28, 0, 28), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 5,
	})
	rnd(closeBtn, 6)
	local closeIc = img(closeBtn, {
		name = "Icon", img = getLucide("x", 16), colorKey = "sub",
		sz = UDim2.new(0, 16, 0, 16), pos = UDim2.new(0.5, 0, 0.5, 0), anchor = Vector2.new(0.5, 0.5), z = 6,
	})
	local closeTxt
	if not lucide then
		closeIc.Visible = false
		closeTxt = lbl(closeBtn, {
			text = "X", font = Enum.Font.BuilderSansBold, size = 13, colorKey = "sub",
			sz = UDim2.fromScale(1, 1), xa = Enum.TextXAlignment.Center, ya = Enum.TextYAlignment.Center, z = 6,
		})
	end
	closeBtn.MouseEnter:Connect(function()
		tw(closeBtn, { BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(220, 60, 60) }, 0.1):Play()
		tw(closeIc, { ImageColor3 = K.white }, 0.1):Play()
		if closeTxt then tw(closeTxt, { TextColor3 = K.white }, 0.1):Play() end
	end)
	closeBtn.MouseLeave:Connect(function()
		tw(closeBtn, { BackgroundTransparency = 1 }, 0.1):Play()
		tw(closeIc, { ImageColor3 = K.sub }, 0.1):Play()
		if closeTxt then tw(closeTxt, { TextColor3 = K.sub }, 0.1):Play() end
	end)

	local body = frame(panel, {
		name = "Body", trans = 1,
		size = panelLayout == "Horizontal" and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0),
		z = 3,
	})
	body.AutomaticSize = panelLayout == "Horizontal" and Enum.AutomaticSize.XY or Enum.AutomaticSize.Y
	body.LayoutOrder = 1
	pad(body, 12, 12, 10, 12)
	inst("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = panelLayout == "Horizontal" and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		VerticalAlignment = panelLayout == "Horizontal" and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Top,
		Padding = UDim.new(0, panelLayout == "Horizontal" and 8 or 6),
	}, body)

	if panelLayout == "Horizontal" then
		-- copy the body width onto the card (AutomaticSize + Scale looped)
		local function syncWidth()
			if not body.Visible then return end
			local w = body.AbsoluteSize.X
			if card.Size.X.Offset ~= w then card.Size = UDim2.new(0, w, 0, 0) end
		end
		body:GetPropertyChangedSignal("AbsoluteSize"):Connect(syncWidth)
		task.defer(syncWidth)
	end

	local dragging, startPos, startInput, stopDrag
	header.InputBegan:Connect(function(input)
		if (input.UserInputType == MOUSE1 or input.UserInputType == TOUCH) and not dragging then
			dragging, startInput, startPos = true, input.Position, card.Position
			stopDrag = trackDrag(function(m)
				local d = m.Position - startInput
				card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end, function()
				dragging, stopDrag = false, nil
			end, input)
		end
	end)
	-- UIS connections dont die with the gui
	sg.Destroying:Connect(function()
		if stopDrag then stopDrag() end
	end)

	local Panel = { Gui = sg, Card = card }
	local order = 1

	local minimized = false
	local minimizeButton, minimizeIcon, minimizeText
	local expandedSize, expandedAutomaticSize
	local function setMinimized(on)
		if not minimizable or not sg.Parent then return end
		on = on == true
		if minimized == on then return end
		minimized = on
		body.Visible = not on
		if on then
			expandedSize, expandedAutomaticSize = panel.Size, panel.AutomaticSize
			panel.AutomaticSize = Enum.AutomaticSize.None
			panel.Size = UDim2.new(1, 0, 0, header.Size.Y.Offset)
		else
			panel.Size = expandedSize
			panel.AutomaticSize = expandedAutomaticSize
		end
		if minimizeIcon then minimizeIcon.Image = getLucide(on and "plus" or "minus", 16) end
		if minimizeText then minimizeText.Text = on and "+" or "-" end
	end
	if minimizable then
		minimizeButton = btn(header, {
			name = "Minimize", colorKey = "raised", trans = 1,
			sz = UDim2.new(0, 28, 0, 28), pos = UDim2.new(1, -40, 0.5, 0),
			anchor = Vector2.new(1, 0.5), z = 5,
		})
		rnd(minimizeButton, 6)
		minimizeIcon = img(minimizeButton, {
			name = "Icon", img = getLucide("minus", 16), colorKey = "sub",
			sz = UDim2.new(0, 16, 0, 16), pos = UDim2.new(0.5, 0, 0.5, 0),
			anchor = Vector2.new(0.5, 0.5), z = 6,
		})
		if not lucide then
			minimizeIcon.Visible = false
			minimizeText = lbl(minimizeButton, {
				text = "-", font = titleLbl.Font, size = 16, colorKey = "sub",
				sz = UDim2.fromScale(1, 1), xa = Enum.TextXAlignment.Center,
				ya = Enum.TextYAlignment.Center, z = 6,
			})
		end
		minimizeButton.MouseEnter:Connect(function()
			tw(minimizeButton, { BackgroundTransparency = 0 }, 0.1):Play()
		end)
		minimizeButton.MouseLeave:Connect(function()
			tw(minimizeButton, { BackgroundTransparency = 1 }, 0.1):Play()
		end)
		minimizeButton.MouseButton1Click:Connect(function() setMinimized(not minimized) end)
	end

	closeBtn.MouseButton1Click:Connect(function()
		sg.Enabled = false
		if config.OnClose then safeCall(config.OnClose) end
	end)

	function Panel:AddRow(label, accentKeyOrOpts)
		local accentKey, valueColorKey, style
		if typeof(accentKeyOrOpts) == "table" then
			accentKey = accentKeyOrOpts.AccentKey
			valueColorKey = accentKeyOrOpts.ValueColorKey
			style = accentKeyOrOpts.Style
		else
			accentKey = accentKeyOrOpts
		end
		style = style or "Horizontal"
		order = order + 1

		local function hoverable(row)
			row.Active = true
			row.MouseEnter:Connect(function() tw(row, { BackgroundColor3 = K.border }, 0.12):Play() end)
			row.MouseLeave:Connect(function() tw(row, { BackgroundColor3 = K.surface }, 0.12):Play() end)
		end

		local function accentTick(row, inset)
			if not accentKey then return end
			local tick = frame(row, {
				name = "Tick", colorKey = accentKey,
				size = UDim2.new(0, 2, 1, -inset * 2), pos = UDim2.new(0, 0, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6,
			})
			rnd(tick, 1)
		end

		-- horizontal panels only work with chip rows
		if panelLayout == "Horizontal" then
			local row = frame(body, { name = "Row", colorKey = "surface", size = UDim2.new(0, 0, 0, 0), z = 4 })
			row.AutomaticSize = Enum.AutomaticSize.XY
			row.LayoutOrder = order
			rnd(row, 6)
			hoverable(row)
			pad(row, 10, 10, 6, 6)
			inst("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0, 2),
			}, row)

			local top = lbl(row, {
				text = label or "", font = Enum.Font.BuilderSansMedium, size = 11, colorKey = accentKey or "sub",
				sz = UDim2.new(0, 0, 0, 14), z = 5, xa = Enum.TextXAlignment.Center,
			})
			top.AutomaticSize = Enum.AutomaticSize.X
			top.LayoutOrder = 1

			local bottom = lbl(row, {
				text = "-", font = Enum.Font.BuilderSansBold, size = 14, colorKey = valueColorKey or "text",
				sz = UDim2.new(0, 0, 0, 18), z = 5, xa = Enum.TextXAlignment.Center,
			})
			bottom.AutomaticSize = Enum.AutomaticSize.X
			bottom.LayoutOrder = 2

			return {
				Instance = row,
				Set      = textSetter(bottom),
				SetLabel = textSetter(top),
				Destroy  = function() row:Destroy() end,
			}
		end

		if style == "Vertical" then
			local row = frame(body, { name = "Row", colorKey = "surface", size = UDim2.new(1, 0, 0, 0), z = 4 })
			row.AutomaticSize = Enum.AutomaticSize.Y
			row.LayoutOrder = order
			rnd(row, 6)
			hoverable(row)
			accentTick(row, 6)

			local stack = frame(row, { name = "Stack", trans = 1, size = UDim2.new(1, 0, 0, 0), z = 5 })
			stack.AutomaticSize = Enum.AutomaticSize.Y
			pad(stack, 10, 10, 6, 6)
			inst("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, stack)

			local top = lbl(stack, {
				text = label or "", font = Enum.Font.BuilderSansMedium, size = 11, colorKey = accentKey or "sub",
				sz = UDim2.new(1, 0, 0, 14), z = 6,
			})
			top.LayoutOrder = 1
			local bottom = lbl(stack, {
				text = "-", font = Enum.Font.BuilderSansBold, size = 14, colorKey = valueColorKey or "text",
				sz = UDim2.new(1, 0, 0, 18), z = 6,
			})
			bottom.LayoutOrder = 2
			bottom.TextTruncate = Enum.TextTruncate.AtEnd
			return {
				Instance = row,
				Set      = textSetter(bottom),
				SetLabel = textSetter(top),
				Destroy  = function() row:Destroy() end,
			}
		end

		local row = frame(body, { name = "Row", colorKey = "surface", size = UDim2.new(1, 0, 0, 22), z = 4 })
		row.LayoutOrder = order
		rnd(row, 6)
		hoverable(row)
		accentTick(row, 4)
		local left = lbl(row, {
			text = label or "", font = Enum.Font.BuilderSansMedium, size = 12, colorKey = accentKey or "sub",
			sz = UDim2.new(0.45, -8, 1, 0), pos = UDim2.new(0, 10, 0, 0),
		})
		local right = lbl(row, {
			text = "-", font = Enum.Font.BuilderSansBold, size = 12, colorKey = valueColorKey,
			sz = UDim2.new(0.55, -10, 1, 0), pos = UDim2.new(0.45, 0, 0, 0),
			xa = Enum.TextXAlignment.Right,
		})
		right.TextTruncate = Enum.TextTruncate.AtEnd
		return {
			Instance = row,
			Set      = textSetter(right),
			SetLabel = textSetter(left),
			Destroy  = function() row:Destroy() end,
		}
	end

	function Panel:AddHeader(text, accentKey)
		order = order + 1

		if panelLayout == "Horizontal" then
			local row = frame(body, { name = "Head", trans = 1, size = UDim2.new(0, 0, 0, 0), z = 4 })
			row.AutomaticSize = Enum.AutomaticSize.XY
			row.LayoutOrder = order
			local l = lbl(row, {
				text = text or "", font = Enum.Font.BuilderSansBold, size = 12, colorKey = accentKey or "white",
				sz = UDim2.new(0, 0, 0, 16), z = 5,
			})
			l.AutomaticSize = Enum.AutomaticSize.X
			return {
				Instance = row,
				Set     = textSetter(l),
				Destroy = function() row:Destroy() end,
			}
		end

		local row = frame(body, { name = "Head", trans = 1, size = UDim2.new(1, 0, 0, 16), z = 4 })
		row.LayoutOrder = order
		local l = lbl(row, {
			text = text or "", font = Enum.Font.BuilderSansBold, size = 12, colorKey = accentKey or "white",
			sz = UDim2.new(1, -4, 1, 0), pos = UDim2.new(0, 4, 0, 0),
		})
		return {
			Instance = row,
			Set     = textSetter(l),
			Destroy = function() row:Destroy() end,
		}
	end

	function Panel:AddSeparator()
		order = order + 1
		local sep
		if panelLayout == "Horizontal" then
			sep = frame(body, { name = "Sep", colorKey = "border", size = UDim2.new(0, 1, 0, 32), z = 4 })
		else
			sep = frame(body, { name = "Sep", colorKey = "border", size = UDim2.new(1, 0, 0, 1), z = 4 })
		end
		sep.LayoutOrder = order
		return sep
	end

	-- Panel:AddButton("Text", callback)  or  Panel:AddButton({ Text, Callback, AccentKey })
	function Panel:AddButton(textOrOpts, callback)
		local opts = typeof(textOrOpts) == "table" and textOrOpts or { Text = textOrOpts, Callback = callback }
		local accentKey = opts.AccentKey
		order = order + 1

		local b = btn(body, {
			name = "Button", colorKey = "raised", tcKey = accentKey or "text",
			text = opts.Text or "Button", font = Enum.Font.BuilderSansBold, size = 12,
			sz = panelLayout == "Horizontal" and UDim2.new(0, 0, 0, 30) or UDim2.new(1, 0, 0, 28), z = 4,
		})
		b.LayoutOrder = order
		if panelLayout == "Horizontal" then
			b.AutomaticSize = Enum.AutomaticSize.X
			pad(b, 12, 12, 0, 0)
		end
		rnd(b, 6)
		brd(b, "border", 1)

		b.MouseEnter:Connect(function()
			b:SetAttribute("Hovered", true)
			tw(b, { BackgroundColor3 = K.border }, 0.12):Play()
		end)
		b.MouseLeave:Connect(function()
			b:SetAttribute("Hovered", nil)
			tw(b, { BackgroundColor3 = K.raised }, 0.12):Play()
		end)
		b.MouseButton1Click:Connect(function()
			if opts.Callback then task.spawn(safeCall, opts.Callback) end
		end)

		return {
			Instance = b,
			SetText  = textSetter(b),
			Destroy  = function() b:Destroy() end,
		}
	end

	-- Panel:AddToggle("Label", default, callback)  or  Panel:AddToggle({ Text, Default, Callback })
	function Panel:AddToggle(textOrOpts, default, callback)
		local opts = typeof(textOrOpts) == "table" and textOrOpts or { Text = textOrOpts, Default = default, Callback = callback }
		local state = opts.Default == true
		order = order + 1

		local horizontal = panelLayout == "Horizontal"
		local row = btn(body, {
			name = "Toggle", colorKey = "surface", text = "",
			sz = horizontal and UDim2.new(0, 0, 0, 30) or UDim2.new(1, 0, 0, 28), z = 4,
		})
		row.LayoutOrder = order
		rnd(row, 6)

		local text = lbl(row, {
			text = opts.Text or "Toggle", font = Enum.Font.BuilderSansMedium, size = 12, colorKey = "sub",
			sz = horizontal and UDim2.new(0, 0, 1, 0) or UDim2.new(1, -52, 1, 0), pos = UDim2.new(0, 10, 0, 0), z = 5,
		})
		text.TextTruncate = Enum.TextTruncate.AtEnd
		if horizontal then
			-- chip: label + switch
			text.AutomaticSize = Enum.AutomaticSize.X
			text.Position = UDim2.new(0, 0, 0, 0)
			text.LayoutOrder = 1
			row.AutomaticSize = Enum.AutomaticSize.X
			pad(row, 10, 10, 0, 0)
			inst("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal,
				VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8),
			}, row)
		end

		local track = frame(row, {
			name = "Track", colorKey = "border",
			size = UDim2.new(0, 30, 0, 16), pos = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), z = 5,
		})
		if horizontal then
			track.Position = UDim2.new(0, 0, 0, 0)
			track.AnchorPoint = Vector2.zero
			track.LayoutOrder = 2
		end
		rnd(track, 8)
		local knob = frame(track, {
			name = "Knob", color = Color3.fromRGB(235, 235, 235),
			size = UDim2.new(0, 12, 0, 12), pos = UDim2.new(0, 2, 0.5, 0), anchor = Vector2.new(0, 0.5), z = 6,
		})
		rnd(knob, 6)

		local function render(animate)
			local goals = { BackgroundColor3 = state and K.white or K.border }
			local knobPos = state and UDim2.new(1, -14, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
			if animate then
				tw(track, goals, 0.15):Play()
				tw(knob, { Position = knobPos }, 0.15):Play()
			else
				track.BackgroundColor3 = goals.BackgroundColor3
				knob.Position = knobPos
			end
		end
		render(false)
		registerThemeUpdater(function() render(false) end, track, true, { "white", "border" })

		row.MouseEnter:Connect(function() tw(row, { BackgroundColor3 = K.border }, 0.12):Play() end)
		row.MouseLeave:Connect(function() tw(row, { BackgroundColor3 = K.surface }, 0.12):Play() end)

		local handle = { Instance = row }
		function handle:Set(value, silent)
			state = value == true
			render(true)
			if not silent and opts.Callback then task.spawn(safeCall, opts.Callback, state) end
		end
		function handle:Get() return state end
		function handle:Destroy() row:Destroy() end
		row.MouseButton1Click:Connect(function() handle:Set(not state) end)
		return handle
	end

	function Panel:Minimize() setMinimized(true) end
	function Panel:Restore()
		sg.Enabled = true
		setMinimized(false)
	end
	function Panel:ToggleMinimize() setMinimized(not minimized) end
	function Panel:IsMinimized() return minimized end

	function Panel:SetTitle(text) titleLbl.Text = tostring(text) end
	function Panel:SetVisible(on) sg.Enabled = on ~= false end
	function Panel:Destroy() sg:Destroy() end

	return Panel
end

local BODY_PART_SET = {
	Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
	LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true,
	LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
	["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
}

local R15_BONES = {
	{"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"},
	{"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"},
	{"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"},
	{"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"},
	{"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"},
}

local R6_BONES = {
	{"Head", "Torso"},
	{"Torso", "Left Arm"}, {"Torso", "Right Arm"},
	{"Torso", "Left Leg"}, {"Torso", "Right Leg"},
}

local function buildDummyRig()
	local m = Instance.new("Model")
	m.Name = "PreviewDummy"
	local skin = Color3.fromRGB(185, 145, 118)
	local shirt = Color3.fromRGB(68, 130, 205)
	local pants = Color3.fromRGB(55, 60, 74)

	local function part(name, size, cf, col, isHead)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.CFrame = cf
		p.Color = col
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if isHead then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType = Enum.MeshType.Head
			mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
			mesh.Parent = p
		end
		p.Parent = m
		return p
	end

	local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 0, 0), shirt)
	hrp.Transparency = 1
	part("UpperTorso", Vector3.new(2, 1.4, 1), CFrame.new(0, 0.3, 0), shirt)
	part("LowerTorso", Vector3.new(2, 0.6, 1), CFrame.new(0, -0.7, 0), pants)
	local head = part("Head", Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, 1.62, 0), skin, true)
	part("LeftUpperArm", Vector3.new(0.9, 1.0, 0.9), CFrame.new(-1.5, 0.5, 0), skin)
	part("LeftLowerArm", Vector3.new(0.85, 0.9, 0.85), CFrame.new(-1.5, -0.45, 0), skin)
	part("LeftHand", Vector3.new(0.8, 0.3, 0.8), CFrame.new(-1.5, -1.05, 0), skin)
	part("RightUpperArm", Vector3.new(0.9, 1.0, 0.9), CFrame.new(1.5, 0.5, 0), skin)
	part("RightLowerArm", Vector3.new(0.85, 0.9, 0.85), CFrame.new(1.5, -0.45, 0), skin)
	part("RightHand", Vector3.new(0.8, 0.3, 0.8), CFrame.new(1.5, -1.05, 0), skin)
	part("LeftUpperLeg", Vector3.new(0.95, 1.0, 0.95), CFrame.new(-0.5, -1.5, 0), pants)
	part("LeftLowerLeg", Vector3.new(0.9, 0.9, 0.9), CFrame.new(-0.5, -2.45, 0), pants)
	part("LeftFoot", Vector3.new(0.9, 0.3, 0.95), CFrame.new(-0.5, -3.05, 0), pants)
	part("RightUpperLeg", Vector3.new(0.95, 1.0, 0.95), CFrame.new(0.5, -1.5, 0), pants)
	part("RightLowerLeg", Vector3.new(0.9, 0.9, 0.9), CFrame.new(0.5, -2.45, 0), pants)
	part("RightFoot", Vector3.new(0.9, 0.3, 0.95), CFrame.new(0.5, -3.05, 0), pants)
	m.PrimaryPart = head
	return m
end

function VantixUI:CreateESPPreview(config)
	config = config or {}
	local curVpInit = camera.ViewportSize
	local mobileMode = isMobile()
	local defW = mobileMode and math.clamp(math.floor(curVpInit.X * 0.34), 145, 180) or 230
	local defH = mobileMode and math.clamp(math.floor(curVpInit.Y * 0.56), 195, 240) or 320
	local width = (config.Size and config.Size[1]) or defW
	local height = (config.Size and config.Size[2]) or defH
	width = math.min(width, math.max(135, curVpInit.X - 16))
	height = math.min(height, math.max(175, curVpInit.Y - 28))
	local title = config.Title or "ESP Preview"
	local username = config.Username or ("@" .. player.Name)
	local targetUserId = config.UserId or player.UserId

	local parent = CoreGui
	pcall(function()
		if typeof(gethui) == "function" then
			parent = gethui()
		elseif typeof(cloneref) == "function" then
			parent = cloneref(CoreGui)
		end
	end)

	local sg = inst("ScreenGui", {
		Name = randomName(), ResetOnSpawn = false,
		IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 998,
	}, parent)
	VantixPanels[#VantixPanels + 1] = sg

	local userVisible = config.Visible ~= false
	local winHidden = false
	sg.Enabled = userVisible

	local card = frame(sg, {
		name = "ESPPreviewCard", trans = 1,
		size = UDim2.new(0, width, 0, height),
		pos = config.Position or UDim2.new(1, -18 - width, 0.5, -height * 0.5),
		z = 2,
	})

	local cardScale = inst("UIScale", { Scale = 0.94 }, card)
	tw(cardScale, { Scale = 1 }, 0.25, Enum.EasingStyle.Back):Play()

	local glow = frame(card, {
		name = "OuterGlow", colorKey = "white", trans = 0.93,
		size = UDim2.new(1, 10, 1, 10), pos = UDim2.new(0, -5, 0, -5), z = 1,
	})
	rnd(glow, 14)

	local panel = inst("CanvasGroup", {
		Name = "Panel", BackgroundColor3 = K.surface, GroupTransparency = 0,
		Size = UDim2.fromScale(1, 1), ZIndex = 2,
	}, card)
	rnd(panel, CORNER)
	brd(panel, "border", 1)
	registerThemeProp(panel, "BackgroundColor3", "surface")

	local header = frame(panel, { name = "Header", colorKey = "surface", trans = 1, size = UDim2.new(1, 0, 0, 34), z = 4 })
	rnd(header, CORNER)
	local titleLbl = lbl(header, {
		text = title, font = Enum.Font.BuilderSansBold, size = 13, colorKey = "text",
		sz = UDim2.new(0.55, -10, 1, 0), pos = UDim2.new(0, 12, 0, 0), z = 5,
	})
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local userLbl = lbl(header, {
		text = username, font = Enum.Font.BuilderSansMedium, size = 11, colorKey = "muted",
		sz = UDim2.new(0.45, -12, 1, 0), pos = UDim2.new(0.55, 0, 0, 0),
		xa = Enum.TextXAlignment.Right, z = 5,
	})
	userLbl.TextTruncate = Enum.TextTruncate.AtEnd

	local Preview = { Gui = sg, Card = card, _sticky = false }
	local stickyWin, stickyMinFn = nil, nil
	local lastSx, lastSy = nil, nil
	local topInset = 0
	pcall(function() topInset = game:GetService("GuiService"):GetGuiInset().Y end)

	local dragging, startPos, startInput, stopCardDrag
	header.InputBegan:Connect(function(input)
		if Preview._sticky then
			-- allow dragging on tight mobile viewports where side docking overlaps
			local curVp = camera.ViewportSize
			if not (stickyWin and (stickyWin.AbsolutePosition.X + stickyWin.AbsoluteSize.X + 12 + width > curVp.X - 6 and stickyWin.AbsolutePosition.X - width - 12 < 6)) then
				return
			end
			Preview._sticky = false
		end
		if (input.UserInputType == MOUSE1 or input.UserInputType == TOUCH) and not dragging then
			dragging, startInput, startPos = true, input.Position, card.Position
			stopCardDrag = trackDrag(function(m)
				local d = m.Position - startInput
				card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end, function()
				dragging, stopCardDrag = false, nil
			end, input)
		end
	end)

	local vpWrap = frame(panel, {
		name = "VPWrap", colorKey = "bg",
		size = UDim2.new(1, -16, 1, -42), pos = UDim2.new(0, 8, 0, 34),
		z = 3, clip = true,
	})
	rnd(vpWrap, 8)
	brd(vpWrap, "border", 1)

	local vpFrame = inst("ViewportFrame", {
		Name = "Viewport",
		BackgroundColor3 = K.bg,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		LightDirection = Vector3.new(-0.6, -1, 1),
		Ambient = Color3.fromRGB(195, 195, 205),
		LightColor = Color3.fromRGB(255, 255, 255),
		ZIndex = 3,
	}, vpWrap)
	registerThemeProp(vpFrame, "BackgroundColor3", "bg")

	local worldModel = inst("WorldModel", { Name = "World" }, vpFrame)
	local vpCam = inst("Camera", { Name = "VPCam", FieldOfView = 34 }, vpFrame)
	vpFrame.CurrentCamera = vpCam

	local highlight = inst("Highlight", {
		Name = "ESPChams",
		Enabled = false,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		FillColor = Color3.fromRGB(255, 80, 80),
		OutlineColor = Color3.fromRGB(255, 255, 255),
		FillTransparency = 0.5,
		OutlineTransparency = 0,
	}, worldModel)

	local overlay = frame(vpWrap, {
		name = "Overlay", trans = 1,
		size = UDim2.fromScale(1, 1), z = 10, clip = true,
	})

	local function makeLine(z)
		return inst("Frame", {
			BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
			Visible = false, ZIndex = z or 12,
		}, overlay)
	end

	local boxFill = inst("Frame", {
		Name = "BoxFill", BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.8,
		Visible = false, ZIndex = 11,
	}, overlay)

	local boxEdges = { makeLine(12), makeLine(12), makeLine(12), makeLine(12) }
	local boxOutlines = { makeLine(11), makeLine(11), makeLine(11), makeLine(11) }
	for _, o in ipairs(boxOutlines) do o.BackgroundColor3 = Color3.new(0, 0, 0) end

	local cornerLines = {}
	for i = 1, 8 do cornerLines[i] = makeLine(12) end

	local healthBg = inst("Frame", {
		Name = "HealthBg", BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.25,
		Visible = false, ZIndex = 12,
	}, overlay)
	local healthFill = inst("Frame", {
		Name = "HealthFill", BorderSizePixel = 0,
		BackgroundColor3 = Color3.fromRGB(80, 225, 110),
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 1), ZIndex = 13,
	}, healthBg)

	local nameLbl = inst("TextLabel", {
		Name = "NameESP", BackgroundTransparency = 1, AutoLocalize = false,
		Font = Enum.Font.BuilderSansBold, TextSize = 12, Text = player.DisplayName,
		TextColor3 = Color3.new(1, 1, 1), TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(160, 16), Visible = false, ZIndex = 13,
	}, overlay)

	local distLbl = inst("TextLabel", {
		Name = "DistESP", BackgroundTransparency = 1, AutoLocalize = false,
		Font = Enum.Font.BuilderSansMedium, TextSize = 11, Text = "24m",
		TextColor3 = Color3.fromRGB(205, 210, 220), TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(160, 14), Visible = false, ZIndex = 13,
	}, overlay)

	local toolLbl = inst("TextLabel", {
		Name = "ToolESP", BackgroundTransparency = 1, AutoLocalize = false,
		Font = Enum.Font.BuilderSansMedium, TextSize = 11, Text = "[Weapon]",
		TextColor3 = Color3.fromRGB(160, 200, 255), TextStrokeColor3 = Color3.new(0, 0, 0),
		TextStrokeTransparency = 0.35, TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.fromOffset(160, 14), Visible = false, ZIndex = 13,
	}, overlay)

	local headDot = inst("Frame", {
		Name = "HeadDot", BorderSizePixel = 0,
		BackgroundColor3 = Color3.fromRGB(255, 80, 80),
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(7, 7),
		Visible = false, ZIndex = 13,
	}, overlay)
	rnd(headDot, 99)
	brd(headDot, Color3.new(0, 0, 0), 1)

	local tracerLine = inst("Frame", {
		Name = "Tracer", BorderSizePixel = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false, ZIndex = 11,
	}, overlay)

	local skelLines = {}
	for i = 1, 14 do
		skelLines[i] = inst("Frame", {
			BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1),
			AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, ZIndex = 12,
		}, overlay)
	end

	local state = {
		Box = false,
		BoxColor = Color3.fromRGB(255, 255, 255),
		BoxStyle = "Full",
		BoxFill = false,
		BoxFillColor = nil,
		BoxFillTransparency = 0.8,
		Name = false,
		NameColor = Color3.fromRGB(255, 255, 255),
		NameText = player.DisplayName,
		HealthBar = false,
		Health = 0.85,
		HealthColor = nil,
		Distance = false,
		DistanceColor = Color3.fromRGB(205, 210, 220),
		DistanceText = "24m",
		Tool = false,
		ToolColor = Color3.fromRGB(160, 200, 255),
		ToolText = "[Weapon]",
		Tracer = false,
		TracerColor = Color3.fromRGB(255, 255, 255),
		TracerOrigin = "Bottom",
		Skeleton = false,
		SkeletonColor = Color3.fromRGB(255, 255, 255),
		HeadDot = false,
		HeadDotColor = Color3.fromRGB(255, 80, 80),
		Chams = false,
		ChamsFillColor = Color3.fromRGB(255, 80, 80),
		ChamsOutlineColor = Color3.fromRGB(255, 255, 255),
		ChamsFillTransparency = 0.5,
		ChamsOutlineTransparency = 0,
		ChamsMaterial = "Neon",
		Arrow = false,
		ArrowColor = Color3.fromRGB(255, 80, 80),
		Sound = false,
		SoundColor = Color3.fromRGB(255, 80, 80),
		AutoRotate = config.AutoRotate == true,
		DragRotate = config.DragRotate ~= false,
	}

	local soundOuter = inst("Frame", {
		Name = "SoundOuter", BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(44, 14),
		Visible = false, ZIndex = 11,
	}, overlay)
	rnd(soundOuter, 99)
	local soundOuterStroke = brd(soundOuter, Color3.fromRGB(255, 80, 80), 1.5)
	soundOuterStroke.Transparency = 0.15

	local soundInner = inst("Frame", {
		Name = "SoundInner", BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(24, 8),
		Visible = false, ZIndex = 11,
	}, overlay)
	rnd(soundInner, 99)
	local soundInnerStroke = brd(soundInner, Color3.fromRGB(255, 80, 80), 1.2)
	soundInnerStroke.Transparency = 0.4

	local arrowArm1, arrowArm2 = makeLine(14), makeLine(14)
	arrowArm1.AnchorPoint = Vector2.new(0.5, 0.5)
	arrowArm2.AnchorPoint = Vector2.new(0.5, 0.5)

	local customElements, customPool = {}, {}
	local function getCustomSlot(id)
		local s = customPool[id]
		if s then return s end
		local holder = inst("Frame", {
			Name = "Custom_" .. tostring(id),
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.fromRGB(16, 16, 22),
			BackgroundTransparency = 1,
			Visible = false,
			ZIndex = 13,
			ClipsDescendants = true,
		}, overlay)
		local cr = rnd(holder, 4)
		local st = brd(holder, Color3.new(1, 1, 1), 1)
		st.Enabled = false
		local barFill = inst("Frame", {
			Name = "BarFill",
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ZIndex = 13,
		}, holder)
		rnd(barFill, 3)
		local txt = inst("TextLabel", {
			Name = "Label",
			BackgroundTransparency = 1,
			AutoLocalize = false,
			Font = Enum.Font.BuilderSansBold,
			TextSize = 10,
			Text = "",
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeColor3 = Color3.new(0, 0, 0),
			TextStrokeTransparency = 0.35,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 14,
		}, holder)
		s = { Holder = holder, Corner = cr, Stroke = st, BarFill = barFill, Label = txt }
		customPool[id] = s
		return s
	end

	local rig, rigParts, isR15, camDist = nil, {}, true, 12
	local origAppearance, savedClothing = {}, {}
	local chamsActive, lastChamsCol, lastChamsMat = false, nil, nil
	local yaw = 0
	local dirty = true

	local function resolveMaterial(matVal)
		if typeof(matVal) == "EnumItem" then return matVal end
		if type(matVal) == "string" and Enum.Material[matVal] then
			return Enum.Material[matVal]
		end
		return Enum.Material.Neon
	end

	local function applyChamsState(on, col, matVal)
		if not rig then return end
		local matEnum = resolveMaterial(matVal)
		if on then
			for _, c in ipairs(savedClothing) do
				if c.Parent then c.Parent = nil end
			end
			for p in pairs(origAppearance) do
				if p.Parent then
					p.Color = col
					p.Material = matEnum
				end
			end
		else
			for p, orig in pairs(origAppearance) do
				if p.Parent then
					p.Color = orig.Color
					p.Material = orig.Material
				end
			end
			for _, c in ipairs(savedClothing) do
				if not c.Parent and rig.Parent then c.Parent = rig end
			end
		end
		chamsActive = on
		lastChamsCol = col
		lastChamsMat = matEnum
	end

	local function bindRig(model)
		if rig and rig.Parent then rig:Destroy() end
		rig = model
		rigParts = {}
		origAppearance = {}
		savedClothing = {}
		chamsActive = false
		lastChamsCol = nil

		-- Reset cloned character pose to neutral upright stance via Motor6D BFS
		-- (ignores active run/jump/slide Motor6D.Transform animations).
		local rootPart = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Torso") or rig:FindFirstChild("UpperTorso")
		if rootPart and rootPart:IsA("BasePart") then
			rootPart.CFrame = CFrame.identity
			local motors = {}
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("Motor6D") and d.Part0 and d.Part1 then
					d.Transform = CFrame.identity
					motors[#motors + 1] = d
				end
			end
			local visited = { [rootPart] = true }
			local queue = { rootPart }
			local qi = 1
			while qi <= #queue do
				local cur = queue[qi]
				qi += 1
				for i = 1, #motors do
					local m = motors[i]
					if m.Part0 == cur and not visited[m.Part1] then
						m.Part1.CFrame = cur.CFrame * m.C0 * m.C1:Inverse()
						visited[m.Part1] = true
						queue[#queue + 1] = m.Part1
					elseif m.Part1 == cur and not visited[m.Part0] then
						m.Part0.CFrame = cur.CFrame * m.C1 * m.C0:Inverse()
						visited[m.Part0] = true
						queue[#queue + 1] = m.Part0
					end
				end
			end
		end

		-- Snap Accessory Handles to their target body parts before removing welds,
		-- because ViewportFrame/WorldModel does not run physics steps on initial load.
		for _, acc in ipairs(rig:GetChildren()) do
			if acc:IsA("Accessory") then
				local handle = acc:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") then
					local snapped = false
					local weld = handle:FindFirstChildOfClass("Weld") or handle:FindFirstChild("AccessoryWeld")
					if weld and weld:IsA("JointInstance") and weld.Part0 and weld.Part1 then
						if weld.Part1 == handle then
							handle.CFrame = weld.Part0.CFrame * weld.C0 * weld.C1:Inverse()
							snapped = true
						elseif weld.Part0 == handle then
							handle.CFrame = weld.Part1.CFrame * weld.C1 * weld.C0:Inverse()
							snapped = true
						end
					end
					if not snapped then
						local hAtt = handle:FindFirstChildOfClass("Attachment")
						if hAtt then
							for _, d in ipairs(rig:GetDescendants()) do
								if d:IsA("Attachment") and d.Name == hAtt.Name and d.Parent and d.Parent:IsA("BasePart") and d.Parent ~= handle then
									handle.CFrame = d.Parent.CFrame * d.CFrame * hAtt.CFrame:Inverse()
									break
								end
							end
						end
					end
				end
			end
		end

		for _, d in ipairs(rig:GetDescendants()) do
			if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then
				d:Destroy()
			elseif d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") then
				table.insert(savedClothing, d)
			elseif d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				if d.Name ~= "HumanoidRootPart" then
					origAppearance[d] = { Color = d.Color, Material = d.Material }
				end
				if BODY_PART_SET[d.Name] then
					table.insert(rigParts, d)
				end
			elseif d:IsA("Humanoid") then
				d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end
		if #rigParts == 0 then
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
					table.insert(rigParts, d)
				end
			end
		end
		isR15 = rig:FindFirstChild("UpperTorso") ~= nil
		rig.Parent = worldModel
		local bMin = Vector3.new(math.huge, math.huge, math.huge)
		local bMax = Vector3.new(-math.huge, -math.huge, -math.huge)
		for _, p in ipairs(rigParts) do
			local cf = p.CFrame
			local hx, hy, hz = p.Size.X * 0.5, p.Size.Y * 0.5, p.Size.Z * 0.5
			for cx = -1, 1, 2 do
				for cy = -1, 1, 2 do
					for cz = -1, 1, 2 do
						local v = cf * Vector3.new(cx * hx, cy * hy, cz * hz)
						bMin = Vector3.new(math.min(bMin.X, v.X), math.min(bMin.Y, v.Y), math.min(bMin.Z, v.Z))
						bMax = Vector3.new(math.max(bMax.X, v.X), math.max(bMax.Y, v.Y), math.max(bMax.Z, v.Z))
					end
				end
			end
		end
		if bMin.X < math.huge then
			local center = (bMin + bMax) * 0.5
			local bodyH = math.clamp(bMax.Y - bMin.Y, 4.4, 8)
			local bodyW = math.clamp(bMax.X - bMin.X, 2.5, 6.5)
			local rotFix = CFrame.identity
			local hrp = rig:FindFirstChild("HumanoidRootPart") or rig:FindFirstChild("Torso") or rig:FindFirstChild("UpperTorso")
			if hrp and hrp:IsA("BasePart") then
				local lv = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
				if lv.Magnitude > 0.01 then
					local ang = math.atan2(-lv.X, -lv.Z)
					rotFix = CFrame.Angles(0, -ang, 0)
				end
			end
			for _, d in ipairs(rig:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CFrame = rotFix * (CFrame.new(-center) * d.CFrame)
				end
			end
			local tanHalfFov = math.tan(math.rad(vpCam.FieldOfView * 0.5))
			local distH = (bodyH * 0.5) / tanHalfFov * 1.78
			local distW = (bodyW * 0.5) / (tanHalfFov * 0.72) * 1.95
			camDist = math.clamp(math.max(distH, distW), 10.5, 19.5)
		else
			camDist = 13.5
		end
		highlight.Adornee = rig
		dirty = true
	end

	local rigLoadGen = 0
	local watchConns = {}
	local charWatchConns = {}
	local reloadQueued = false

	local function clearConns(list)
		for i = #list, 1, -1 do
			local c = list[i]
			list[i] = nil
			pcall(function() c:Disconnect() end)
		end
	end

	local function cloneCharacterRig(char)
		if not char or not char.Parent then return nil end
		local prevArch = char.Archivable
		local restored = {}
		if not prevArch then
			pcall(function() char.Archivable = true end)
		end
		for _, d in ipairs(char:GetDescendants()) do
			if not d.Archivable then
				restored[#restored + 1] = d
				pcall(function() d.Archivable = true end)
			end
		end
		local ok, cloned = pcall(function() return char:Clone() end)
		for _, d in ipairs(restored) do
			pcall(function() d.Archivable = false end)
		end
		if not prevArch then
			pcall(function() char.Archivable = false end)
		end
		if ok and typeof(cloned) == "Instance" then
			return cloned
		end
		return nil
	end

	local function isAppearanceInstance(inst)
		return inst:IsA("Accessory")
			or inst:IsA("Shirt")
			or inst:IsA("Pants")
			or inst:IsA("ShirtGraphic")
			or inst:IsA("BodyColors")
			or inst:IsA("CharacterMesh")
			or inst:IsA("HumanoidDescription")
			or inst:IsA("BasePart")
	end

	local function loadPlayerRig(uid, plrObj)
		rigLoadGen += 1
		local gen = rigLoadGen
		local targetPlr = plrObj or (uid and uid > 0 and Players:GetPlayerByUserId(uid)) or nil
		local liveChar = targetPlr and targetPlr.Character
		local cloned = liveChar and cloneCharacterRig(liveChar) or nil
		if cloned then
			bindRig(cloned)
			return
		end
		local fallback = buildDummyRig()
		bindRig(fallback)
		if uid and uid > 0 then
			task.spawn(function()
				local ok, model = pcall(Players.CreateHumanoidModelFromUserId, Players, uid)
				if gen ~= rigLoadGen or not sg.Parent then
					if ok and typeof(model) == "Instance" then model:Destroy() end
					return
				end
				if ok and typeof(model) == "Instance" then
					bindRig(model)
				end
			end)
		end
	end

	local function watchPlayerModel(uid, plrObj)
		clearConns(watchConns)
		clearConns(charWatchConns)
		reloadQueued = false
		local targetPlr = plrObj or (uid and uid > 0 and Players:GetPlayerByUserId(uid)) or nil
		if not targetPlr then return end

		local function scheduleReload()
			if reloadQueued or not sg.Parent then return end
			reloadQueued = true
			task.delay(0.15, function()
				reloadQueued = false
				if sg.Parent and targetPlr.Parent then
					loadPlayerRig(targetPlr.UserId, targetPlr)
				end
			end)
		end

		local function hookCharacter(char)
			clearConns(charWatchConns)
			if not char then return end
			charWatchConns[#charWatchConns + 1] = char.ChildAdded:Connect(function(child)
				if isAppearanceInstance(child) then scheduleReload() end
			end)
			charWatchConns[#charWatchConns + 1] = char.ChildRemoved:Connect(function(child)
				if isAppearanceInstance(child) then scheduleReload() end
			end)
		end

		watchConns[#watchConns + 1] = targetPlr.CharacterAdded:Connect(function(char)
			hookCharacter(char)
			scheduleReload()
		end)
		watchConns[#watchConns + 1] = targetPlr.CharacterAppearanceLoaded:Connect(function(char)
			hookCharacter(char)
			scheduleReload()
		end)
		if targetPlr.Character then
			hookCharacter(targetPlr.Character)
		end
	end

	local initPlr = (targetUserId == player.UserId) and player or (targetUserId and targetUserId > 0 and Players:GetPlayerByUserId(targetUserId)) or nil
	loadPlayerRig(targetUserId, initPlr)
	watchPlayerModel(targetUserId, initPlr)

	local rotDragging, lastRotX, stopRotDrag = false, 0, nil
	local dragBtn = inst("TextButton", {
		Name = "RotHit", BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
		Size = UDim2.fromScale(1, 1), ZIndex = 15,
	}, vpWrap)
	dragBtn.InputBegan:Connect(function(inp)
		if not state.DragRotate then return end
		if (inp.UserInputType == MOUSE1 or inp.UserInputType == TOUCH) and not rotDragging then
			rotDragging = true
			lastRotX = inp.Position.X
			stopRotDrag = trackDrag(function(m)
				local dx = m.Position.X - lastRotX
				lastRotX = m.Position.X
				yaw = yaw - dx * 0.012
				dirty = true
			end, function()
				rotDragging = false
				stopRotDrag = nil
			end, inp)
		end
	end)

	local function setLine2D(f, x1, y1, x2, y2, thick, col)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		if len < 1 then f.Visible = false return end
		f.Position = UDim2.fromOffset((x1 + x2) * 0.5, (y1 + y2) * 0.5)
		f.Size = UDim2.fromOffset(len, thick)
		f.Rotation = math.deg(math.atan2(dy, dx))
		f.BackgroundColor3 = col
		f.Visible = true
	end

	local function project3D(pos, camCF, tanHalf, aspect, vw, vh)
		local rel = camCF:PointToObjectSpace(pos)
		if rel.Z >= -0.05 then return nil end
		local depth = -rel.Z
		local halfH = tanHalf * depth
		local halfW = halfH * aspect
		local sx = (0.5 + rel.X / (2 * halfW)) * vw
		local sy = (0.5 - rel.Y / (2 * halfH)) * vh
		return sx, sy
	end

	local lastVw, lastVh = 0, 0
	local renderConn
	renderConn = RunService.RenderStepped:Connect(function(dt)
		if not sg.Parent then
			if renderConn then renderConn:Disconnect() end
			return
		end
		if Preview._sticky and stickyWin and stickyWin.Parent and not dragging and not (stickyMinFn and stickyMinFn()) then
			local wp, ws = stickyWin.AbsolutePosition, stickyWin.AbsoluteSize
			if ws.X >= 50 and ws.Y >= 50 then
				local curVp = camera.ViewportSize
				local sx, sy
				if wp.X + ws.X + 12 + width <= curVp.X - 6 then
					sx = math.floor(wp.X + ws.X + 12)
					sy = math.clamp(math.floor(wp.Y + topInset), 6, math.max(6, math.floor(curVp.Y - height - 6)))
				elseif wp.X - width - 12 >= 6 then
					sx = math.floor(wp.X - width - 12)
					sy = math.clamp(math.floor(wp.Y + topInset), 6, math.max(6, math.floor(curVp.Y - height - 6)))
				else
					-- narrow mobile screen: dock neatly bottom-right instead of covering the main UI
					sx = math.max(6, math.floor(curVp.X - width - 8))
					sy = math.max(6, math.floor(curVp.Y - height - 8))
				end
				if sx ~= lastSx or sy ~= lastSy then
					lastSx, lastSy = sx, sy
					card.Position = UDim2.fromOffset(sx, sy)
				end
			end
		end
		if not sg.Enabled or not card.Visible or not rig then return end
		local vw, vh = overlay.AbsoluteSize.X, overlay.AbsoluteSize.Y
		if vw < 10 or vh < 10 then return end
		if vw ~= lastVw or vh ~= lastVh then
			lastVw, lastVh = vw, vh
			dirty = true
		end
		if state.AutoRotate and not rotDragging then
			yaw = yaw + dt * 0.85
			dirty = true
		end
		if not dirty then return end
		dirty = false

		local camPos = Vector3.new(math.sin(yaw) * camDist, 0.12, -math.cos(yaw) * camDist)
		local camCF = CFrame.lookAt(camPos, Vector3.new(0, 0, 0))
		vpCam.CFrame = camCF

		local tanHalf = math.tan(math.rad(vpCam.FieldOfView * 0.5))
		local aspect = vw / vh

		local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
		for _, p in ipairs(rigParts) do
			if p.Parent then
				local cf = p.CFrame
				local hx, hy, hz = p.Size.X * 0.5, p.Size.Y * 0.5, p.Size.Z * 0.5
				for cx = -1, 1, 2 do
					for cy = -1, 1, 2 do
						for cz = -1, 1, 2 do
							local sx, sy = project3D(cf * Vector3.new(cx * hx, cy * hy, cz * hz), camCF, tanHalf, aspect, vw, vh)
							if sx then
								if sx < minX then minX = sx end
								if sy < minY then minY = sy end
								if sx > maxX then maxX = sx end
								if sy > maxY then maxY = sy end
							end
						end
					end
				end
			end
		end

		if minX == math.huge then return end
		minX = math.clamp(minX, 6, vw - 10)
		maxX = math.clamp(maxX, minX + 12, vw - 6)
		minY = math.clamp(minY, 18, vh - 20)
		maxY = math.clamp(maxY, minY + 16, vh - 8)
		local bw, bh = maxX - minX, maxY - minY
		local cx = (minX + maxX) * 0.5

		if state.BoxFill then
			boxFill.Position = UDim2.fromOffset(minX, minY)
			boxFill.Size = UDim2.fromOffset(bw, bh)
			boxFill.BackgroundColor3 = state.BoxFillColor or state.BoxColor
			boxFill.BackgroundTransparency = state.BoxFillTransparency
			boxFill.Visible = true
		else
			boxFill.Visible = false
		end

		local fullBox = state.Box and state.BoxStyle ~= "Corner"
		local cornerBox = state.Box and state.BoxStyle == "Corner"
		if fullBox then
			local bc = state.BoxColor
			local coords = {
				{minX, minY, bw, 1},
				{minX, maxY - 1, bw, 1},
				{minX, minY, 1, bh},
				{maxX - 1, minY, 1, bh},
			}
			for i = 1, 4 do
				local x, y, w, h = coords[i][1], coords[i][2], coords[i][3], coords[i][4]
				boxEdges[i].Position = UDim2.fromOffset(x, y)
				boxEdges[i].Size = UDim2.fromOffset(w, h)
				boxEdges[i].BackgroundColor3 = bc
				boxEdges[i].Visible = true
				boxOutlines[i].Position = UDim2.fromOffset(x - 1, y - 1)
				boxOutlines[i].Size = UDim2.fromOffset(w + 2, h + 2)
				boxOutlines[i].Visible = true
			end
		else
			for i = 1, 4 do
				boxEdges[i].Visible = false
				boxOutlines[i].Visible = false
			end
		end

		if cornerBox then
			local bc = state.BoxColor
			local cw = math.max(6, math.floor(bw * 0.28))
			local ch = math.max(6, math.floor(bh * 0.22))
			local segs = {
				{minX, minY, cw, 1.5}, {minX, minY, 1.5, ch},
				{maxX - cw, minY, cw, 1.5}, {maxX - 1.5, minY, 1.5, ch},
				{minX, maxY - 1.5, cw, 1.5}, {minX, maxY - ch, 1.5, ch},
				{maxX - cw, maxY - 1.5, cw, 1.5}, {maxX - 1.5, maxY - ch, 1.5, ch},
			}
			for i = 1, 8 do
				local c = cornerLines[i]
				c.Position = UDim2.fromOffset(segs[i][1], segs[i][2])
				c.Size = UDim2.fromOffset(segs[i][3], segs[i][4])
				c.BackgroundColor3 = bc
				c.Visible = true
			end
		else
			for i = 1, 8 do cornerLines[i].Visible = false end
		end

		if state.HealthBar then
			local hp = math.clamp(state.Health, 0, 1)
			healthBg.Position = UDim2.fromOffset(minX - 6, minY)
			healthBg.Size = UDim2.fromOffset(4, bh)
			healthFill.Size = UDim2.fromScale(1, hp)
			healthFill.BackgroundColor3 = state.HealthColor or Color3.fromHSV(hp * 0.33, 0.85, 0.95)
			healthBg.Visible = true
		else
			healthBg.Visible = false
		end

		if state.Name then
			nameLbl.Text = state.NameText
			nameLbl.TextColor3 = state.NameColor
			nameLbl.Position = UDim2.fromOffset(cx - 80, math.max(2, minY - 17))
			nameLbl.Visible = true
		else
			nameLbl.Visible = false
		end

		local botY = maxY + 3
		if state.Distance then
			distLbl.Text = state.DistanceText
			distLbl.TextColor3 = state.DistanceColor
			distLbl.Position = UDim2.fromOffset(cx - 80, botY)
			distLbl.Visible = true
			botY = botY + 13
		else
			distLbl.Visible = false
		end

		if state.Tool then
			toolLbl.Text = state.ToolText
			toolLbl.TextColor3 = state.ToolColor
			toolLbl.Position = UDim2.fromOffset(cx - 80, botY)
			toolLbl.Visible = true
			botY = botY + 13
		else
			toolLbl.Visible = false
		end

		-- Custom ESP elements layout (Top / Bottom / Left / Right)
		for _, slot in pairs(customPool) do
			slot.Holder.Visible = false
		end
		local buckets = { Top = {}, Bottom = {}, Left = {}, Right = {} }
		for id, el in pairs(customElements) do
			if el and el.Visible ~= false then
				local posKey = el.Position
				if not buckets[posKey] then posKey = "Right" end
				table.insert(buckets[posKey], el)
			end
		end
		for _, list in pairs(buckets) do
			if #list > 1 then
				table.sort(list, function(a, b)
					local oa, ob = a.Order or 0, b.Order or 0
					if oa ~= ob then return oa < ob end
					return tostring(a.Id) < tostring(b.Id)
				end)
			end
		end

		local function layoutCustomItem(el, xPos, yPos, align)
			local slot = getCustomSlot(el.Id)
			local style = el.Style or "Text"
			local col = typeof(el.Color) == "Color3" and el.Color or Color3.new(1, 1, 1)
			local text = tostring(el.Text or "")
			local tSize = el.TextSize or ((align == "Left" or align == "Right") and 10 or 11)
			local font = (style == "Badge") and Enum.Font.BuilderSansBold or Enum.Font.BuilderSansMedium
			slot.Label.Font = font
			slot.Label.TextSize = tSize
			slot.Label.Text = text
			slot.Label.TextColor3 = col
			local bounds = TextService:GetTextSize(text, tSize, font, Vector2.new(vw, 32))
			local padX = (style == "Badge") and 10 or 4
			local itemH = (style == "Bar") and (text ~= "" and 16 or 7) or (style == "Badge" and (tSize + 5) or (tSize + 2))
			local maxAllowedW = vw - 8
			local itemW = math.min(maxAllowedW, math.max((style == "Bar" and 48 or 18), bounds.X + padX))

			if style == "Badge" then
				slot.Holder.BackgroundColor3 = typeof(el.BgColor) == "Color3" and el.BgColor or Color3.fromRGB(16, 16, 22)
				slot.Holder.BackgroundTransparency = type(el.BgTransparency) == "number" and el.BgTransparency or 0.2
				slot.Corner.CornerRadius = UDim.new(0, 4)
				slot.Stroke.Enabled = true
				slot.Stroke.Color = col
				slot.Stroke.Transparency = 0.35
				slot.BarFill.Visible = false
				slot.Label.Visible = true
				slot.Label.TextXAlignment = Enum.TextXAlignment.Center
			elseif style == "Bar" then
				slot.Holder.BackgroundColor3 = typeof(el.BgColor) == "Color3" and el.BgColor or Color3.fromRGB(14, 14, 18)
				slot.Holder.BackgroundTransparency = type(el.BgTransparency) == "number" and el.BgTransparency or 0.25
				slot.Corner.CornerRadius = UDim.new(0, 3)
				slot.Stroke.Enabled = true
				slot.Stroke.Color = Color3.new(0, 0, 0)
				slot.Stroke.Transparency = 0.2
				local ratio = math.clamp(type(el.Value) == "number" and el.Value or 1, 0, 1)
				slot.BarFill.BackgroundColor3 = col
				slot.BarFill.Size = UDim2.new(ratio, 0, 0, text ~= "" and 3 or itemH)
				slot.BarFill.Position = UDim2.new(0, 0, 1, -(text ~= "" and 3 or itemH))
				slot.BarFill.Visible = true
				slot.Label.Visible = text ~= ""
				slot.Label.Size = UDim2.new(1, 0, 1, -3)
				slot.Label.TextXAlignment = Enum.TextXAlignment.Center
			else
				slot.Holder.BackgroundTransparency = 1
				slot.Stroke.Enabled = false
				slot.BarFill.Visible = false
				slot.Label.Visible = true
				slot.Label.Size = UDim2.fromScale(1, 1)
				slot.Label.TextXAlignment = (align == "Right") and Enum.TextXAlignment.Left
					or ((align == "Left") and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center)
			end

			local finalX = xPos
			if align == "Center" then
				finalX = math.clamp(math.floor(xPos - itemW * 0.5), 3, math.max(3, vw - itemW - 3))
			elseif align == "Left" then
				finalX = math.max(3, xPos - itemW)
			else
				finalX = math.min(xPos, math.max(3, vw - itemW - 3))
			end
			slot.Holder.Position = UDim2.fromOffset(finalX, math.clamp(yPos, 2, math.max(2, vh - itemH - 2)))
			slot.Holder.Size = UDim2.fromOffset(itemW, itemH)
			slot.Holder.Visible = true
			return itemH
		end

		local curTopY = state.Name and (math.max(2, minY - 17) - 2) or (minY - 2)
		for _, el in ipairs(buckets.Top) do
			local style = el.Style or "Text"
			local tSize = el.TextSize or 11
			local itemH = (style == "Bar") and (el.Text ~= "" and 16 or 7) or (style == "Badge" and (tSize + 5) or (tSize + 2))
			curTopY = curTopY - itemH
			layoutCustomItem(el, cx, curTopY, "Center")
			curTopY = curTopY - 2
		end

		local curBotY = botY
		for _, el in ipairs(buckets.Bottom) do
			local hUsed = layoutCustomItem(el, cx, curBotY, "Center")
			curBotY = curBotY + hUsed + 2
		end

		local curRightY = minY
		local rightX = maxX + 6
		for _, el in ipairs(buckets.Right) do
			local hUsed = layoutCustomItem(el, rightX, curRightY, "Right")
			curRightY = curRightY + hUsed + 3
		end

		local curLeftY = minY
		local leftEndX = minX - (state.HealthBar and 10 or 6)
		for _, el in ipairs(buckets.Left) do
			local hUsed = layoutCustomItem(el, leftEndX, curLeftY, "Left")
			curLeftY = curLeftY + hUsed + 3
		end

		if state.Sound then
			local sc = state.SoundColor or state.BoxColor
			soundOuter.Position = UDim2.fromOffset(cx, maxY - 2)
			soundInner.Position = UDim2.fromOffset(cx, maxY - 2)
			soundOuterStroke.Color = sc
			soundInnerStroke.Color = sc
			soundOuter.Visible = true
			soundInner.Visible = true
		else
			soundOuter.Visible = false
			soundInner.Visible = false
		end

		if state.Arrow then
			local ac = state.ArrowColor or state.BoxColor
			local ax, ay = vw - 18, 22
			setLine2D(arrowArm1, ax - 7, ay - 5, ax + 2, ay, 2, ac)
			setLine2D(arrowArm2, ax - 7, ay + 5, ax + 2, ay, 2, ac)
		else
			arrowArm1.Visible = false
			arrowArm2.Visible = false
		end

		local headPart = rig:FindFirstChild("Head")
		if state.HeadDot and headPart and headPart:IsA("BasePart") then
			local hx, hy = project3D(headPart.Position, camCF, tanHalf, aspect, vw, vh)
			if hx then
				headDot.Position = UDim2.fromOffset(hx, hy)
				headDot.BackgroundColor3 = state.HeadDotColor
				headDot.Visible = true
			else
				headDot.Visible = false
			end
		else
			headDot.Visible = false
		end

		if state.Tracer then
			local oy = state.TracerOrigin == "Top" and 0 or (state.TracerOrigin == "Center" and vh * 0.5 or vh)
			setLine2D(tracerLine, vw * 0.5, oy, cx, maxY, 1.5, state.TracerColor)
		else
			tracerLine.Visible = false
		end

		if state.Skeleton then
			local bones = isR15 and R15_BONES or R6_BONES
			for i = 1, 14 do
				local pair = bones[i]
				if pair then
					local pA, pB = rig:FindFirstChild(pair[1]), rig:FindFirstChild(pair[2])
					if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
						local x1, y1 = project3D(pA.Position, camCF, tanHalf, aspect, vw, vh)
						local x2, y2 = project3D(pB.Position, camCF, tanHalf, aspect, vw, vh)
						if x1 and x2 then
							setLine2D(skelLines[i], x1, y1, x2, y2, 1.5, state.SkeletonColor)
						else
							skelLines[i].Visible = false
						end
					else
						skelLines[i].Visible = false
					end
				else
					skelLines[i].Visible = false
				end
			end
		else
			for i = 1, 14 do skelLines[i].Visible = false end
		end

		local wantMat = resolveMaterial(state.ChamsMaterial)
		if state.Chams ~= chamsActive or (state.Chams and (state.ChamsFillColor ~= lastChamsCol or wantMat ~= lastChamsMat)) then
			applyChamsState(state.Chams, state.ChamsFillColor, wantMat)
		end
		highlight.Enabled = state.Chams
		if state.Chams then
			highlight.FillColor = state.ChamsFillColor
			highlight.OutlineColor = state.ChamsOutlineColor
			highlight.FillTransparency = state.ChamsFillTransparency
			highlight.OutlineTransparency = state.ChamsOutlineTransparency
		end
	end)

	sg.Destroying:Connect(function()
		clearConns(watchConns)
		clearConns(charWatchConns)
		if renderConn then renderConn:Disconnect(); renderConn = nil end
		if stopCardDrag then stopCardDrag() end
		if stopRotDrag then stopRotDrag() end
	end)

	function Preview:_bindSticky(winFrame, minFn, on)
		stickyWin = winFrame
		stickyMinFn = minFn
		self._sticky = on ~= false
		lastSx, lastSy = nil, nil
	end
	function Preview:SetSticky(on)
		self._sticky = on ~= false
		lastSx, lastSy = nil, nil
	end

	function Preview:_setWindowHidden(hidden)
		winHidden = hidden == true
		sg.Enabled = userVisible and not winHidden
		if sg.Enabled then dirty = true end
	end
	function Preview:SetVisible(on)
		userVisible = on ~= false
		sg.Enabled = userVisible and not winHidden
		if sg.Enabled then dirty = true end
	end
	function Preview:IsVisible() return userVisible end
	function Preview:Toggle() self:SetVisible(not userVisible) end
	function Preview:SetTitle(t) titleLbl.Text = tostring(t or "ESP Preview") end
	function Preview:SetUsername(u) userLbl.Text = tostring(u or "") end
	function Preview:SetPlayer(uidOrPlayer)
		if typeof(uidOrPlayer) == "Instance" and uidOrPlayer:IsA("Player") then
			state.NameText = uidOrPlayer.DisplayName
			userLbl.Text = "@" .. uidOrPlayer.Name
			loadPlayerRig(uidOrPlayer.UserId, uidOrPlayer)
			watchPlayerModel(uidOrPlayer.UserId, uidOrPlayer)
		elseif type(uidOrPlayer) == "number" then
			local plr = Players:GetPlayerByUserId(uidOrPlayer)
			loadPlayerRig(uidOrPlayer, plr)
			watchPlayerModel(uidOrPlayer, plr)
		end
		dirty = true
	end
	function Preview:SetAutoRotate(on) state.AutoRotate = on == true; dirty = true end
	function Preview:SetBox(on, col, style)
		if on ~= nil then state.Box = on == true end
		if typeof(col) == "Color3" then state.BoxColor = col end
		if type(style) == "string" then state.BoxStyle = style end
		dirty = true
	end
	function Preview:SetBoxFill(on, col, trans)
		if on ~= nil then state.BoxFill = on == true end
		if typeof(col) == "Color3" then state.BoxFillColor = col end
		if type(trans) == "number" then state.BoxFillTransparency = math.clamp(trans, 0, 1) end
		dirty = true
	end
	function Preview:SetName(on, col, text)
		if on ~= nil then state.Name = on == true end
		if typeof(col) == "Color3" then state.NameColor = col end
		if text ~= nil then state.NameText = tostring(text) end
		dirty = true
	end
	function Preview:SetHealthBar(on, hp, col)
		if on ~= nil then state.HealthBar = on == true end
		if type(hp) == "number" then state.Health = hp > 1 and (hp / 100) or hp end
		if typeof(col) == "Color3" then state.HealthColor = col end
		dirty = true
	end
	function Preview:SetDistance(on, col, text)
		if on ~= nil then state.Distance = on == true end
		if typeof(col) == "Color3" then state.DistanceColor = col end
		if text ~= nil then state.DistanceText = tostring(text) end
		dirty = true
	end
	function Preview:SetTool(on, col, text)
		if on ~= nil then state.Tool = on == true end
		if typeof(col) == "Color3" then state.ToolColor = col end
		if text ~= nil then state.ToolText = tostring(text) end
		dirty = true
	end
	function Preview:SetTracer(on, col, origin)
		if on ~= nil then state.Tracer = on == true end
		if typeof(col) == "Color3" then state.TracerColor = col end
		if type(origin) == "string" then state.TracerOrigin = origin end
		dirty = true
	end
	function Preview:SetSkeleton(on, col)
		if on ~= nil then state.Skeleton = on == true end
		if typeof(col) == "Color3" then state.SkeletonColor = col end
		dirty = true
	end
	function Preview:SetHeadDot(on, col)
		if on ~= nil then state.HeadDot = on == true end
		if typeof(col) == "Color3" then state.HeadDotColor = col end
		dirty = true
	end
	function Preview:SetChams(on, fillCol, outlineCol, fillTrans, outlineTrans, matName)
		if on ~= nil then state.Chams = on == true end
		if typeof(fillCol) == "Color3" then state.ChamsFillColor = fillCol end
		if typeof(outlineCol) == "Color3" then state.ChamsOutlineColor = outlineCol end
		if type(fillTrans) == "number" then state.ChamsFillTransparency = math.clamp(fillTrans, 0, 1) end
		if type(outlineTrans) == "number" then state.ChamsOutlineTransparency = math.clamp(outlineTrans, 0, 1) end
		if matName ~= nil then state.ChamsMaterial = matName end
		dirty = true
	end
	function Preview:SetArrow(on, col)
		if on ~= nil then state.Arrow = on == true end
		if typeof(col) == "Color3" then state.ArrowColor = col end
		dirty = true
	end
	function Preview:SetSound(on, col)
		if on ~= nil then state.Sound = on == true end
		if typeof(col) == "Color3" then state.SoundColor = col end
		dirty = true
	end
	function Preview:SetCustomElement(id, opts)
		local key = tostring(id or (type(opts) == "table" and (opts.Id or opts.Name)) or "")
		if key == "" then return end
		if opts == nil or opts == false then
			customElements[key] = nil
		elseif type(opts) == "table" then
			local entry = customElements[key] or { Id = key }
			for k, v in pairs(opts) do
				entry[k] = v
			end
			entry.Id = key
			if entry.Visible == nil then entry.Visible = true end
			customElements[key] = entry
		elseif type(opts) == "string" then
			customElements[key] = { Id = key, Text = opts, Visible = true }
		end
		dirty = true
	end
	Preview.AddCustomElement = Preview.SetCustomElement
	function Preview:RemoveCustomElement(id)
		if id ~= nil then
			customElements[tostring(id)] = nil
			dirty = true
		end
	end
	function Preview:ClearCustomElements()
		table.clear(customElements)
		dirty = true
	end
	function Preview:SetCustomElements(listOrMap)
		table.clear(customElements)
		if type(listOrMap) == "table" then
			if #listOrMap > 0 then
				for i, el in ipairs(listOrMap) do
					if type(el) == "table" then
						local key = tostring(el.Id or el.Name or ("item_" .. i))
						local copy = table.clone(el)
						copy.Id = key
						if copy.Order == nil then copy.Order = i end
						if copy.Visible == nil then copy.Visible = true end
						customElements[key] = copy
					end
				end
			else
				for key, el in pairs(listOrMap) do
					if type(el) == "table" then
						local copy = table.clone(el)
						copy.Id = tostring(key)
						if copy.Visible == nil then copy.Visible = true end
						customElements[copy.Id] = copy
					end
				end
			end
		end
		dirty = true
	end
	function Preview:Update(tbl)
		if type(tbl) ~= "table" then return end
		for k, v in pairs(tbl) do
			if k == "CustomElements" then
				self:SetCustomElements(v)
			elseif state[k] ~= nil or k == "BoxFillColor" or k == "HealthColor" then
				state[k] = v
			end
		end
		dirty = true
	end
	function Preview:Destroy()
		if sg and sg.Parent then sg:Destroy() end
	end

	return Preview
end

return VantixUI
