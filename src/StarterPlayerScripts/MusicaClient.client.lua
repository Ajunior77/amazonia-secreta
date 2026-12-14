-- MusicaClient (StarterPlayerScripts, LocalScript)
-- Música diferente em cada bioma (troca suave) + sons de captura + botão 🔊/🔇
-- Músicas licenciadas da Loja do Criador (APM Music / Roblox)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("Data"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local VOLUME = 0.28
local MUSIC = {
	Hub = 132571655932359,          -- Explore The Rainforest
	GrassZone = 1835780881,         -- Jungle Adventure
	IceZone = 1846196334,           -- Ice Caves
	FireZone = 9038165770,          -- Under The Volcano
	DesertZone = 1847818444,        -- Egyptian Gold
	SwampZone = 1837172986,         -- Rainforest
	CrystalZone = 1847457066,       -- Magic Crystals A
	PantanalZone = 1838888607,      -- Samba Tropical
	SkyZone = 1837176588,           -- Above the Clouds
}
local SFX_CAPTURE = 1841324037      -- Summer Town Sting (b)
local SFX_RARE = 1838007721         -- Two Worlds (sting)

local muted = false

local function newSound(id, vol, looped)
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol
	s.Looped = looped
	s.Parent = SoundService
	return s
end

-- qual bioma o jogador está (mesma conta do Efeitos)
local function zoneAt(pos)
	local M = Data.Map
	local r = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
	if r < M.Start - 20 then
		return "Hub"
	end
	local ang = math.deg(math.atan2(pos.Z, pos.X)) % 360
	local best, bestD = "Hub", math.huge
	for id, z in pairs(Data.Zones) do
		local d = math.abs(ang - z.angle) % 360
		d = d > 180 and 360 - d or d
		if z.far and r < z.start - 120 then
			d = math.huge
		end
		if d < bestD then
			best, bestD = id, d
		end
	end
	return best
end

local tracks = {}
local current, currentZone = nil, nil

local function trackFor(zone)
	local id = MUSIC[zone] or MUSIC.Hub
	if not tracks[id] then
		tracks[id] = newSound(id, 0, true)
	end
	return tracks[id]
end

local function switchTo(zone)
	if zone == currentZone then
		return
	end
	currentZone = zone
	local nextTrack = trackFor(zone)
	if nextTrack == current then
		return
	end
	local old = current
	current = nextTrack
	if old then
		local t = TweenService:Create(old, TweenInfo.new(1.5), {Volume = 0})
		t:Play()
		t.Completed:Connect(function()
			if old ~= current then
				old:Pause()
			end
		end)
	end
	if not current.IsPlaying then
		current:Resume()
		if not current.IsPlaying then
			current:Play()
		end
	end
	TweenService:Create(current, TweenInfo.new(1.5), {Volume = muted and 0 or VOLUME}):Play()
end

-- botão 🔊 / 🔇
local gui = Instance.new("ScreenGui")
gui.Name = "MusicaUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")
local cam = workspace.CurrentCamera
local SMALL = UserInputService.TouchEnabled and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 600
local btn = Instance.new("TextButton")
btn.Name = "Som"
btn.Size = UDim2.fromOffset(36, 36)
btn.Position = UDim2.new(0.5, SMALL and -205 or -268, 0, 6) -- à esquerda do sininho, no topo
btn.BackgroundColor3 = Color3.fromRGB(25, 25, 35)
btn.BackgroundTransparency = 0.2
btn.Text = "🔊"
btn.TextScaled = true
btn.Font = Enum.Font.GothamBold
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Parent = gui
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(1, 0)
corner.Parent = btn
btn.MouseButton1Click:Connect(function()
	muted = not muted
	btn.Text = muted and "🔇" or "🔊"
	if current then
		current.Volume = muted and 0 or VOLUME
	end
end)

-- sons de captura (perto de você)
local sfx = newSound(SFX_CAPTURE, 0.5, false)
local sfxRare = newSound(SFX_RARE, 0.6, false)
local captureFX = Remotes:WaitForChild("CaptureFX", 30)
if captureFX then
	captureFX.OnClientEvent:Connect(function(pos, rarity, success)
		if muted or not success or typeof(pos) ~= "Vector3" then
			return
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or (root.Position - pos).Magnitude > 45 then
			return
		end
		local order = Data.RarityOrder[rarity] or 1
		local s = order >= 4 and sfxRare or sfx
		s:Play()
	end)
end

-- troca de música conforme o bioma
task.spawn(function()
	while true do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			switchTo(zoneAt(root.Position))
		end
		task.wait(1)
	end
end)
