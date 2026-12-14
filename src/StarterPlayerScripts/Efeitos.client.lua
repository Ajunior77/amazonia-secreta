-- Efeitos (LocalScript em StarterPlayerScripts)
-- 1) clima e cor do ar mudam conforme o bioma onde você está
-- 2) asas das montarias batem (mais rápido quando voando)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Data = require(ReplicatedStorage:WaitForChild("Data"))
local player = Players.LocalPlayer
local M = Data.Map

------------------------------------------------------------------
-- Clima por bioma
------------------------------------------------------------------
local rgb = Color3.fromRGB
local THEMES = {
	Hub         = {tint = rgb(255, 255, 255), atm = rgb(199, 210, 225), density = 0.32, haze = 1.6},
	GrassZone   = {tint = rgb(242, 255, 236), atm = rgb(190, 215, 200), density = 0.30, haze = 1.4,
		fx = {color = rgb(140, 220, 90), size = 0.35, rate = 18, speed = 2, accel = Vector3.new(1, -2, 0), light = 0.2}},
	IceZone     = {tint = rgb(225, 240, 255), atm = rgb(215, 230, 250), density = 0.45, haze = 2.4,
		fx = {color = rgb(255, 255, 255), size = 0.3, rate = 120, speed = 3, accel = Vector3.new(2, -6, 0), light = 0.3}},
	FireZone    = {tint = rgb(255, 214, 190), atm = rgb(200, 125, 95), density = 0.48, haze = 2.6,
		fx = {color = rgb(255, 120, 40), size = 0.25, rate = 60, speed = 4, accel = Vector3.new(0, 6, 0), light = 1}},
	DesertZone  = {tint = rgb(255, 240, 212), atm = rgb(230, 205, 160), density = 0.40, haze = 2.2,
		fx = {color = rgb(225, 195, 140), size = 0.5, rate = 50, speed = 8, accel = Vector3.new(12, -1, 0), light = 0}},
	SwampZone   = {tint = rgb(228, 255, 238), atm = rgb(150, 190, 170), density = 0.48, haze = 2.5,
		fx = {color = rgb(255, 240, 120), size = 0.3, rate = 25, speed = 1, accel = Vector3.new(0, 0.5, 0), light = 1}},
	CrystalZone = {tint = rgb(236, 216, 255), atm = rgb(150, 120, 210), density = 0.42, haze = 2.0,
		fx = {color = rgb(190, 130, 255), size = 0.3, rate = 40, speed = 1.5, accel = Vector3.new(0, 1.5, 0), light = 1}},
	SkyZone = {tint = rgb(240, 248, 255), atm = rgb(205, 228, 255), density = 0.22, haze = 0.8,
		fx = {color = rgb(255, 255, 255), size = 0.35, rate = 25, speed = 1, accel = Vector3.new(0.5, 0.3, 0), light = 0.8}},
	PantanalZone = {tint = rgb(255, 246, 218), atm = rgb(215, 200, 150), density = 0.36, haze = 1.9,
		fx = {color = rgb(255, 225, 110), size = 0.3, rate = 22, speed = 1.5, accel = Vector3.new(1, 0.4, 0), light = 0.6}},
}

local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect", Lighting)
local atm = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)

-- caixa invisível que acompanha a câmera e solta partículas do clima
local fxPart = Instance.new("Part")
fxPart.Name = "ClimaLocal"
fxPart.Anchored = true
fxPart.CanCollide = false
fxPart.CanQuery = false
fxPart.CanTouch = false
fxPart.Transparency = 1
fxPart.Size = Vector3.new(90, 1, 90)
fxPart.Parent = workspace
local emitter = Instance.new("ParticleEmitter")
emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
emitter.Shape = Enum.ParticleEmitterShape.Box
emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
emitter.EmissionDirection = Enum.NormalId.Bottom
emitter.Lifetime = NumberRange.new(4, 6)
emitter.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.2), NumberSequenceKeypoint.new(0.85, 0.3), NumberSequenceKeypoint.new(1, 1)})
emitter.Rate = 0
emitter.Parent = fxPart

local function zoneAt(pos)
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
			d = math.huge -- bioma distante só conta quando você está lá
		end
		if d < bestD then
			best, bestD = id, d
		end
	end
	return best
end

local currentTheme = nil
local function applyTheme(name)
	if name == currentTheme then
		return
	end
	currentTheme = name
	local t = THEMES[name] or THEMES.Hub
	local info = TweenInfo.new(2.5, Enum.EasingStyle.Sine)
	TweenService:Create(cc, info, {TintColor = t.tint}):Play()
	TweenService:Create(atm, info, {Color = t.atm, Density = t.density, Haze = t.haze}):Play()
	if t.fx then
		emitter.Color = ColorSequence.new(t.fx.color)
		emitter.Size = NumberSequence.new(t.fx.size)
		emitter.Speed = NumberRange.new(t.fx.speed * 0.5, t.fx.speed)
		emitter.Acceleration = t.fx.accel
		emitter.LightEmission = t.fx.light
		emitter.Rate = t.fx.rate
	else
		emitter.Rate = 0
	end
end

task.spawn(function()
	while true do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			applyTheme(zoneAt(root.Position))
		end
		task.wait(0.5)
	end
end)

------------------------------------------------------------------
-- Asas batendo
------------------------------------------------------------------
local wingGroups = {} -- [rootPart] = {parts = {...}, pivotX = n}

local function topRoot(part)
	local core = part.Parent
	return core and core.Parent
end

local function register(part)
	if not part:IsA("BasePart") or part:GetAttribute("Wing") == nil then
		return
	end
	local weld = part:FindFirstChildOfClass("Weld")
	local root = topRoot(part)
	if not weld or not root then
		return
	end
	local g = wingGroups[root]
	if not g then
		g = {parts = {}, pivotX = math.huge}
		wingGroups[root] = g
	end
	table.insert(g.parts, {part = part, weld = weld, base = weld.C0, side = part:GetAttribute("Wing")})
	g.pivotX = math.min(g.pivotX, math.abs(weld.C0.Position.X) * 0.75)
end

for _, d in ipairs(workspace:GetDescendants()) do
	register(d)
end
workspace.DescendantAdded:Connect(register)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	for root, g in pairs(wingGroups) do
		if not root.Parent then
			wingGroups[root] = nil
		else
			local mode = root:GetAttribute("Mode")
			local speed, amp
			if mode == "fly" then
				local v = root.AssemblyLinearVelocity.Magnitude
				speed = 7 + math.min(v, 120) * 0.06 -- bate mais rápido quanto mais rápido voa
				amp = 0.55
			elseif mode == "ground" then
				speed, amp = 2, 0.06 -- asas quase fechadas correndo
			else
				speed, amp = 2.5, 0.3 -- estátua do pedestal
			end
			local angle = math.sin(t * speed) * amp
			for _, w in ipairs(g.parts) do
				if w.weld.Parent then
					local pivot = Vector3.new(w.side * g.pivotX, w.base.Position.Y, w.base.Position.Z)
					w.weld.C0 = CFrame.new(pivot) * CFrame.Angles(0, 0, w.side * angle) * CFrame.new(-pivot) * w.base
				end
			end
		end
	end
	local cam = workspace.CurrentCamera
	if cam then
		fxPart.CFrame = CFrame.new(cam.CFrame.Position + cam.CFrame.LookVector * 20 + Vector3.new(0, 18, 0))
	end
end)
