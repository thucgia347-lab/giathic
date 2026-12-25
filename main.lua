-- GIATHIC HUB v25 (Potassium) — proposed, chưa test trong game
-- Credits: made by @mitsuaki_dev on discord, revised by @ipisspeople0ff on discord

repeat task.wait() until game:IsLoaded()

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local VirtualInputManager = (function()
	local ok, svc = pcall(function() return game:GetService("VirtualInputManager") end)
	return ok and svc or nil
end)()
local WS = workspace
local LP = Players.LocalPlayer

local ParentGui = (function()
	local ok, core = pcall(function() return gethui and gethui() end)
	return (ok and core) or LP:WaitForChild("PlayerGui")
end)()

-- Palette — monochrome black/white, translucent
local C_BORDER   = Color3.fromRGB(255, 255, 255)
local C_ACCENT2  = Color3.fromRGB(200, 200, 200)
local C_BAR      = Color3.fromRGB(0, 0, 0)
local C_BODY     = Color3.fromRGB(8, 8, 8)
local C_ROW_DARK = Color3.fromRGB(18, 18, 18)
local C_ROW_LITE = Color3.fromRGB(38, 38, 38)
local C_TEXT     = Color3.fromRGB(255, 255, 255)
local C_MUTED    = Color3.fromRGB(170, 170, 170)
local C_OFF      = Color3.fromRGB(55, 55, 55)
local C_DANGER   = Color3.fromRGB(236, 80, 112)
local C_PART     = Color3.fromRGB(255, 255, 255)

local CONFIG_VERSION = 20
local ConfigFile = "GiathicHub_Config.json"
local Old = {}
local Level, Watching = 0, false
local Queue, Flushing = {}, false
local Conns, Tasks = {}, {}
local Alive = true
local Flying, FlySpeed = false, 80
local FlyAlign, FlyVel = nil, nil
local Noclip = false
local AutoAttack, NoAttackFX = false, false
local SanguineRange = 28
local LastAttack = 0
local AttackCooldown = 0.5
local MemoryConfig = nil
local SyncUI = {}
local Lang = "vi"

local ESPPlayers, ESPIslands, ESPPortals = false, false, false
local ESPCache = {}
local ESPThread = nil

local ESPConfig = {
	SeaByPlaceId = { [2753915549] = 1, [4442272183] = 2, [7449423635] = 3 },
	LocationsPath = { "_WorldOrigin", "Locations" },
	MapFolder = "Map",
	IgnoreNames = { ["Sea"] = true },
	MaxIslandHighlights = 200,
	OnIslandMin = 600, OnIslandMax = 2500, OnIslandHeight = 1200,
	CastleNames = { "castleonthesea", "seacastle", "boatcastle" },
	PortalKeywords = { "portal", "teleport" },
	PortalScanRadius = 1500,
	PortalFile = "GiathicHub_Portals.json",
}
local CurrentSea = ESPConfig.SeaByPlaceId[game.PlaceId]

local function getHWID()
	if type(gethwid) == "function" then return gethwid() end
	if syn and type(syn.get_hwid) == "function" then return syn.get_hwid() end
	if type(krnl_gethwid) == "function" then return krnl_gethwid() end
	return "UNKNOWN"
end
local HWID = getHWID()

local Strings = {
	en = {
		title = "GIATHIC HUB",
		lag = "Fix Lag", fly = "Fly", combat = "Combat", setting = "Setting", esp = "ESP",
		fly_toggle = "Enable Fly (WASD · Space/E up · Ctrl/Q down)",
		fly_speed = "Fly Speed: %d", stop_fly = "Stop Fly & Reset Velocity",
		auto_attack = "Auto Attack (players + mobs in range)",
		no_fx = "No Attack FX", noclip = "Noclip",
		team_marines = "Switch Team: Marines", team_pirates = "Switch Team: Pirates",
		save_cfg = "Save Config", load_cfg = "Load Config",
		restore_gfx = "Restore Graphics (LV 0)", panic = "Panic (disable all & restore)",
		lang_btn = "Language: English (click -> Tiếng Việt)",
		saved = "Saved ✓", loaded = "Loaded ✓",
		lag_fmt = "LV %d · %s",
		hwid_lbl = "HWID: %s",
		cd_btn = "Attack Cooldown: %.2fs",
		esp_players = "ESP Players", esp_islands = "ESP Islands (whole current sea)",
		pvp = "PvP", farm = "Farm", esp_portals = "ESP Portals (Castle on the Sea)",
		mark_portal = "Mark portal where I stand", clear_portal = "Clear my portal marks",
		aim = "Aim lock players (FOV)", aim_radius = "FOV radius: %d px",
		move_enable = "Speed/Jump Boost",
		move_speed = "WalkSpeed: %d",
		move_jump = "JumpPower/Height: %d",
		auto_v3 = "Auto V3 (press T when ready)",
		auto_v4 = "Auto V4 (press V when full)",
		farm_level = "Farm Level (quest mobs)", farm_nearest = "Farm Nearest", farm_bones = "Farm Bones (Sea 3)",
		hover = "Height above mob: %d",
	},
	vi = {
		title = "GIATHIC HUB",
		lag = "Fix Lag", fly = "Bay", combat = "Chiến đấu", setting = "Cài đặt", esp = "ESP",
		fly_toggle = "Bật bay (WASD · Space/E lên · Ctrl/Q xuống)",
		fly_speed = "Tốc độ bay: %d", stop_fly = "Dừng bay & reset vận tốc",
		auto_attack = "Tự động đánh (người chơi + quái trong tầm)",
		no_fx = "Tắt hiệu ứng đánh", noclip = "Noclip (xuyên vật thể)",
		team_marines = "Đổi phe: Marines", team_pirates = "Đổi phe: Pirates",
		save_cfg = "Lưu cấu hình", load_cfg = "Tải cấu hình",
		restore_gfx = "Khôi phục đồ họa (LV 0)", panic = "Panic (tắt hết & khôi phục)",
		lang_btn = "Ngôn ngữ: Tiếng Việt (bấm -> English)",
		saved = "Đã lưu ✓", loaded = "Đã tải ✓",
		lag_fmt = "LV %d · %s",
		hwid_lbl = "HWID: %s",
		cd_btn = "Cooldown đánh: %.2fs",
		esp_players = "ESP Người chơi", esp_islands = "ESP Đảo (tất cả đảo của sea này)",
		pvp = "PvP", farm = "Farm", esp_portals = "ESP Cổng dịch chuyển (Pháo đài trên biển)",
		mark_portal = "Đánh dấu cổng tại chỗ đang đứng", clear_portal = "Xóa các cổng đã đánh dấu",
		aim = "Khóa mục tiêu người chơi (FOV)", aim_radius = "Bán kính FOV: %d px",
		move_enable = "Tăng tốc chạy & nhảy",
		move_speed = "Tốc độ chạy: %d",
		move_jump = "Độ nhảy: %d",
		auto_v3 = "Auto V3 (bấm T khi hồi xong)",
		auto_v4 = "Auto V4 (bấm V khi đầy nộ)",
		farm_level = "Farm Level (quái nhiệm vụ)", farm_nearest = "Farm quái gần nhất", farm_bones = "Farm Xương (Sea 3)",
		hover = "Độ cao trên đầu quái: %d",
	},
}
local function T(key, ...)
	local s = (Strings[Lang] and Strings[Lang][key]) or Strings.en[key] or key
	if select("#", ...) > 0 then return string.format(s, ...) end
	return s
end

local LevelDescs = {
	[1] = "Particle / Trail / Beam / Fire / Smoke",
	[2] = "+ Highlight & Sparkles",
	[3] = "+ Lights & PostEffects",
	[4] = "+ Atmosphere, Clouds & Water",
	[5] = "+ Shadows & Reflectance",
	[6] = "+ Hide Decals & Textures",
	[7] = "+ Strip SurfaceAppearance",
	[8] = "+ SmoothPlastic & Mesh Textures",
	[9] = "+ SpecialMesh Strip",
	[10] = "+ Disable Particle Lifetime",
	[11] = "+ Zero Light Brightness",
	[12] = "+ Disable Terrain Decoration",
	[13] = "+ Zero Fog & Environment",
	[14] = "+ Hide Gui-in-World / BillboardGui",
	[15] = "+ Strip MeshPart TextureID + Sound",
}

local function save(o, p)
	Old[o] = Old[o] or {}
	if Old[o][p] == nil then
		local ok, v = pcall(function() return o[p] end)
		if ok then Old[o][p] = v end
	end
end
local function setp(o, p, v) save(o, p); pcall(function() o[p] = v end) end

local function isEffect(o)
	if not o then return false end
	if o:GetAttribute("GiathicESP") then return false end
	if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam")
		or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles") or o:IsA("Highlight") then return true end
	local n = string.lower(o.Name)
	return (o:IsA("BasePart") or o:IsA("Model") or o:IsA("Folder"))
		and (string.find(n, "fx", 1, true) or string.find(n, "effect", 1, true) or string.find(n, "slash", 1, true))
end

local function suppressEffect(o)
	if not o or not o.Parent then return end
	if o:GetAttribute("GiathicESP") then return end
	pcall(function()
		if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam")
			or o:IsA("Fire") or o:IsA("Smoke") or o:IsA("Sparkles") or o:IsA("Highlight") then
			o.Enabled = false
			if o:IsA("ParticleEmitter") then o.Rate = 0 end
		elseif o:IsA("BasePart") then
			local n = string.lower(o.Name)
			if string.find(n, "fx", 1, true) or string.find(n, "effect", 1, true) or string.find(n, "slash", 1, true) then
				o.Transparency = 1; o.CanCollide = false
			end
		end
	end)
end

