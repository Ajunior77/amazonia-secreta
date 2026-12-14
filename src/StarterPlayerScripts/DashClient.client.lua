-- DashClient (StarterPlayerScripts, LocalScript): botão 💨 DASH (tecla Q no PC)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local cam = workspace.CurrentCamera

local DASH_SPEED = 95       -- velocidade do impulso
local DASH_TIME = 0.22      -- duração do impulso (segundos)
local COOLDOWN = 2.2        -- tempo de recarga
local BOOST_SPEED = 6       -- corrida extra logo depois do dash
local BOOST_TIME = 1.5

local SMALL = UserInputService.TouchEnabled and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 600

------------------------------------------------------------------
-- Botão
------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "DashUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 15
gui.Parent = player:WaitForChild("PlayerGui")

local size = SMALL and 64 or 72
local btn = Instance.new("TextButton")
btn.Name = "Dash"
btn.Size = UDim2.fromOffset(size, size)
btn.AnchorPoint = Vector2.new(1, 1)
-- no celular fica acima do botão de pulo; no PC, no canto inferior direito
btn.Position = UserInputService.TouchEnabled and UDim2.new(1, -(SMALL and 112 or 150), 1, -(SMALL and 112 or 160)) or UDim2.new(1, -16, 1, -86)
btn.BackgroundColor3 = Color3.fromRGB(40, 160, 220)
btn.BackgroundTransparency = 0.1
btn.Text = UserInputService.TouchEnabled and "💨\nDASH" or "💨\nDASH (Q)"
btn.TextColor3 = Color3.new(1, 1, 1)
btn.Font = Enum.Font.GothamBlack
btn.TextScaled = true
btn.AutoButtonColor = true
btn.Parent = gui
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(1, 0)
c.Parent = btn
local p = Instance.new("UIPadding")
p.PaddingTop = UDim.new(0, 10)
p.PaddingBottom = UDim.new(0, 10)
p.PaddingLeft = UDim.new(0, 8)
p.PaddingRight = UDim.new(0, 8)
p.Parent = btn
local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(180, 240, 255)
stroke.Thickness = 2
stroke.Parent = btn

-- sombra de recarga que desce
local shade = Instance.new("Frame")
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.45
shade.Size = UDim2.fromScale(1, 0)
shade.AnchorPoint = Vector2.new(0, 1)
shade.Position = UDim2.fromScale(0, 1)
shade.ZIndex = 2
shade.Parent = btn
local sc = Instance.new("UICorner")
sc.CornerRadius = UDim.new(1, 0)
sc.Parent = shade

------------------------------------------------------------------
-- Dash
------------------------------------------------------------------
local ready = true

local function trailOn(root)
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 1, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -1, 0)
	a1.Parent = root
	local t = Instance.new("Trail")
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Lifetime = 0.25
	t.Color = ColorSequence.new(Color3.fromRGB(150, 230, 255), Color3.fromRGB(255, 255, 255))
	t.Transparency = NumberSequence.new(0.2, 1)
	t.LightEmission = 0.6
	t.Parent = root
	task.delay(0.6, function()
		t:Destroy()
		a0:Destroy()
		a1:Destroy()
	end)
end

local function dash()
	if not ready then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return
	end
	if hum.PlatformStand or hum.Sit then
		return -- voando na montaria ou sentado: sem dash
	end

	-- direção: para onde está andando; parado, para onde a câmera olha
	local dir = hum.MoveDirection
	if dir.Magnitude < 0.1 then
		local look = cam.CFrame.LookVector
		dir = Vector3.new(look.X, 0, look.Z)
	end
	if dir.Magnitude < 0.01 then
		return
	end
	dir = dir.Unit

	ready = false
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	lv.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	lv.PlaneVelocity = Vector2.new(dir.X, dir.Z) * DASH_SPEED
	lv.MaxForce = 1e6
	lv.Parent = root
	trailOn(root)

	-- efeito de câmera
	local fov = cam.FieldOfView
	TweenService:Create(cam, TweenInfo.new(0.12), {FieldOfView = math.min(fov + 12, 110)}):Play()

	task.delay(DASH_TIME, function()
		lv:Destroy()
		att:Destroy()
		TweenService:Create(cam, TweenInfo.new(0.35), {FieldOfView = fov}):Play()
	end)

	-- corrida extra curta depois do dash (não mexe se estiver na montaria terrestre)
	if hum.WalkSpeed <= 32 then
		local before = hum.WalkSpeed
		hum.WalkSpeed = before + BOOST_SPEED
		task.delay(BOOST_TIME, function()
			if hum.Parent and hum.WalkSpeed == before + BOOST_SPEED then
				hum.WalkSpeed = before
			end
		end)
	end

	-- recarga
	shade.Size = UDim2.fromScale(1, 1)
	TweenService:Create(shade, TweenInfo.new(COOLDOWN, Enum.EasingStyle.Linear), {Size = UDim2.fromScale(1, 0)}):Play()
	task.delay(COOLDOWN, function()
		ready = true
		stroke.Thickness = 4
		task.delay(0.2, function()
			stroke.Thickness = 2
		end)
	end)
end

btn.MouseButton1Click:Connect(dash)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonX then
		dash()
	end
end)
