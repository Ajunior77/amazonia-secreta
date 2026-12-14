-- Pacote Aventura 2/2: tela do jogador
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local sc = SPS:FindFirstChild("AventuraClient") or Instance.new("LocalScript")
sc.Name = "AventuraClient"
sc.Source = [====[
-- AventuraClient (StarterPlayerScripts, LocalScript): 🗺️ MUNDOS, guardiões, Boto e presentes de Natal
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("Data"))
local remotesFolder = ReplicatedStorage:WaitForChild("Remotes")
local Fn = remotesFolder:WaitForChild("AventuraFn", 60)
local Ev = remotesFolder:WaitForChild("AventuraEvent", 60)
if not Fn or not Ev then
	warn("[AventuraClient] remotes não encontrados")
	return
end

local fmt = Data.Format
local cam = workspace.CurrentCamera
local SMALL = UserInputService.TouchEnabled and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 600

local GREEN = Color3.fromRGB(40, 140, 70)
local GREY = Color3.fromRGB(70, 70, 80)
local RED = Color3.fromRGB(160, 50, 50)
local GOLD = Color3.fromRGB(170, 120, 20)
local PINK = Color3.fromRGB(200, 80, 160)

local ICONS = {GrassZone = "🌳", IceZone = "❄️", FireZone = "🔥", DesertZone = "🏜️", SwampZone = "🌊", CrystalZone = "💎", PantanalZone = "🌾", SkyZone = "☁️"}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(p, r)
	make("UICorner", {CornerRadius = UDim.new(0, r or 10)}, p)
end
local function label(parent, props)
	local base = {BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, RichText = true, TextColor3 = Color3.new(1, 1, 1), Text = ""}
	for k, v in pairs(props) do
		base[k] = v
	end
	return make("TextLabel", base, parent)
end
local function button(parent, props, onClick)
	local base = {BackgroundColor3 = Color3.fromRGB(50, 50, 70), Font = Enum.Font.GothamBold, TextScaled = true, RichText = true, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, Text = ""}
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = make("TextButton", base, parent)
	corner(b, 10)
	if onClick then
		b.MouseButton1Click:Connect(onClick)
	end
	return b
end
local function mmss(s)
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end

local gui = make("ScreenGui", {Name = "AventuraUI", ResetOnSpawn = false, DisplayOrder = 19, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))

------------------------------------------------------------------
-- Botão 🗺️ MUNDOS (acima do ⭐ MAIS)
------------------------------------------------------------------
local BTN = SMALL and 58 or 76
local mundosBtn = button(gui, {Size = UDim2.fromOffset(BTN, BTN), AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, (SMALL and -95 or -150) - BTN - 8), Text = "🗺️\nMUNDOS", BackgroundColor3 = Color3.fromRGB(40, 150, 200)})
mundosBtn:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
make("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 2}, mundosBtn)

local W, H = SMALL and 340 or 480, SMALL and 300 or 440
local panel = make("Frame", {Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(22, 32, 48), Visible = false, ZIndex = 12}, gui)
corner(panel, 16)
make("UIStroke", {Color = Color3.fromRGB(120, 210, 255), Thickness = 3}, panel)
label(panel, {Size = UDim2.new(1, -70, 0, 32), Position = UDim2.fromOffset(14, 8), Text = "🗺️ Mundos", Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13})
button(panel, {Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -46, 0, 6), Text = "X", BackgroundColor3 = RED, ZIndex = 13}, function()
	panel.Visible = false
end)
local info = label(panel, {Size = UDim2.new(1, -28, 0, 18), Position = UDim2.fromOffset(14, 42), Font = Enum.Font.Gotham, Text = "Toque para viajar na hora!", TextColor3 = Color3.fromRGB(190, 220, 255), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 13})
local list = make("ScrollingFrame", {Size = UDim2.new(1, -20, 1, -72), Position = UDim2.fromOffset(10, 64), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 13}, panel)
make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, list)

local state = nil
local stateAt = 0
local rowRefs = {}

local function go(dest)
	local ok, msg = Fn:InvokeServer("ir", dest)
	if ok then
		panel.Visible = false
	elseif msg then
		info.Text = "⚠️ " .. msg
		info.TextColor3 = Color3.fromRGB(255, 170, 120)
		task.delay(3, function()
			info.Text = "Toque para viajar na hora!"
			info.TextColor3 = Color3.fromRGB(190, 220, 255)
		end)
	end
end