local function opt(o, n)
	if not o or not o.Parent then return end
	if o:GetAttribute("GiathicESP") then return end
	if n >= 1 and (o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam") or o:IsA("Fire") or o:IsA("Smoke")) then setp(o, "Enabled", false) end
	if n >= 2 and (o:IsA("Highlight") or o:IsA("Sparkles")) then setp(o, "Enabled", false) end
	if n >= 3 and (o:IsA("PointLight") or o:IsA("SpotLight") or o:IsA("SurfaceLight") or o:IsA("BlurEffect") or o:IsA("BloomEffect") or o:IsA("SunRaysEffect") or o:IsA("ColorCorrectionEffect")) then setp(o, "Enabled", false) end
	if n >= 4 and (o:IsA("Atmosphere") or o:IsA("Clouds")) then save(o, "Parent"); pcall(function() o.Parent = nil end) end
	if n >= 5 and o:IsA("BasePart") then setp(o, "CastShadow", false); setp(o, "Reflectance", 0) end
	if n >= 6 and (o:IsA("Decal") or o:IsA("Texture")) then setp(o, "Transparency", 1) end
	if n >= 7 and o:IsA("SurfaceAppearance") then save(o, "Parent"); pcall(function() o.Parent = nil end) end
	if n >= 8 and o:IsA("BasePart") then
		setp(o, "Material", Enum.Material.SmoothPlastic)
		if o:IsA("MeshPart") then setp(o, "TextureID", "") end
	end
	if n >= 9 and o:IsA("SpecialMesh") then setp(o, "TextureId", "") end
	if n >= 10 and o:IsA("ParticleEmitter") then pcall(function() o.Lifetime = NumberRange.new(0) end) end
	if n >= 11 and (o:IsA("PointLight") or o:IsA("SpotLight") or o:IsA("SurfaceLight")) then setp(o, "Brightness", 0) end
	if n >= 13 and (o:IsA("Atmosphere") or o:IsA("Clouds")) then save(o, "Parent"); pcall(function() o.Parent = nil end) end
	if n >= 14 and (o:IsA("BillboardGui") or o:IsA("SurfaceGui")) then setp(o, "Enabled", false) end
	if n >= 15 and o:IsA("MeshPart") then setp(o, "TextureID", "") end
	if n >= 15 and o:IsA("Sound") then setp(o, "Playing", false); setp(o, "Volume", 0) end
end

local function applyLag(n)
	Level, Watching = n, true
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	if type(setfpscap) == "function" then pcall(setfpscap, n >= 15 and 60 or (n >= 6 and 240 or 120)) end
	setp(Lighting, "GlobalShadows", false)
	setp(Lighting, "EnvironmentDiffuseScale", 0)
	setp(Lighting, "EnvironmentSpecularScale", 0)
	if n >= 4 then
		setp(Lighting, "FogEnd", 1e9)
		local t = WS:FindFirstChildOfClass("Terrain")
		if t then
			setp(t, "Decoration", false); setp(t, "WaterWaveSize", 0)
			setp(t, "WaterWaveSpeed", 0); setp(t, "WaterReflectance", 0); setp(t, "WaterTransparency", 1)
		end
	end
	local all = WS:GetDescendants()
	task.spawn(function()
		for i = 1, #all do
			if not Alive then break end
			opt(all[i], n)
			if i % 400 == 0 then task.wait() end
		end
		for _, o in ipairs(Lighting:GetDescendants()) do opt(o, n) end
	end)
end

local function restoreLag()
	Watching, Level = false, 0
	table.clear(Queue)
	for o, ps in pairs(Old) do
		for p, v in pairs(ps) do pcall(function() o[p] = v end) end
	end
	table.clear(Old)
	if type(setfpscap) == "function" then pcall(setfpscap, 999) end
end

local function clearFly()
	if FlyAlign then pcall(function() FlyAlign:Destroy() end); FlyAlign = nil end
	if FlyVel then pcall(function() FlyVel:Destroy() end); FlyVel = nil end
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero; hrp.AssemblyAngularVelocity = Vector3.zero end) end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum.PlatformStand = false end) end
end

local function setFly(state)
	Flying = state == true
	if SyncUI.fly then SyncUI.fly(Flying) end
	if not Flying then clearFly(); return end
	local char = LP.Character; if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end
	clearFly()
	pcall(function()
		hum.PlatformStand = true
		hum:ChangeState(Enum.HumanoidStateType.Physics)
		hrp.CFrame = hrp.CFrame + Vector3.new(0, 4, 0)
	end)
	FlyAlign = Instance.new("AlignOrientation")
	FlyAlign.Mode = Enum.OrientationAlignmentMode.OneAttachment
	FlyAlign.MaxTorque = 9e9; FlyAlign.Responsiveness = 80
	local att = Instance.new("Attachment"); att.Parent = hrp
	FlyAlign.Attachment0 = att; FlyAlign.Parent = hrp
	FlyVel = Instance.new("LinearVelocity")
	FlyVel.MaxForce = 9e9; FlyVel.VectorVelocity = Vector3.zero
	FlyVel.Attachment0 = att; FlyVel.Parent = hrp
end
local function stopFly() setFly(false) end

local function findCommF()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes and remotes:FindFirstChild("CommF_") then return remotes.CommF_ end
	for _, v in ipairs(ReplicatedStorage:GetDescendants()) do
		if v.Name == "CommF_" and v:IsA("RemoteFunction") then return v end
	end
	return nil
end
local function setTeam(teamName)
	local comm = findCommF(); if not comm then return false end
	for _ = 1, 2 do
		local ok = pcall(function() comm:InvokeServer("SetTeam", teamName) end)
		if ok and LP.Team and LP.Team.Name == teamName then return true end
		task.wait(0.35)
	end
	return LP.Team and LP.Team.Name == teamName or false
end

local function getEnemyHumans()
	local list = {}
	local seen = {}
	local function consider(model, hum)
		if not model or not hum or seen[model] then return end
		if model == LP.Character then return end
		if hum.Health <= 0 then return end
		local hrp = model:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		seen[model] = true
		list[#list + 1] = { model = model, hum = hum, hrp = hrp }
	end
	local enemies = WS:FindFirstChild("Enemies")
	if enemies then
		for _, m in ipairs(enemies:GetChildren()) do
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then consider(m, hum) end
		end
	end
	local mobs = WS:FindFirstChild("Mobs")
	if mobs then
		for _, m in ipairs(mobs:GetChildren()) do
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then consider(m, hum) end
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local hum = p.Character:FindFirstChildOfClass("Humanoid")
			if hum then consider(p.Character, hum) end
		end
	end
	if #list == 0 then
		for _, d in ipairs(WS:GetDescendants()) do
			if d:IsA("Humanoid") and d.Health > 0 then
				local model = d.Parent
				if model and model ~= LP.Character then
					local hrp = model:FindFirstChild("HumanoidRootPart")
					if hrp then
						seen[model] = true
						list[#list + 1] = { model = model, hum = d, hrp = hrp }
					end
				end
			end
		end
	end
	return list
end

local function nearestEnemy()
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local best, bestD = nil, math.huge
	for _, e in ipairs(getEnemyHumans()) do
		local d = (e.hrp.Position - hrp.Position).Magnitude
		if d <= SanguineRange and d < bestD then best, bestD = e, d end
	end
	return best
end

local function getTool()
	local char = LP.Character
	if not char then return nil end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then return tool end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local bp = LP:FindFirstChild("Backpack")
	if hum and bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then
				pcall(function() hum:EquipTool(t) end)
				task.wait(0.08)
				local now = char:FindFirstChildOfClass("Tool")
				if now then return now end
			end
		end
	end
	return nil
end

local function tryAttack()
	local tool = getTool()
	if not tool then return false end
	local ok = pcall(function() tool:Activate() end)
	if ok and tool.Enabled ~= false then return true end
	if VirtualInputManager then
		local cam = WS.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		pcall(function()
			VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, true, game, 1)
			task.wait(0.03)
			VirtualInputManager:SendMouseButtonEvent(vp.X * 0.5, vp.Y * 0.5, 0, false, game, 1)
		end)
		return true
	end
	return false
end

local function autoAttackLoop()
	while Alive do
		task.wait(0.08)
		if AutoAttack then
			local now = os.clock()
			if now - LastAttack >= AttackCooldown then
				local target = nearestEnemy()
				if target then
					if tryAttack() then LastAttack = now end
				end
			end
		end
		if NoAttackFX then
			local char = LP.Character
			if char then for _, o in ipairs(char:GetDescendants()) do if isEffect(o) then suppressEffect(o) end end end
			local fx = WS:FindFirstChild("Effects")
			if fx then for _, o in ipairs(fx:GetDescendants()) do if isEffect(o) then suppressEffect(o) end end end
		end
	end
end

local ESPGui = ParentGui:FindFirstChild("GiathicESP_Gui")
if ESPGui then ESPGui:Destroy() end
ESPGui = Instance.new("Folder")
ESPGui.Name = "GiathicESP_Gui"
ESPGui:SetAttribute("GiathicESP", true)
ESPGui.Parent = ParentGui

local ESPWorld = WS:FindFirstChild("GiathicESP_World")
if ESPWorld then ESPWorld:Destroy() end
ESPWorld = Instance.new("Folder")
ESPWorld.Name = "GiathicESP_World"
ESPWorld:SetAttribute("GiathicESP", true)
ESPWorld.Parent = WS

local function destroyEntry(obj)
	local data = ESPCache[obj]
	if not data then return end
	for _, it in ipairs(data.items) do pcall(function() it:Destroy() end) end
	ESPCache[obj] = nil
end

local function clearESPKind(kind)
	for obj, data in pairs(ESPCache) do
		if data.kind == kind then destroyEntry(obj) end
	end
end

local function clearESPAll()
	for obj in pairs(ESPCache) do destroyEntry(obj) end
end

local function makeHighlight(adornee, color, fill)
	local hl = Instance.new("Highlight")
	hl:SetAttribute("GiathicESP", true)
	hl.Adornee = adornee
	hl.FillColor = color
	hl.OutlineColor = color
	hl.FillTransparency = fill
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = ESPWorld
	return hl
end

local function makeLabel(adornee, color, label, width, height, textSize, offsetY)
	local bill = Instance.new("BillboardGui")
	bill:SetAttribute("GiathicESP", true)
	bill.Adornee = adornee
	bill.Size = UDim2.fromOffset(width, height)
	bill.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	bill.AlwaysOnTop = true
	bill.MaxDistance = math.huge
	bill.Parent = ESPGui

	local txt = Instance.new("TextLabel")
	txt:SetAttribute("GiathicESP", true)
	txt.Size = UDim2.fromScale(1, 1)
	txt.BackgroundTransparency = 1
	txt.Text = label
	txt.TextColor3 = color
	txt.TextStrokeColor3 = Color3.new(0, 0, 0)
	txt.TextStrokeTransparency = 0.15
	txt.Font = Enum.Font.GothamBlack
	txt.TextSize = textSize
	txt.Parent = bill

	return bill, txt
end

local function addPlayerESP(part, name)
	if ESPCache[part] then return end
	local color = Color3.fromRGB(255, 86, 96)
	local hl = makeHighlight(part, color, 0.6)
	local bill, txt = makeLabel(part, color, name, 320, 58, 18, 4.5)
	ESPCache[part] = { items = { hl, bill }, text = txt, kind = "player", label = name }
end

local function addIslandLabel(anchor, name)
	if ESPCache[anchor] then return end
	local color = Color3.fromRGB(196, 150, 255)
	local bill, txt = makeLabel(anchor, color, name, 340, 52, 17, 60)
	ESPCache[anchor] = { items = { bill }, text = txt, kind = "island", label = name }
end

local function addIslandHighlight(model)
	if ESPCache[model] then return end
	local hl = makeHighlight(model, Color3.fromRGB(160, 90, 255), 0.7)
	ESPCache[model] = { items = { hl }, kind = "islandHL" }
end

local function refreshPlayerESP()
	if not ESPPlayers then return end
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and p.Character then
			local hrp = p.Character:FindFirstChild("HumanoidRootPart")
			if hrp then addPlayerESP(hrp, p.Name) end
		end
	end
end

local function findPath(root, path)
	local node = root
	for _, name in ipairs(path) do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local function plain(name)
	return (string.lower(name):gsub("[^%a%d]", ""))
end

local function posOf(obj)
	if obj:IsA("Model") then return obj:GetPivot().Position end
	return obj.Position
end

local function findIslandMarker(key)
	local roots = {}
	local locations = findPath(WS, ESPConfig.LocationsPath)
	if locations then roots[#roots + 1] = locations end
	local map = WS:FindFirstChild(ESPConfig.MapFolder)
	if map then roots[#roots + 1] = map end
	for _, root in ipairs(roots) do
		for _, c in ipairs(root:GetChildren()) do
			if (c:IsA("BasePart") or c:IsA("Model")) and string.find(plain(c.Name), key, 1, true) then
				return posOf(c)
			end
		end
	end
	return nil
end

local function markerRadius(part)
	local size = part.Size
	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	if mesh then size = size * mesh.Scale end
	return math.clamp(math.max(size.X, size.Z) / 2, ESPConfig.OnIslandMin, ESPConfig.OnIslandMax)
end

local function currentMarker(markers, me)
	local best, bestD = nil, math.huge
	for _, m in ipairs(markers) do
		local delta = me - m.Position
		local flat = Vector2.new(delta.X, delta.Z).Magnitude
		if flat <= markerRadius(m) and math.abs(delta.Y) <= ESPConfig.OnIslandHeight and delta.Magnitude < bestD then
			best, bestD = m, delta.Magnitude
		end
	end
	return best
end

local function insideModel(model, pos)
	local cf, size
	if model:IsA("Model") then cf, size = model:GetBoundingBox() else cf, size = model.CFrame, model.Size end
	local p = cf:PointToObjectSpace(pos)
	return math.abs(p.X) <= size.X / 2 and math.abs(p.Z) <= size.Z / 2 and math.abs(p.Y) <= size.Y / 2 + 300
end

local function collectIslandModels(folder, out, depth)
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") or child:IsA("BasePart") then
			out[#out + 1] = child
		elseif child:IsA("Folder") and depth < 2 then
			collectIslandModels(child, out, depth + 1)
		end
	end
end

local function refreshIslandESP()
	if not ESPIslands then return end

	local char = LP.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local me = root and root.Position

	local models = {}
	local map = WS:FindFirstChild(ESPConfig.MapFolder)
	if map then collectIslandModels(map, models, 0) end

	local count = 0
	for _, data in pairs(ESPCache) do
		if data.kind == "islandHL" then count += 1 end
	end
	for _, m in ipairs(models) do
		if not ESPConfig.IgnoreNames[m.Name] then
			if me and insideModel(m, me) then
				if ESPCache[m] then destroyEntry(m); count -= 1 end
			elseif not ESPCache[m] and count < ESPConfig.MaxIslandHighlights then
				addIslandHighlight(m)
				count += 1
			end
		end
	end

	local markers = {}
	local locations = findPath(WS, ESPConfig.LocationsPath)
	if locations then
		for _, loc in ipairs(locations:GetChildren()) do
			if loc:IsA("BasePart") and not ESPConfig.IgnoreNames[loc.Name] then
				markers[#markers + 1] = loc
			end
		end
	end
	if #markers > 0 then
		local here = me and currentMarker(markers, me)
		for _, loc in ipairs(markers) do
			if loc == here then destroyEntry(loc) else addIslandLabel(loc, loc.Name) end
		end
	else
		for _, m in ipairs(models) do
			if m:IsA("Model") and not ESPConfig.IgnoreNames[m.Name] then
				local part = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
				if part then
					if me and insideModel(m, me) then destroyEntry(part) else addIslandLabel(part, m.Name) end
				end
			end
		end
	end
end

local PortalMarks = {}
do
	if type(isfile) == "function" and type(readfile) == "function" and isfile(ESPConfig.PortalFile) then
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(ESPConfig.PortalFile)) end)
		if ok and type(data) == "table" then PortalMarks = data end
	end
end
local PortalFound = 0

local function savePortalMarks()
	if type(writefile) == "function" then
		pcall(function() writefile(ESPConfig.PortalFile, HttpService:JSONEncode(PortalMarks)) end)
	end
end

local function addPortal(obj, name, highlight)
	if ESPCache[obj] then return end
	local color = Color3.fromRGB(80, 230, 255)
	local bill, txt = makeLabel(obj, color, name, 260, 46, 15, 6)
	local items = { bill }
	if highlight then items[2] = makeHighlight(obj, color, 0.4) end
	ESPCache[obj] = { items = items, text = txt, kind = "portal", label = name }
end

local function refreshPortalESP()
	if not ESPPortals then return end

	for i, mark in ipairs(PortalMarks[tostring(game.PlaceId)] or {}) do
		local key = "GiathicMark" .. i
		local part = ESPWorld:FindFirstChild(key)
		if not part then
			part = Instance.new("Part")
			part:SetAttribute("GiathicESP", true)
			part.Name = key
			part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
			part.Transparency = 1
			part.Size = Vector3.one
			part.Position = Vector3.new(mark[1], mark[2], mark[3])
			part.Parent = ESPWorld
		end
		addPortal(part, "Portal " .. i, false)
	end

	local center
	for _, key in ipairs(ESPConfig.CastleNames) do
		center = findIslandMarker(key)
		if center then break end
	end
	local map = WS:FindFirstChild(ESPConfig.MapFolder)
	if not center or not map then return end
	local matched = {}
	PortalFound = 0
	for _, d in ipairs(map:GetDescendants()) do
		if (d:IsA("BasePart") or d:IsA("Model")) and (posOf(d) - center).Magnitude <= ESPConfig.PortalScanRadius then
			local n = plain(d.Name)
			for _, word in ipairs(ESPConfig.PortalKeywords) do
				if string.find(n, word, 1, true) then
					local parent = d.Parent
					while parent and parent ~= map and not matched[parent] do parent = parent.Parent end
					if parent == map then
						matched[d] = true
						if PortalFound < 30 then
							PortalFound += 1
							addPortal(d, d.Name, true)
						end
					end
					break
				end
			end
		end
	end
end

local function markPortalHere()
	local char = LP.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return false end
	local key = tostring(game.PlaceId)
	PortalMarks[key] = PortalMarks[key] or {}
	local p = root.Position
	table.insert(PortalMarks[key], { p.X, p.Y, p.Z })
	savePortalMarks()
	refreshPortalESP()
	return true
end

local function clearPortalMarks()
	PortalMarks[tostring(game.PlaceId)] = nil
	savePortalMarks()
	clearESPKind("portal")
	for _, c in ipairs(ESPWorld:GetChildren()) do
		if c:IsA("BasePart") then c:Destroy() end
	end
	refreshPortalESP()
end

local function updateESPDistances()
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	for obj, data in pairs(ESPCache) do
		if not obj:IsDescendantOf(WS) then
			destroyEntry(obj)
		elseif hrp and data.text then
			local d = (posOf(obj) - hrp.Position).Magnitude
			if d == d and d < 1e7 then
				data.text.Text = string.format("%s\n[ %.0fm ]", data.label, d)
			end
		end
	end
end

local function startESPThread()
	if ESPThread then return end
	ESPThread = task.spawn(function()
		local nextIsland, nextPortal = 0, 0
		while Alive do
			task.wait(0.3)
			if ESPPlayers then refreshPlayerESP() end
			if ESPIslands and os.clock() >= nextIsland then
				nextIsland = os.clock() + 1
				refreshIslandESP()
			end
			if ESPPortals and os.clock() >= nextPortal then
				nextPortal = os.clock() + 5
				refreshPortalESP()
			end
			updateESPDistances()
		end
	end)
end

local function setPlayerESP(on)
	ESPPlayers = on
	if not on then clearESPKind("player") else refreshPlayerESP(); updateESPDistances() end
	startESPThread()
end

local function setIslandESP(on)
	ESPIslands = on
	if not on then
		clearESPKind("island"); clearESPKind("islandHL")
	else
		refreshIslandESP(); updateESPDistances()
	end
	startESPThread()
end

local function setPortalESP(on)
	ESPPortals = on
	if not on then clearESPKind("portal") else refreshPortalESP(); updateESPDistances() end
	startESPThread()
end

local FarmConfig = {
	Bones = { "Reborn Skeleton", "Living Zombie", "Demonic Soul", "Posessed Mummy" },
	BoneIsland = "hauntedcastle",
	BoneSea = 3,
	EnemyFolder = "Enemies",
	SpawnPath = { "_WorldOrigin", "EnemySpawns" },
	QuestFrame = { "Main", "Quest" },
	QuestTitle = { "Container", "QuestTitle", "Title" },
	CommFName = "CommF_",
	StartQuestArg = "StartQuest",
	AbandonQuestArg = "AbandonQuest",
	QuestModule = "Quests",
	GuideModule = "GuideModule",
	SkipQuests = { CitizenQuest = true },
	MeleeToolTip = "Melee",
	TravelSpeed = 270,
	AttackInterval = 0.15,
	NetPath = { "Modules", "Net" },
	RegisterAttack = "RE/RegisterAttack",
	RegisterHit = "RE/RegisterHit",
	AttackArg = 0.1,
	ReachMargin = 8,
	ManualReach = 30,
	MaxTargets = 10,
	SideOffset = 3,
	SwitchInterval = 0.4,
}

local Aim = { On = false, Radius = 150, MaxDistance = 1500, Target = nil, Focused = true, CenterCast = true }
local Farm = { Mode = nil, HoverHeight = 12, Goal = nil, Target = nil, Quest = nil, Status = "" }
local MoveCfg = { Speed = 16, Jump = 50, Enabled = false }
local AutoSkill = { V3 = false, V4 = false, LastV3 = 0, LastV4 = 0, LastV3Try = 0, LastV4Try = 0 }

do
	local old = ParentGui:FindFirstChild("GiathicHub_FOV")
	if old then old:Destroy() end
	Aim.Gui = Instance.new("ScreenGui")
	Aim.Gui.Name = "GiathicHub_FOV"
	Aim.Gui.IgnoreGuiInset = true
	Aim.Gui.ResetOnSpawn = false
	Aim.Gui.DisplayOrder = 998
	Aim.Gui.Enabled = false
	Aim.Gui.Parent = ParentGui

	local circle = Instance.new("Frame")
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromOffset(Aim.Radius * 2, Aim.Radius * 2)
	circle.BackgroundTransparency = 1
	circle.Parent = Aim.Gui
	local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(1, 0); corner.Parent = circle
	local stroke = Instance.new("UIStroke"); stroke.Color = C_BORDER; stroke.Thickness = 1.5; stroke.Parent = circle
	Aim.Circle, Aim.Stroke = circle, stroke

	local function check(p)
		if not p or p == LP or p.Parent ~= Players then return nil end
		if LP.Team and p.Team == LP.Team and LP.Team.Name == "Marines" then return nil end
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hum or not hrp or hum.Health <= 0 or char:FindFirstChildOfClass("ForceField") then return nil end
		local cam = WS.CurrentCamera
		if not cam then return nil end
		local myChar = LP.Character
		local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHrp then return nil end
		local dist3d = (hrp.Position - myHrp.Position).Magnitude
		if dist3d > Aim.MaxDistance then return nil end
		local v = cam:WorldToViewportPoint(hrp.Position)
		if v.Z <= 0 then return nil end
		local px = (Vector2.new(v.X, v.Y) - cam.ViewportSize / 2).Magnitude
		if px > Aim.Radius then return nil end
		return hrp, dist3d, px
	end

	local function pickTarget()
		local bestP, bestPart, bestDist = nil, nil, math.huge
		local curPart, curDist = nil, math.huge
		if Aim.Target then
			local ok, hrp, d3 = pcall(check, Aim.Target)
			if ok and hrp then curPart, curDist = hrp, d3 end
		end
		for _, p in ipairs(Players:GetPlayers()) do
			local ok, hrp, d3 = pcall(check, p)
			if ok and hrp and d3 < bestDist then
				bestP, bestPart, bestDist = p, hrp, d3
			end
		end
		if not bestP then
			Aim.Target = nil
			return nil, nil
		end
		if not curPart or bestDist < curDist - 0.5 then
			Aim.Target = bestP
			return bestPart, bestDist
		end
		return curPart, curDist
	end

	local function step()
		if not Aim.On or not Aim.Focused or not WS.CurrentCamera then return end
		local part = pickTarget()
		Aim.Stroke.Color = part and C_DANGER or C_BORDER
		if part then
			local cam = WS.CurrentCamera
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, part.Position)
		end
	end

	local function centerCast()
		if not Aim.CenterCast then return end
		local cam = WS.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local cx, cy = vp.X * 0.5, vp.Y * 0.5
		if Aim.Target and Aim.Target.Character then
			local hrp = Aim.Target.Character:FindFirstChild("HumanoidRootPart")
			if hrp then
				local v = cam:WorldToViewportPoint(hrp.Position)
				if v.Z > 0 then cx, cy = v.X, v.Y end
			end
		end
		local char = LP.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		if tool then pcall(function() tool:Activate() end) end
		if VirtualInputManager then
			pcall(function()
				VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
				task.wait(0.03)
				VirtualInputManager:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
			end)
		end
	end
	Aim.centerCast = centerCast

	function Aim.set(on)
		Aim.On = on == true
		Aim.Target = nil
		Aim.Gui.Enabled = Aim.On
		pcall(function() RunService:UnbindFromRenderStep("GiathicAim") end)
		if Aim.On then
			RunService:BindToRenderStep("GiathicAim", Enum.RenderPriority.Camera.Value + 1, step)
		end
	end

	function Aim.setRadius(r)
		Aim.Radius = math.clamp(math.floor(tonumber(r) or 150), 40, 500)
		Aim.Circle.Size = UDim2.fromOffset(Aim.Radius * 2, Aim.Radius * 2)
	end

	table.insert(Conns, UIS.WindowFocused:Connect(function() Aim.Focused = true end))
	table.insert(Conns, UIS.WindowFocusReleased:Connect(function() Aim.Focused = false; Aim.Target = nil end))

	table.insert(Conns, UIS.InputBegan:Connect(function(input, gp)
		if gp then return end
		if not Aim.On or not Aim.CenterCast then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			centerCast()
		end
	end))
end

do
	local function applyMove()
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if MoveCfg.Enabled then
			pcall(function() hum.WalkSpeed = MoveCfg.Speed end)
			pcall(function()
				if hum.UseJumpPower then
					hum.JumpPower = MoveCfg.Jump
				else
					hum.JumpHeight = MoveCfg.Jump
				end
			end)
		end
	end
	function MoveCfg.apply() applyMove() end
	function MoveCfg.set(on)
		MoveCfg.Enabled = on == true
		local char = LP.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if MoveCfg.Enabled then
				applyMove()
			else
				pcall(function() hum.WalkSpeed = 16 end)
				pcall(function()
					if hum.UseJumpPower then hum.JumpPower = 50 else hum.JumpHeight = 7.2 end
				end)
			end
		end
	end
	table.insert(Conns, LP.CharacterAdded:Connect(function()
		task.wait(0.3)
		if MoveCfg.Enabled then applyMove() end
	end))
	table.insert(Tasks, task.spawn(function()
		while Alive do
			task.wait(0.5)
			if MoveCfg.Enabled then applyMove() end
		end
	end))
end

do
	local function pressKey(keyCode)
		if not VirtualInputManager then return false end
		local ok = pcall(function()
			VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
			task.wait(0.06)
			VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
		end)
		return ok
	end

	local function findV3Ready()
		local pg = LP:FindFirstChild("PlayerGui")
		if not pg then return nil end
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextButton") or d:IsA("ImageButton") then
				local n = string.lower(d.Name)
				if string.find(n, "awaken", 1, true) or string.find(n, "v3", 1, true) or string.find(n, "race", 1, true) then
					if d.Visible and d.Active then
						local cd = d:GetAttribute("Cooldown") or d:GetAttribute("cooldown")
						if cd == nil or tonumber(cd) == 0 then return true end
					end
				end
			end
		end
		return nil
	end

	local function findV4Ready()
		local pg = LP:FindFirstChild("PlayerGui")
		if not pg then return nil end
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("ImageButton") or d:IsA("Frame") then
				local n = string.lower(d.Name)
				if string.find(n, "v4", 1, true) or string.find(n, "awaken", 1, true) or string.find(n, "charge", 1, true) or string.find(n, "energy", 1, true) then
					local val = d:GetAttribute("Value") or d:GetAttribute("Energy") or d:GetAttribute("Charge") or d:GetAttribute("Percent")
					if tonumber(val) and tonumber(val) >= 100 then return true end
				end
			end
		end
		return nil
	end

	table.insert(Tasks, task.spawn(function()
		while Alive do
			task.wait(0.2)
			local now = os.clock()
			if AutoSkill.V3 then
				local ready = findV3Ready()
				if ready == true then
					if now - AutoSkill.LastV3 >= 1 then
						if pressKey(Enum.KeyCode.T) then AutoSkill.LastV3 = now end
					end
				elseif ready == nil then
					if now - AutoSkill.LastV3 >= 1.5 then
						if pressKey(Enum.KeyCode.T) then AutoSkill.LastV3 = now end
					end
				end
			end
			if AutoSkill.V4 then
				local ready = findV4Ready()
				if ready == true then
					if now - AutoSkill.LastV4 >= 1 then
						if pressKey(Enum.KeyCode.V) then AutoSkill.LastV4 = now end
					end
				elseif ready == nil then
					if now - AutoSkill.LastV4 >= 1.5 then
						if pressKey(Enum.KeyCode.V) then AutoSkill.LastV4 = now end
					end
				end
			end
		end
	end))
end

do
	local function clean(name)
		name = string.lower(name):gsub("%b[]", "")
		return (name:gsub("^%s+", ""):gsub("%s+$", ""))
	end

	local function parseQuest(text)
		local t = string.lower(text or "")
		local name = t:match("defeat%s+(.-)%s*%(") or t:match("defeat%s+(.+)$")
		if not name then return nil end
		name = name:gsub("^%d+%s+", ""):gsub("^the%s+", "")
		return name
	end

	local function sameMob(wanted, mob)
		mob = mob:gsub("^the%s+", "")
		return wanted == mob or wanted == mob .. "s" or wanted == mob .. "es"
			or (mob:sub(-1) == "y" and wanted == mob:sub(1, -2) .. "ies")
	end

	local function isBoneMob(name)
		for _, b in ipairs(FarmConfig.Bones) do
			if name == string.lower(b) then return true end
		end
		return false
	end

	local function myParts()
		local char = LP.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return nil end
		return char, hrp, hum
	end

	local function mobRoot(m)
		local hum = m:FindFirstChildOfClass("Humanoid")
		local root = m:FindFirstChild("HumanoidRootPart")
		if hum and root and hum.Health > 0 then return root end
		return nil
	end

	local function findMob(from, accept)
		local folder = WS:FindFirstChild(FarmConfig.EnemyFolder)
		if not folder then return nil end
		if Farm.Target and Farm.Target.Parent == folder and mobRoot(Farm.Target) and accept(clean(Farm.Target.Name)) then
			return Farm.Target
		end
		local best, bestD = nil, math.huge
		for _, m in ipairs(folder:GetChildren()) do
			local root = mobRoot(m)
			if root and accept(clean(m.Name)) then
				local d = (root.Position - from).Magnitude
				if d < bestD then best, bestD = m, d end
			end
		end
		return best
	end

	local spawnIndex, spawnSince = 1, 0
	local function spawnPoint(from, accept)
		local node = WS
		for _, n in ipairs(FarmConfig.SpawnPath) do node = node and node:FindFirstChild(n) end
		if not node then return nil end
		local list = {}
		for _, s in ipairs(node:GetChildren()) do
			if s:IsA("BasePart") and accept(clean(s.Name)) then list[#list + 1] = s end
		end
		if #list == 0 then return nil end
		if spawnIndex > #list then spawnIndex = 1 end
		local goal = list[spawnIndex].Position + Vector3.new(0, Farm.HoverHeight, 0)
		if (goal - from).Magnitude < 10 then
			if spawnSince == 0 then spawnSince = os.clock() end
			if os.clock() - spawnSince > 2 then spawnIndex += 1; spawnSince = 0 end
		end
		return goal
	end

	local function questTitle()
		local node = LP:FindFirstChild("PlayerGui")
		for _, n in ipairs(FarmConfig.QuestFrame) do node = node and node:FindFirstChild(n) end
		if not node then return nil, "missing" end
		if not node.Visible then return nil, "none" end
		for _, n in ipairs(FarmConfig.QuestTitle) do node = node and node:FindFirstChild(n) end
		if not node then return nil, "missing" end
		return node.Text
	end

	local function meleeTool(char, hum)
		for _, holder in ipairs({ char, LP:FindFirstChild("Backpack") }) do
			for _, t in ipairs(holder:GetChildren()) do
				if t:IsA("Tool") and t.ToolTip == FarmConfig.MeleeToolTip then
					if t.Parent ~= char then hum:EquipTool(t) end
					return t
				end
			end
		end
		return nil
	end

	local function netRemotes()
		local net = ReplicatedStorage
		for _, n in ipairs(FarmConfig.NetPath) do net = net and net:FindFirstChild(n) end
		if not net then return nil end
		local attack = net:FindFirstChild(FarmConfig.RegisterAttack)
		local hitRemote = net:FindFirstChild(FarmConfig.RegisterHit)
		if attack and hitRemote then return attack, hitRemote end
		return nil
	end

	local function targetsInReach(from, reach)
		local folder = WS:FindFirstChild(FarmConfig.EnemyFolder)
		local found = {}
		if not folder then return found end
		for _, m in ipairs(folder:GetChildren()) do
			local root = mobRoot(m)
			if root and not Players:GetPlayerFromCharacter(m) then
				local d = (root.Position - from).Magnitude
				if d <= reach then
					found[#found + 1] = { d = d, model = m, part = m:FindFirstChild("Head") or root }
				end
			end
		end
		table.sort(found, function(a, b) return a.d < b.d end)
		return found
	end

	local watch = { model = nil, health = 0, since = 0 }
	local function watchDamage(model)
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if watch.model ~= model or hum.Health < watch.health then
			watch.model, watch.health, watch.since = model, hum.Health, os.clock()
			Farm.Warning = nil
		elseif os.clock() - watch.since > 4 then
			Farm.Warning = "Server không nhận đòn / hits not accepted"
		end
	end

	local function swing()
		if not (Farm.Mode or Flying) then return end
		local char, hrp, hum = myParts()
		if not char then return end
		if Farm.Mode then meleeTool(char, hum) end
		local tool = char:FindFirstChildOfClass("Tool")
		if not tool or tool.ToolTip ~= FarmConfig.MeleeToolTip then
			Farm.Warning = Farm.Mode and "Không tìm thấy vũ khí Melee / no Melee tool" or nil
			return
		end
		local reach = (Farm.Mode and Farm.HoverHeight or FarmConfig.ManualReach) + FarmConfig.ReachMargin
		local found = targetsInReach(hrp.Position, reach)
		if #found == 0 then return end
		local attack, hitRemote = netRemotes()
		if not attack then
			Farm.Warning = "Không thấy remote đánh / hit remotes not found"
			return
		end
		local list = {}
		for i = 1, math.min(#found, FarmConfig.MaxTargets) do
			list[i] = { found[i].model, found[i].part }
		end
		attack:FireServer(FarmConfig.AttackArg)
		hitRemote:FireServer(list[1][2], list)
		watchDamage(found[1].model)
	end

	table.insert(Tasks, task.spawn(function()
		while Alive do
			task.wait(FarmConfig.AttackInterval)
			local ok, err = pcall(swing)
			if not ok then Farm.Warning = "Lỗi đánh / attack error: " .. tostring(err) end
		end
	end))

	local function reaccept(hrp)
		local q = Farm.Quest
		if not q then
			Farm.Goal = nil
			Farm.Status = "Hãy nhận nhiệm vụ 1 lần / accept a quest once"
			return
		end
		Farm.Goal = q.pos
		Farm.Status = "Nhận lại nhiệm vụ / re-taking quest"
		if (hrp.Position - q.pos).Magnitude < 8 and os.clock() - (q.tried or 0) > 3 then
			q.tried = os.clock()
			local comm = findCommF()
			if comm then pcall(function() comm:InvokeServer(table.unpack(q.args, 1, q.args.n)) end) end
		end
	end

	local function npcPosition(key, info)
		local p = info.Position
		if typeof(p) == "Vector3" then return p end
		if typeof(p) == "CFrame" then return p.Position end
		if typeof(key) == "Instance" then
			if key:IsA("Model") then return key:GetPivot().Position end
			if key:IsA("BasePart") then return key.Position end
		end
		return nil
	end

	local function chooseQuest(level, quests, npcs, team, spawnOf, allow)
		local givers = {}
		for key, info in pairs(npcs) do
			local pos = npcPosition(key, info)
			if pos and type(info.Levels) == "table" then
				for _, req in pairs(info.Levels) do
					givers[req] = givers[req] or {}
					table.insert(givers[req], pos)
				end
			end
		end
		local best
		for questName, list in pairs(quests) do
			if not FarmConfig.SkipQuests[questName] and type(list) == "table" then
				for index, q in pairs(list) do
					if type(q) == "table" and q.LevelReq and q.LevelReq <= level and givers[q.LevelReq] and type(q.Task) == "table" then
						local mob, count = next(q.Task)
						if mob and type(count) == "number" and count > 1 and (not allow or allow(clean(mob))) then
							local pref = (string.find(string.lower(questName), "marine", 1, true) ~= nil) == (team == "Marines")
							local c = { quest = questName, index = index, req = q.LevelReq, mob = clean(mob), pref = pref and 1 or 0 }
							if not best or c.req > best.req
								or (c.req == best.req and (c.pref > best.pref or (c.pref == best.pref and c.quest < best.quest))) then
								best = c
							end
						end
					end
				end
			end
		end
		if not best then return nil end
		local list = givers[best.req]
		best.pos = list[1]
		local spawn = spawnOf and spawnOf(best.mob)
		if spawn then
			for _, pos in ipairs(list) do
				if (pos - spawn).Magnitude < (best.pos - spawn).Magnitude then best.pos = pos end
			end
		end
		return best
	end

	local function mobSpawn(mob)
		local node = WS
		for _, n in ipairs(FarmConfig.SpawnPath) do node = node and node:FindFirstChild(n) end
		if not node then return nil end
		for _, s in ipairs(node:GetChildren()) do
			if s:IsA("BasePart") and clean(s.Name) == mob then return s.Position end
		end
		return nil
	end

	local questData, pickCache, pickKey = nil, nil, nil
	local function currentPick(allow)
		local data = LP:FindFirstChild("Data")
		local level = data and data:FindFirstChild("Level")
		if not level then return nil end
		if not questData then
			local ok, quests, guide = pcall(function()
				return require(ReplicatedStorage:FindFirstChild(FarmConfig.QuestModule)),
					require(ReplicatedStorage:FindFirstChild(FarmConfig.GuideModule))
			end)
			if not ok or type(quests) ~= "table" or type(guide) ~= "table" or not (guide.Data and guide.Data.NPCList) then
				return nil
			end
			questData = { quests = quests, npcs = guide.Data.NPCList }
		end
		local team = LP.Team and LP.Team.Name or ""
		local key = level.Value .. team .. (allow and "|bones" or "")
		if key ~= pickKey then
			pickCache = chooseQuest(level.Value, questData.quests, questData.npcs, team, mobSpawn, allow)
			pickKey = pickCache and key or nil
		end
		return pickCache
	end

	local lastTake, takeTries = 0, 0
	local function takeQuest(hrp, pick)
		Farm.Goal = pick.pos + Vector3.new(0, 3, 0)
		Farm.Target, Farm.Look = nil, nil
		Farm.Status = "Đến NPC nhận nv / going to giver: " .. pick.quest
		if (hrp.Position - Farm.Goal).Magnitude > 8 or os.clock() - lastTake < 2 then return end
		lastTake = os.clock()
		takeTries += 1
		local comm = findCommF()
		if comm then comm:InvokeServer(FarmConfig.StartQuestArg, pick.quest, pick.index) end
		if takeTries > 3 then Farm.Status = "Không nhận được nv / quest refused: " .. pick.quest end
	end

	local function dropStale(wanted, pick)
		if Farm.Abandoned or not pick or not wanted or sameMob(wanted, pick.mob) then return false end
		Farm.Abandoned = true
		local comm = findCommF()
		if comm then comm:InvokeServer(FarmConfig.AbandonQuestArg) end
		return true
	end

	local DIRECTIONS = { Vector3.new(0, 0, -1), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(-1, 0, 0) }
	local function engage(mob)
		Farm.Target = mob
		local base = mobRoot(mob).Position
		local dir = DIRECTIONS[math.floor(os.clock() / FarmConfig.SwitchInterval) % #DIRECTIONS + 1]
		Farm.Goal = base + Vector3.new(0, Farm.HoverHeight, 0) + dir * FarmConfig.SideOffset
		Farm.Look = base
		Farm.Status = "Đang đánh / attacking: " .. mob.Name
	end

	local function think()
		local char, hrp = myParts()
		if not char then Farm.Goal = nil; Farm.Status = "Chờ hồi sinh / waiting for respawn"; return end
		local accept
		if Farm.Mode == "nearest" then
			accept = function() return true end
		elseif Farm.Mode == "bones" then
			if CurrentSea and CurrentSea ~= FarmConfig.BoneSea then
				Farm.Goal = nil; Farm.Status = "Farm bones cần Sea 3 / needs Sea 3"; return
			end
			local pick = currentPick(isBoneMob)
			local title, why = questTitle()
			if pick and not title and why == "none" then
				takeQuest(hrp, pick)
				return
			end
			accept = isBoneMob
			if title then
				takeTries = 0
				local wanted = parseQuest(title)
				local boneQuest
				for _, b in ipairs(FarmConfig.Bones) do
					if wanted and sameMob(wanted, string.lower(b)) then boneQuest = string.lower(b) end
				end
				if boneQuest then
					accept = function(name) return name == boneQuest end
				elseif dropStale(wanted, pick) then
					return
				end
			end
		else
			local pick = currentPick()
			local title, why = questTitle()
			if not title then
				if why ~= "none" then
					Farm.Goal = nil; Farm.Status = "Không đọc được bảng nhiệm vụ / quest GUI not found"
				elseif pick then
					takeQuest(hrp, pick)
				else
					reaccept(hrp)
				end
				return
			end
			takeTries = 0
			local wanted = parseQuest(title)
			if dropStale(wanted, pick) then return end
			wanted = wanted or (pick and pick.mob)
			if not wanted then Farm.Goal = nil; Farm.Status = "Không hiểu nhiệm vụ: " .. title; return end
			accept = function(name) return sameMob(wanted, name) end
		end

		local mob = findMob(hrp.Position, accept)
		if mob then engage(mob); return end
		Farm.Target, Farm.Look = nil, nil
		Farm.Goal = Farm.Mode ~= "nearest" and spawnPoint(hrp.Position, accept) or nil
		if not Farm.Goal and Farm.Mode == "bones" then
			local marker = findIslandMarker(FarmConfig.BoneIsland)
			if marker then Farm.Goal = marker + Vector3.new(0, 60, 0) end
		end
		Farm.Status = Farm.Goal and "Đang bay tới bãi quái / flying to spawn" or "Không thấy quái / no mob found"
	end

	function Farm.set(mode)
		Farm.Mode, Farm.Goal, Farm.Target = mode, nil, nil
		Farm.Look, Farm.Warning = nil, nil
		Farm.Abandoned, takeTries = false, 0
		Farm.Status = mode and "..." or ""
		if Farm.StatusLabel then Farm.StatusLabel.Text = Farm.Status end
		if mode then stopFly() end
		local _, hrp = myParts()
		if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
	end

	table.insert(Conns, RunService.Heartbeat:Connect(function(dt)
		if not Farm.Mode or not Farm.Goal then return end
		local _, hrp = myParts()
		if not hrp then return end
		local delta = Farm.Goal - hrp.Position
		local step = FarmConfig.TravelSpeed * dt
		local pos = delta.Magnitude <= step and Farm.Goal or hrp.Position + delta.Unit * step
		hrp.AssemblyLinearVelocity = Vector3.zero
		local look = Farm.Look
		local face = look and Vector3.new(look.X - pos.X, 0, look.Z - pos.Z)
		if face and face.Magnitude > 0.1 then
			hrp.CFrame = CFrame.lookAt(pos, pos + face)
		else
			hrp.CFrame = CFrame.new(pos) * hrp.CFrame.Rotation
		end
	end))

	table.insert(Tasks, task.spawn(function()
		while Alive do
			task.wait(0.1)
			if Farm.Mode then
				local ok, err = pcall(think)
				if not ok then Farm.Goal = nil; Farm.Status = "Lỗi / error: " .. tostring(err) end
				if Farm.StatusLabel then Farm.StatusLabel.Text = Farm.Warning or Farm.Status end
			end
		end
	end))

	if type(hookmetamethod) == "function" and type(getnamecallmethod) == "function" then
		local env = type(getgenv) == "function" and getgenv() or _G
		if not env.GiathicQuestHook then
			local store = {}
			local commName, startArg = FarmConfig.CommFName, FarmConfig.StartQuestArg
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
				if store.capture and getnamecallmethod() == "InvokeServer" and (...) == startArg and self.Name == commName then
					task.defer(store.capture, table.pack(...))
				end
				return oldNamecall(self, ...)
			end)
			env.GiathicQuestHook = store
		end
		Farm.Hook = env.GiathicQuestHook
		Farm.Hook.capture = function(args)
			local _, hrp = myParts()
			if hrp then Farm.Quest = { args = args, pos = hrp.Position } end
		end
	end
end

local function buildConfig()
	return {
		version = CONFIG_VERSION,
		hwid = HWID,
		lagLevel = Level, fly = Flying, flySpeed = FlySpeed,
		noclip = Noclip, autoAttack = AutoAttack, noAttackFX = NoAttackFX,
		attackCooldown = AttackCooldown,
		espPlayers = ESPPlayers, espIslands = ESPIslands, espPortals = ESPPortals,
		aimRadius = Aim.Radius, hoverHeight = Farm.HoverHeight,
		moveEnable = MoveCfg.Enabled, moveSpeed = MoveCfg.Speed, moveJump = MoveCfg.Jump,
		autoV3 = AutoSkill.V3, autoV4 = AutoSkill.V4,
		lang = Lang,
	}
end

local function applyConfig(cfg)
	if type(cfg) ~= "table" then return end
	if cfg.hwid and cfg.hwid ~= HWID then
		if cfg.lang == "vi" or cfg.lang == "en" then Lang = cfg.lang end
		return
	end
	FlySpeed = tonumber(cfg.flySpeed) or 80
	if SyncUI.flySpeed then SyncUI.flySpeed(FlySpeed) end
	Noclip = cfg.noclip == true
	if SyncUI.noclip then SyncUI.noclip(Noclip) end
	AutoAttack = cfg.autoAttack == true
	if SyncUI.autoAttack then SyncUI.autoAttack(AutoAttack) end
	NoAttackFX = cfg.noAttackFX == true
	if SyncUI.noAttackFX then SyncUI.noAttackFX(NoAttackFX) end
	AttackCooldown = tonumber(cfg.attackCooldown) or 0.5
	if SyncUI.cd then SyncUI.cd(AttackCooldown) end
	if cfg.espPlayers ~= nil then
		setPlayerESP(cfg.espPlayers == true)
		if SyncUI.espPlayers then SyncUI.espPlayers(ESPPlayers) end
	end
	if cfg.espIslands ~= nil then
		setIslandESP(cfg.espIslands == true)
		if SyncUI.espIslands then SyncUI.espIslands(ESPIslands) end
	end
	if cfg.espPortals ~= nil then
		setPortalESP(cfg.espPortals == true)
		if SyncUI.espPortals then SyncUI.espPortals(ESPPortals) end
	end
	if SyncUI.aimRadius then SyncUI.aimRadius(tonumber(cfg.aimRadius) or 150) end
	if SyncUI.hover then SyncUI.hover(tonumber(cfg.hoverHeight) or 12) end
	if cfg.moveEnable ~= nil then
		MoveCfg.Enabled = cfg.moveEnable == true
		if SyncUI.moveEnable then SyncUI.moveEnable(MoveCfg.Enabled) end
	end
	if tonumber(cfg.moveSpeed) then
		MoveCfg.Speed = tonumber(cfg.moveSpeed)
		if SyncUI.moveSpeed then SyncUI.moveSpeed(MoveCfg.Speed) end
	end
	if tonumber(cfg.moveJump) then
		MoveCfg.Jump = tonumber(cfg.moveJump)
		if SyncUI.moveJump then SyncUI.moveJump(MoveCfg.Jump) end
	end
	if cfg.autoV3 ~= nil then
		AutoSkill.V3 = cfg.autoV3 == true
		if SyncUI.autoV3 then SyncUI.autoV3(AutoSkill.V3) end
	end
	if cfg.autoV4 ~= nil then
		AutoSkill.V4 = cfg.autoV4 == true
		if SyncUI.autoV4 then SyncUI.autoV4(AutoSkill.V4) end
	end
	if cfg.lang == "vi" or cfg.lang == "en" then Lang = cfg.lang end
	if SyncUI.lang then SyncUI.lang(Lang) end
	setFly(cfg.fly == true)
	local lvl = tonumber(cfg.lagLevel) or 0
	if lvl >= 1 and lvl <= 15 then
		if SyncUI.lag then SyncUI.lag(lvl) end
		applyLag(lvl)
	else
		if SyncUI.lag then SyncUI.lag(0) end
		restoreLag()
	end
end

local function saveConfig()
	local data = buildConfig()
	MemoryConfig = data
	if type(writefile) == "function" then
		pcall(writefile, ConfigFile, HttpService:JSONEncode(data))
	end
end

local function loadConfig()
	if type(isfile) == "function" and type(readfile) == "function" and isfile(ConfigFile) then
		local ok, decoded = pcall(function() return HttpService:JSONDecode(readfile(ConfigFile)) end)
		if ok and type(decoded) == "table" then applyConfig(decoded); return end
	end
	if MemoryConfig then applyConfig(MemoryConfig) end
end

table.insert(Conns, LP.CharacterAdded:Connect(function()
	task.wait(0.25)
	if Flying and Alive then setFly(true) end
end))

table.insert(Conns, RunService.RenderStepped:Connect(function()
	if not Flying then return end
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local cam = WS.CurrentCamera
	if not hrp or not hum or not cam or not FlyAlign or not FlyVel then return end
	if hum.Health <= 0 then setFly(false); return end
	local look = cam.CFrame.LookVector
	FlyAlign.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(look.X, 0, look.Z))
	local move = hum.MoveDirection
	local y = 0
	if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then y += 1 end
	if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q) then y -= 1 end
	FlyVel.VectorVelocity = Vector3.new(move.X * FlySpeed, y * FlySpeed * 0.75, move.Z * FlySpeed)
end))

table.insert(Conns, RunService.Stepped:Connect(function()
	if not (Noclip or Farm.Mode) then return end
	local char = LP.Character; if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = false end
	end
end))

table.insert(Tasks, task.spawn(autoAttackLoop))

local function scheduleFlush()
	if Flushing or not (Watching or NoAttackFX) then return end
	Flushing = true
	task.defer(function()
		local batch = table.clone(Queue); table.clear(Queue)
		for i = 1, #batch do
			local o = batch[i]
			if Watching then opt(o, Level) end
			if NoAttackFX and isEffect(o) then suppressEffect(o) end
		end
		Flushing = false
	end)
end

table.insert(Conns, WS.DescendantAdded:Connect(function(o)
	if Watching or (NoAttackFX and isEffect(o)) then
		Queue[#Queue + 1] = o
		scheduleFlush()
	end
end))

table.insert(Conns, LP.AncestryChanged:Connect(function(_, parent)
	if not parent then saveConfig() end
end))

local function mk(cls, props, parent)
	local o = Instance.new(cls)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function tw(o, t, props)
	TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
end

local oldGui = ParentGui:FindFirstChild("GiathicHub_UI")
if oldGui then oldGui:Destroy() end
local Gui = mk("ScreenGui", { Name = "GiathicHub_UI", ResetOnSpawn = false, DisplayOrder = 999 }, ParentGui)

local Outer = mk("Frame", {
	Size = UDim2.fromOffset(586, 400), Position = UDim2.new(0.5, -293, 0.5, -200),
	BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = 0.55, BorderSizePixel = 0, Active = true, Draggable = true,
}, Gui)
mk("UICorner", { CornerRadius = UDim.new(0, 16) }, Outer)
local borderGrad = mk("UIGradient", { Color = ColorSequence.new(C_BORDER, C_ACCENT2), Rotation = 35 }, Outer)
TweenService:Create(borderGrad, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 395 }):Play()

local Main = mk("Frame", {
	Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2),
	BackgroundColor3 = C_BODY, BackgroundTransparency = 0.35, BorderSizePixel = 0,
}, Outer)
mk("UICorner", { CornerRadius = UDim.new(0, 14) }, Main)
mk("UIStroke", { Color = C_BORDER, Thickness = 1, Transparency = 0.35 }, Main)

local Top = mk("Frame", { Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = C_BAR, BackgroundTransparency = 0.25, BorderSizePixel = 0 }, Main)
mk("UICorner", { CornerRadius = UDim.new(0, 14) }, Top)
mk("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BackgroundColor3 = C_BORDER, BackgroundTransparency = 0.75, BorderSizePixel = 0 }, Top)

local Title = mk("TextLabel", {
	Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -140, 1, 0), BackgroundTransparency = 1,
	Text = T("title"), TextColor3 = C_TEXT, Font = Enum.Font.GothamBlack, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
}, Top)
mk("UIGradient", { Color = ColorSequence.new(C_BORDER, C_ACCENT2) }, Title)
Title.TextColor3 = Color3.new(1, 1, 1)
local seaBadge = mk("TextLabel", {
	Position = UDim2.fromOffset(170, 11), Size = UDim2.fromOffset(62, 20), BackgroundColor3 = C_ROW_LITE,
	BackgroundTransparency = 0.3,
	Text = CurrentSea and ("SEA " .. CurrentSea) or "SEA ?", TextColor3 = C_TEXT,
	Font = Enum.Font.GothamBold, TextSize = 11, BorderSizePixel = 0,
}, Top)
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, seaBadge)

local function winBtn(txt, x, col, tr)
	local b = mk("TextButton", {
		Position = UDim2.new(1, x, 0.5, -12), Size = UDim2.fromOffset(28, 24),
		BackgroundColor3 = col or C_ROW_DARK, BackgroundTransparency = tr or 0.25,
		Text = txt, TextColor3 = C_TEXT, Font = Enum.Font.GothamBold, TextSize = 13, BorderSizePixel = 0,
	}, Top)
	mk("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	return b
end
local MinBtn   = winBtn("—", -98)
local ScaleBtn = winBtn("□", -66)
local CloseBtn = winBtn("×", -34, C_DANGER, 0.2)

local Side = mk("Frame", { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(0, 166, 1, -42), BackgroundColor3 = C_BAR, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, Main)
mk("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = C_BORDER, BackgroundTransparency = 0.75, BorderSizePixel = 0 }, Side)

local Content = mk("Frame", { Position = UDim2.fromOffset(166, 42), Size = UDim2.new(1, -166, 1, -42), BackgroundTransparency = 1 }, Main)

local pages, tabBtns, tabBars = {}, {}, {}
local tabTextKeys = {}
local function tabText(key) return "   " .. T(key) end
local function makePage(key, yPos)
	local page = mk("ScrollingFrame", {
		Size = UDim2.new(1, -24, 1, -16), Position = UDim2.fromOffset(12, 10), BackgroundTransparency = 1,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C_BORDER, CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, Content)
	mk("UIListLayout", { Padding = UDim.new(0, 8) }, page)
	pages[key] = page

	local btn = mk("TextButton", {
		Position = UDim2.fromOffset(8, yPos - 24), Size = UDim2.new(1, -16, 0, 34),
		BackgroundColor3 = C_ROW_LITE, BackgroundTransparency = 1,
		Text = tabText(key), TextColor3 = C_MUTED, Font = Enum.Font.GothamBold, TextSize = 20,
		TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0,
	}, Side)
	mk("UICorner", { CornerRadius = UDim.new(0, 7) }, btn)
	local bar = mk("Frame", { Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(3, 22), BackgroundColor3 = C_BORDER, BorderSizePixel = 0, Visible = false }, btn)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	tabBtns[key], tabBars[key] = btn, bar
	tabTextKeys[key] = btn

	btn.MouseButton1Click:Connect(function()
		for k, p in pairs(pages) do
			p.Visible = (k == key)
			tabBtns[k].BackgroundTransparency = (k == key) and 0.45 or 1
			tabBtns[k].TextColor3 = (k == key) and C_TEXT or C_MUTED
			tabBars[k].Visible = (k == key)
		end
	end)
	return page
end

local function section(parent, text)
	mk("TextLabel", { Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = text, TextColor3 = C_TEXT, Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left }, parent)
end

local function makeSwitch(parent, text, default, cb)
	local row = mk("Frame", { Size = UDim2.new(1, -6, 0, 44), BackgroundColor3 = C_ROW_DARK, BackgroundTransparency = 0.05, BorderSizePixel = 0 }, parent)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, row)
	mk("UIStroke", { Color = C_BORDER, Thickness = 1, Transparency = 0.78 }, row)
	local lbl = mk("TextLabel", { Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -84, 1, 0), BackgroundTransparency = 1, Text = text, TextColor3 = C_TEXT, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, row)
	local state = default or false
	local pill = mk("TextButton", { Position = UDim2.new(1, -60, 0.5, -11), Size = UDim2.fromOffset(46, 22), BackgroundColor3 = state and C_BORDER or C_OFF, BackgroundTransparency = 0.15, Text = "", BorderSizePixel = 0 }, row)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, pill)
	local knob = mk("Frame", { Position = state and UDim2.new(1, -20, 0.5, -9) or UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, pill)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local function setVisual(v)
		state = v == true
		tw(pill, 0.16, { BackgroundColor3 = state and C_BORDER or C_OFF })
		tw(knob, 0.16, { Position = state and UDim2.new(1, -20, 0.5, -9) or UDim2.fromOffset(2, 2) })
	end
	pill.MouseButton1Click:Connect(function()
		setVisual(not state)
		if cb then cb(state) end
		saveConfig()
	end)
	return setVisual, lbl
end

local function makeAction(parent, text, cb)
	local b = mk("TextButton", {
		Size = UDim2.new(1, -6, 0, 40), BackgroundColor3 = C_ROW_DARK, BackgroundTransparency = 0.05,
		Text = text, TextColor3 = C_TEXT, Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
	}, parent)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	mk("UIStroke", { Color = C_BORDER, Thickness = 1, Transparency = 0.65 }, b)
	b.MouseEnter:Connect(function() tw(b, 0.12, { BackgroundColor3 = C_ROW_LITE, BackgroundTransparency = 0.18 }) end)
	b.MouseLeave:Connect(function() tw(b, 0.12, { BackgroundColor3 = C_ROW_DARK, BackgroundTransparency = 0.05 }) end)
	b.MouseButton1Click:Connect(function() if cb then cb(b) end end)
	return b
end

local pLag    = makePage("lag", 36)
local pFly    = makePage("fly", 74)
local pCombat = makePage("combat", 112)
local pPvP    = makePage("pvp", 150)
local pFarm   = makePage("farm", 188)
local pESP    = makePage("esp", 226)
local pCfg    = makePage("setting", 264)

section(pLag, T("lag"))
local lagSetters = {}
for i = 1, 15 do
	lagSetters[i] = makeSwitch(pLag, T("lag_fmt", i, LevelDescs[i]), false, function(on)
		if on then
			for j = 1, 15 do if j ~= i then lagSetters[j](false) end end
			applyLag(i)
		elseif Level == i then
			restoreLag()
		end
	end)
end
SyncUI.lag = function(lvl) for j = 1, 15 do lagSetters[j](j == lvl) end end

section(pFly, T("fly"))
SyncUI.fly = makeSwitch(pFly, T("fly_toggle"), false, function(on)
	if on and Farm.Mode then
		Farm.set(nil)
		SyncUI.farm(nil)
	end
	setFly(on)
end)
local spdBtn = makeAction(pFly, T("fly_speed", FlySpeed), function(b)
	FlySpeed = (FlySpeed == 80) and 160 or (FlySpeed == 160 and 300 or 80)
	b.Text = T("fly_speed", FlySpeed)
	saveConfig()
end)
SyncUI.flySpeed = function(spd) spdBtn.Text = T("fly_speed", spd) end
makeAction(pFly, T("stop_fly"), function() stopFly() end)

section(pCombat, T("combat"))
SyncUI.autoAttack = makeSwitch(pCombat, T("auto_attack"), false, function(on) AutoAttack = on end)
SyncUI.noAttackFX = makeSwitch(pCombat, T("no_fx"), false, function(on)
	NoAttackFX = on
	if on then
		local char = LP.Character
		if char then for _, o in ipairs(char:GetDescendants()) do if isEffect(o) then suppressEffect(o) end end end
	end
end)
local cdBtn = makeAction(pCombat, T("cd_btn", AttackCooldown), function(b)
	AttackCooldown = (AttackCooldown == 0.5) and 0.35 or (AttackCooldown == 0.35 and 0.25 or 0.5)
	b.Text = T("cd_btn", AttackCooldown)
	saveConfig()
end)
SyncUI.cd = function(v) cdBtn.Text = T("cd_btn", v) end

local function makeSlider(parent, key, min, max, value, cb)
	local row = mk("Frame", { Size = UDim2.new(1, -6, 0, 52), BackgroundColor3 = C_ROW_DARK, BackgroundTransparency = 0.05, BorderSizePixel = 0 }, parent)
	mk("UICorner", { CornerRadius = UDim.new(0, 10) }, row)
	local lbl = mk("TextLabel", { Position = UDim2.fromOffset(14, 4), Size = UDim2.new(1, -28, 0, 22), BackgroundTransparency = 1, Text = T(key, value), TextColor3 = C_TEXT, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left }, row)
	local bar = mk("TextButton", { Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -28, 0, 10), BackgroundColor3 = C_OFF, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, row)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = mk("Frame", { Size = UDim2.fromScale((value - min) / (max - min), 1), BackgroundColor3 = C_BORDER, BorderSizePixel = 0 }, bar)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local function set(v)
		v = math.clamp(math.floor(v + 0.5), min, max)
		fill.Size = UDim2.fromScale((v - min) / (max - min), 1)
		lbl.Text = T(key, v)
		cb(v)
	end
	local dragging = false
	local function fromX(x) set(min + (max - min) * math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)) end
	local function isPointer(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	bar.InputBegan:Connect(function(input)
		if isPointer(input) then dragging = true; fromX(input.Position.X) end
	end)
	table.insert(Conns, UIS.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromX(input.Position.X)
		end
	end))
	table.insert(Conns, UIS.InputEnded:Connect(function(input)
		if dragging and isPointer(input) then dragging = false; saveConfig() end
	end))
	return set
end

section(pPvP, T("pvp"))
SyncUI.aim = makeSwitch(pPvP, T("aim"), false, function(on) Aim.set(on) end)
SyncUI.aimRadius = makeSlider(pPvP, "aim_radius", 40, 500, Aim.Radius, Aim.setRadius)
SyncUI.moveEnable = makeSwitch(pPvP, T("move_enable"), false, function(on) MoveCfg.set(on) end)
SyncUI.moveSpeed = makeSlider(pPvP, "move_speed", 16, 200, MoveCfg.Speed, function(v)
	MoveCfg.Speed = v
	if MoveCfg.Enabled then MoveCfg.apply() end
	saveConfig()
end)
SyncUI.moveJump = makeSlider(pPvP, "move_jump", 50, 300, MoveCfg.Jump, function(v)
	MoveCfg.Jump = v
	if MoveCfg.Enabled then MoveCfg.apply() end
	saveConfig()
end)
SyncUI.autoV3 = makeSwitch(pPvP, T("auto_v3"), false, function(on) AutoSkill.V3 = on end)
SyncUI.autoV4 = makeSwitch(pPvP, T("auto_v4"), false, function(on) AutoSkill.V4 = on end)

section(pFarm, T("farm"))
do
	local switches = {}
	SyncUI.farm = function(mode)
		for name, set in pairs(switches) do set(name == mode) end
	end
	for _, mode in ipairs({ "level", "nearest", "bones" }) do
		switches[mode] = makeSwitch(pFarm, T("farm_" .. mode), false, function(on)
			Farm.set(on and mode or nil)
			SyncUI.farm(on and mode or nil)
		end)
	end
end
SyncUI.hover = makeSlider(pFarm, "hover", 4, 30, Farm.HoverHeight, function(v) Farm.HoverHeight = v end)
Farm.StatusLabel = mk("TextLabel", { Size = UDim2.new(1, -6, 0, 34), BackgroundTransparency = 1, Text = "", TextWrapped = true, TextColor3 = C_MUTED, Font = Enum.Font.Gotham, TextSize = 12 }, pFarm)

section(pESP, T("esp"))
SyncUI.espPlayers = makeSwitch(pESP, T("esp_players"), false, function(on) setPlayerESP(on) end)
SyncUI.espIslands = makeSwitch(pESP, T("esp_islands"), false, function(on) setIslandESP(on) end)
SyncUI.espPortals = makeSwitch(pESP, T("esp_portals"), false, function(on) setPortalESP(on) end)
makeAction(pESP, T("mark_portal"), function(b)
	b.Text = T("mark_portal") .. (markPortalHere() and " ✓" or " ✗")
end)
makeAction(pESP, T("clear_portal"), function() clearPortalMarks() end)

section(pCfg, T("setting"))
local hwidLbl = mk("TextLabel", {
	Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1,
	Text = T("hwid_lbl", HWID), TextColor3 = C_MUTED,
	Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, pCfg)
SyncUI.noclip = makeSwitch(pCfg, T("noclip"), false, function(on) Noclip = on end)
makeAction(pCfg, T("stop_fly"), function() stopFly() end)
makeAction(pCfg, T("team_marines"), function(b)
	local ok = setTeam("Marines")
	b.Text = ok and (T("team_marines") .. " ✓") or (T("team_marines") .. " (cooldown)")
end)
makeAction(pCfg, T("team_pirates"), function(b)
	local ok = setTeam("Pirates")
	b.Text = ok and (T("team_pirates") .. " ✓") or (T("team_pirates") .. " (cooldown)")
end)
makeAction(pCfg, T("save_cfg"), function(b) saveConfig(); b.Text = T("saved"); task.delay(1.2, function() b.Text = T("save_cfg") end) end)
makeAction(pCfg, T("load_cfg"), function(b) loadConfig(); b.Text = T("loaded"); task.delay(1.2, function() b.Text = T("load_cfg") end) end)
makeAction(pCfg, T("restore_gfx"), function() SyncUI.lag(0); restoreLag() end)
makeAction(pCfg, T("panic"), function()
	stopFly(); Noclip = false; AutoAttack = false; NoAttackFX = false
	SyncUI.fly(false); SyncUI.noclip(false); SyncUI.autoAttack(false); SyncUI.noAttackFX(false)
	setPlayerESP(false); setIslandESP(false)
	SyncUI.espPlayers(false); SyncUI.espIslands(false)
	setPortalESP(false); SyncUI.espPortals(false)
	Aim.set(false); SyncUI.aim(false)
	Farm.set(nil); SyncUI.farm(nil)
	MoveCfg.set(false); SyncUI.moveEnable(false)
	AutoSkill.V3 = false; AutoSkill.V4 = false
	SyncUI.autoV3(false); SyncUI.autoV4(false)
	SyncUI.lag(0); restoreLag()
end)

local langBtn
langBtn = makeAction(pCfg, T("lang_btn"), function()
	Lang = (Lang == "en") and "vi" or "en"
	Title.Text = T("title")
	langBtn.Text = T("lang_btn")
	for k, btn in pairs(tabTextKeys) do btn.Text = tabText(k) end
	saveConfig()
end)
SyncUI.lang = function(l)
	Lang = l; Title.Text = T("title"); langBtn.Text = T("lang_btn")
	for k, btn in pairs(tabTextKeys) do btn.Text = tabText(k) end
end

pages["lag"].Visible = true
tabBtns["lag"].BackgroundTransparency = 0.45
tabBtns["lag"].TextColor3 = C_TEXT
tabBars["lag"].Visible = true

local Particles = mk("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0 }, Main)
for i = 1, 6 do
	local p = mk("Frame", {
		Size = UDim2.fromOffset(3, 3), BackgroundColor3 = C_PART, BackgroundTransparency = 0.7,
		Position = UDim2.new(math.random(), 0, math.random(), 0), BorderSizePixel = 0, ZIndex = 0,
	}, Particles)
	mk("UICorner", { CornerRadius = UDim.new(1, 0) }, p)
	task.spawn(function()
		while Alive and p.Parent do
			tw(p, 2.2 + math.random(), { Position = UDim2.new(math.random(), 0, math.random(), 0), BackgroundTransparency = 0.6 + math.random() * 0.3 })
			task.wait(2.0 + math.random())
		end
	end)
end

local Pill = mk("TextButton", {
	Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 16, 1, -62),
	BackgroundColor3 = C_BAR, BackgroundTransparency = 0.45, Text = "G", TextColor3 = C_TEXT,
	Font = Enum.Font.GothamBold, TextSize = 16, Visible = false, Active = true, Draggable = true,
}, Gui)
mk("UICorner", { CornerRadius = UDim.new(0, 10) }, Pill)
mk("UIStroke", { Color = C_BORDER, Thickness = 1.4, Transparency = 0.35 }, Pill)

local zoomed = false
ScaleBtn.MouseButton1Click:Connect(function()
	zoomed = not zoomed
	tw(Outer, 0.18, { Size = zoomed and UDim2.fromOffset(664, 440) or UDim2.fromOffset(586, 400) })
end)
MinBtn.MouseButton1Click:Connect(function() Outer.Visible = false; Pill.Visible = true end)
Pill.MouseButton1Click:Connect(function() Outer.Visible = true; Pill.Visible = false end)
CloseBtn.MouseButton1Click:Connect(function()
	Alive = false
	saveConfig()
	stopFly(); Noclip = false; AutoAttack = false; NoAttackFX = false
	Aim.set(false); Aim.Gui:Destroy()
	Farm.set(nil)
	if Farm.Hook then Farm.Hook.capture = nil end
	if ESPThread then pcall(function() task.cancel(ESPThread) end); ESPThread = nil end
	clearESPAll()
	ESPGui:Destroy(); ESPWorld:Destroy()
	restoreLag()
	for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
	for _, t in ipairs(Tasks) do pcall(function() task.cancel(t) end) end
	Gui:Destroy()
end)

loadConfig()