local function row(order, color, title, sub, onClick, guardText, onGuard)
	local r = make("Frame", {Size = UDim2.new(1, -8, 0, SMALL and 48 or 56), BackgroundColor3 = color, LayoutOrder = order, ZIndex = 13}, list)
	corner(r, 12)
	local mainW = onGuard and -((SMALL and 110 or 150) + 8) or 0
	local b = button(r, {Size = UDim2.new(1, mainW, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 14}, onClick)
	label(b, {Size = UDim2.new(1, -16, 0.58, 0), Position = UDim2.fromOffset(10, 2), Text = title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 15})
	local s = label(b, {Size = UDim2.new(1, -16, 0.38, 0), Position = UDim2.new(0, 10, 0.58, 0), Text = sub, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 15})
	local gb
	if onGuard then
		gb = button(r, {Size = UDim2.new(0, SMALL and 110 or 150, 1, -10), Position = UDim2.new(1, -(SMALL and 110 or 150) - 5, 0, 5), Text = guardText, BackgroundColor3 = GOLD, ZIndex = 14}, onGuard)
	end
	return {sub = s, guard = gb}
end

local function rebuild()
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	rowRefs = {}
	if not state then
		return
	end
	row(1, Color3.fromRGB(70, 110, 70), "🏝️ Ilha do Centro", "Portais, Caldeirão e ranking", function()
		go("centro")
	end)
	row(2, Color3.fromRGB(110, 80, 50), "🏡 Minha Base", "Suas criaturas rendendo moedas", function()
		go("base")
	end)
	if (state.botoEnds or 0) > 0 then
		local r = row(3, PINK, "🐬 BOTO ENCANTADO!", "Some em " .. mmss(state.botoEnds - state.now), function()
			go("boto")
		end)
		rowRefs.boto = r
	end
	table.sort(state.zones, function(a, b)
		return a.order < b.order
	end)
	for i, z in ipairs(state.zones) do
		local icon = ICONS[z.id] or "🌀"
		if z.unlocked then
			local g = state.guardians[z.id]
			local r = row(10 + i, Color3.fromRGB(45, 70, 100), string.format("%s %s", icon, z.name), "✅ Liberado • toque para ir", function()
				go(z.id)
			end, "👑 Guardião", g and function()
				go("guardiao:" .. z.id)
			end or nil)
			rowRefs[z.id] = r
		else
			row(10 + i, GREY, string.format("🔒 %s %s", icon, z.name), string.format("Libere na Loja: %s moedas", fmt(z.price)), function()
				go(z.id)
			end)
		end
	end
end

local function refreshTimers()
	if not state then
		return
	end
	local now = state.now + (os.clock() - stateAt)
	for zoneId, r in pairs(rowRefs) do
		if zoneId == "boto" then
			r.sub.Text = "Some em " .. mmss(state.botoEnds - now)
		elseif r.guard then
			local g = state.guardians[zoneId]
			if g then
				if g.ready then
					r.guard.Text = "👑 Guardião: PRONTO"
					r.guard.BackgroundColor3 = GOLD
				else
					local left = g.at - now
					r.guard.Text = left > 0 and ("👑 volta em " .. mmss(left)) or "👑 Guardião: PRONTO"
					r.guard.BackgroundColor3 = left > 0 and GREY or GOLD
				end
			end
		end
	end
end

local function fetch()
	local ok, s = pcall(function()
		return Fn:InvokeServer("estado")
	end)
	if ok and s then
		state = s
		stateAt = os.clock()
	end
	return state
end

mundosBtn.MouseButton1Click:Connect(function()
	if panel.Visible then
		panel.Visible = false
		return
	end
	fetch()
	rebuild()
	refreshTimers()
	panel.Visible = true
end)

------------------------------------------------------------------
-- 🎁 Presentes de Natal: contador e presentes já pegos ficam invisíveis
------------------------------------------------------------------
local giftPill = make("Frame", {Size = UDim2.fromOffset(SMALL and 150 or 190, SMALL and 28 or 32), Position = UDim2.new(0, 10, 0.5, SMALL and -100 or -100), BackgroundColor3 = Color3.fromRGB(150, 30, 40), Visible = false}, gui)
corner(giftPill, 10)
make("UIStroke", {Color = Color3.fromRGB(255, 230, 150), Thickness = 2}, giftPill)
local giftText = label(giftPill, {Size = UDim2.new(1, -10, 1, -6), Position = UDim2.fromOffset(5, 3), Text = "🎁 Presentes 0/0"})

local gotGifts = {}
local giftTotal = 0

local function hideGift(id)
	local folder = workspace:FindFirstChild("PresentesNatal")
	local p = folder and folder:FindFirstChild("Presente_" .. id)
	if p then
		for _, x in ipairs(p:GetDescendants()) do
			if x:IsA("BasePart") then
				x.LocalTransparencyModifier = 1
			elseif x:IsA("Sparkles") then
				x.Enabled = false
			end
		end
		p.LocalTransparencyModifier = 1
	end
end

local function updateGifts()
	local n = 0
	for id in pairs(gotGifts) do
		n += 1
		hideGift(id)
	end
	giftText.Text = n >= giftTotal and "🎄 Todos os presentes!" or string.format("🎁 Presentes %d/%d", n, giftTotal)
end

Ev.OnClientEvent:Connect(function(kind, a)
	if kind == "presente" then
		gotGifts[a] = true
		updateGifts()
	end
end)

task.spawn(function()
	task.wait(4)
	local s = fetch()
	if s and s.natal then
		giftTotal = s.giftTotal
		for _, id in ipairs(s.gifts or {}) do
			gotGifts[id] = true
		end
		giftPill.Visible = true
		updateGifts()
		-- presentes que carregam depois (streaming)
		local folder = workspace:WaitForChild("PresentesNatal", 30)
		if folder then
			folder.ChildAdded:Connect(function(c)
				local id = c:GetAttribute("GiftId")
				if id and gotGifts[id] then
					task.wait()
					hideGift(id)
				end
			end)
		end
	end
end)

-- relógio dos guardiões/Boto enquanto o painel está aberto
task.spawn(function()
	local lastFetch = 0
	while true do
		task.wait(1)
		if panel.Visible then
			if os.clock() - lastFetch > 10 then
				lastFetch = os.clock()
				fetch()
				rebuild()
			end
			refreshTimers()
		end
	end
end)
]====]
sc.Parent = SPS
print("AventuraClient: OK", #sc.Source)
