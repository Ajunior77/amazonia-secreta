-- GameClient v2: interface do jogador
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("Data"))
require(ReplicatedStorage:WaitForChild("ExtrasData"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local function R(name)
	return remotes:WaitForChild(name)
end
local BuyBox, Notify, StateUpdate, RequestState = R("BuyBox"), R("Notify"), R("StateUpdate"), R("RequestState")
local UnlockZone, SellItem, GiftItem = R("UnlockZone"), R("SellItem"), R("GiftItem")
local LockBase, Rebirth, RedeemCode = R("LockBase"), R("Rebirth"), R("RedeemCode")
local UnlockPhase, SpinResult, MountRemote, MountState = R("UnlockPhase"), R("SpinResult"), R("Mount"), R("MountState")
local CaptureFX = R("CaptureFX")
local EvolveRemote = R("Evolve")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local MAP = Data.Map
local lastState = nil
local pendingNotice = nil
local rebuildBarriers -- forward

local PANEL = Color3.fromRGB(25, 25, 35)
local BTN = Color3.fromRGB(50, 50, 70)
local GREEN = Color3.fromRGB(40, 120, 60)
local fmt = Data.Format

------------------------------------------------------------------
-- Helpers
------------------------------------------------------------------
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

local function pad(p, n)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n),
		PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n),
	}, p)
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true,
		RichText = true, TextColor3 = Color3.new(1, 1, 1), Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	return make("TextLabel", base, parent)
end

local function button(parent, props, onClick)
	local base = {
		BackgroundColor3 = BTN, Font = Enum.Font.GothamBold, TextScaled = true,
		RichText = true, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, Text = "",
	}
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = make("TextButton", base, parent)
	corner(b, 8)
	pad(b, 4)
	if onClick then
		b.MouseButton1Click:Connect(onClick)
	end
	return b
end

local function scrolling(parent)
	local sf = make("ScrollingFrame", {
		Size = UDim2.new(1, -16, 1, -50), Position = UDim2.fromOffset(8, 44),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, parent)
	make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, sf)
	return sf
end

------------------------------------------------------------------
-- Tela
------------------------------------------------------------------
local gui = make("ScreenGui", {Name = "CatchUI", ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))

-- Topo: moedas
local top = make("Frame", {
	Size = UDim2.fromOffset(420, 74), Position = UDim2.new(0.5, -210, 0, 8),
	BackgroundColor3 = PANEL, BackgroundTransparency = 0.15,
}, gui)
corner(top, 14)
local coinsLabel = label(top, {Size = UDim2.new(1, -20, 0, 38), Position = UDim2.fromOffset(10, 4), Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 215, 0), Text = "💰 0"})
local infoLabel = label(top, {Size = UDim2.new(1, -20, 0, 24), Position = UDim2.fromOffset(10, 44), Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 255, 200), Text = "Carregando..."})

-- Barra de nível
local levelBar = make("Frame", {
	Size = UDim2.fromOffset(420, 22), Position = UDim2.new(0.5, -210, 0, 84),
	BackgroundColor3 = Color3.fromRGB(30, 30, 45), BackgroundTransparency = 0.1,
}, gui)
corner(levelBar, 8)
local levelFill = make("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 200, 60)}, levelBar)
corner(levelFill, 8)
local levelText = label(levelBar, {Size = UDim2.fromScale(1, 1), Text = "Nv 1", TextStrokeTransparency = 0.3, ZIndex = 2})

-- Missões diárias (sempre visíveis à esquerda)
local questPanel = make("Frame", {
	Size = UDim2.fromOffset(260, 150), Position = UDim2.new(0, 10, 0.5, -60),
	BackgroundColor3 = PANEL, BackgroundTransparency = 0.2,
}, gui)
corner(questPanel, 12)
label(questPanel, {Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(8, 4), Font = Enum.Font.GothamBlack, Text = "📜 Missões do dia", TextXAlignment = Enum.TextXAlignment.Left})
local questLines = {}
for i = 1, 4 do
	questLines[i] = label(questPanel, {Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 4 + i * 28), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
end

-- Banner do Chefão
local bossBanner = make("Frame", {
	Size = UDim2.fromOffset(420, 46), Position = UDim2.new(0.5, -210, 0, 112),
	BackgroundColor3 = Color3.fromRGB(60, 10, 10), BackgroundTransparency = 0.1, Visible = false,
}, gui)
corner(bossBanner, 10)
local bossFill = make("Frame", {Size = UDim2.new(1, -12, 0, 10), Position = UDim2.new(0, 6, 1, -14), BackgroundColor3 = Color3.fromRGB(255, 60, 60)}, bossBanner)
corner(bossFill, 5)
local bossText = label(bossBanner, {Size = UDim2.new(1, -12, 0, 28), Position = UDim2.fromOffset(6, 2)})

-- Banner de evento
local eventBanner = label(gui, {
	Size = UDim2.fromOffset(420, 30), Position = UDim2.new(0.5, -210, 0, 162),
	BackgroundTransparency = 0.1, BackgroundColor3 = Color3.fromRGB(120, 40, 160), Visible = false,
})
corner(eventBanner, 8)

-- Notificação
local notif = label(gui, {
	Size = UDim2.fromOffset(600, 44), Position = UDim2.new(0.5, -300, 0, 198),
	BackgroundColor3 = Color3.fromRGB(20, 20, 30), BackgroundTransparency = 1, TextTransparency = 1,
})
corner(notif, 10)
pad(notif, 6)

-- Aviso de roubo (carregando)
local carryLabel = label(gui, {
	Size = UDim2.fromOffset(460, 36), Position = UDim2.new(0.5, -230, 1, -130),
	BackgroundColor3 = Color3.fromRGB(150, 30, 30), BackgroundTransparency = 0.1, Visible = false,
})
corner(carryLabel, 8)

-- Barra de botões
local bar = make("Frame", {
	Size = UDim2.fromOffset(760, 54), Position = UDim2.new(0.5, -380, 1, -66),
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center}, bar)

-- Painel central
local panel = make("Frame", {
	Size = UDim2.fromOffset(460, 400), Position = UDim2.new(0.5, -230, 0.5, -200),
	BackgroundColor3 = PANEL, BackgroundTransparency = 0.05, Visible = false,
}, gui)
corner(panel, 14)
local panelTitle = label(panel, {Size = UDim2.new(1, -60, 0, 32), Position = UDim2.fromOffset(12, 6), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left})
button(panel, {Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -42, 0, 6), Text = "X", BackgroundColor3 = Color3.fromRGB(160, 50, 50)}, function()
	panel.Visible = false
end)

local pages = {}
local function newPage(name)
	local f = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, panel)
	pages[name] = f
	return f
end

local function openPage(name, titleText)
	if panel.Visible and pages[name].Visible then
		panel.Visible = false
		return
	end
	for n, p in pairs(pages) do
		p.Visible = (n == name)
	end
	panelTitle.Text = titleText
	panel.Visible = true
end

------------------------------------------------------------------
-- Página: Loja
------------------------------------------------------------------
local shopPage = newPage("shop")
local shopList = scrolling(shopPage)
local order = 0
local function nextOrder()
	order += 1
	return order
end
local function section(text)
	label(shopList, {Size = UDim2.new(1, -8, 0, 26), LayoutOrder = nextOrder(), Text = text, TextColor3 = Color3.fromRGB(255, 215, 0), TextXAlignment = Enum.TextXAlignment.Left})
end

local boxButtons, zoneButtons, passButtons = {}, {}, {}

section("🎁 Caixas de captura")
local boxIds = {}
for id in pairs(Data.Boxes) do
	table.insert(boxIds, id)
end
table.sort(boxIds, function(a, b) return Data.Boxes[a].order < Data.Boxes[b].order end)
for _, id in ipairs(boxIds) do
	boxButtons[id] = button(shopList, {Size = UDim2.new(1, -8, 0, 48), LayoutOrder = nextOrder()}, function()
		BuyBox:FireServer(id)
	end)
end

section("🗺️ Zonas")
local zoneIds = {}
for id in pairs(Data.Zones) do
	table.insert(zoneIds, id)
end
table.sort(zoneIds, function(a, b) return Data.Zones[a].order < Data.Zones[b].order end)
for _, id in ipairs(zoneIds) do
	zoneButtons[id] = button(shopList, {Size = UDim2.new(1, -8, 0, 48), LayoutOrder = nextOrder()}, function()
		if lastState and lastState.zones[id] then
			UnlockPhase:FireServer(id)
		else
			UnlockZone:FireServer(id)
		end
	end)
end

section("♻️ Rebirth")
local rebirthButton = button(shopList, {Size = UDim2.new(1, -8, 0, 56), LayoutOrder = nextOrder(), BackgroundColor3 = Color3.fromRGB(110, 60, 150)}, function()
	Rebirth:FireServer()
end)

section("⭐ Gamepasses")
local passIds = {}
for id in pairs(Data.GamePasses) do
	table.insert(passIds, id)
end
table.sort(passIds, function(a, b) return Data.GamePasses[a].order < Data.GamePasses[b].order end)
for _, key in ipairs(passIds) do
	local gp = Data.GamePasses[key]
	passButtons[key] = button(shopList, {Size = UDim2.new(1, -8, 0, 48), LayoutOrder = nextOrder(), BackgroundColor3 = Color3.fromRGB(150, 110, 20)}, function()
		if gp.id and gp.id > 0 then
			MarketplaceService:PromptGamePassPurchase(player, gp.id)
		end
	end)
end

------------------------------------------------------------------
-- Página: Inventário
------------------------------------------------------------------
local invPage = newPage("inv")
local invList = scrolling(invPage)
local invSignature = ""

------------------------------------------------------------------
-- Página: Coleção
------------------------------------------------------------------
local colPage = newPage("col")
local colList = scrolling(colPage)
local colIds = {}
for id in pairs(Data.Creatures) do
	table.insert(colIds, id)
end
table.sort(colIds, function(a, b)
	local ca, cb = Data.Creatures[a], Data.Creatures[b]
	if ca.zone ~= cb.zone then
		return ca.zone < cb.zone
	end
	return Data.RarityOrder[ca.rarity] < Data.RarityOrder[cb.rarity]
end)
local colEntries = {}
for i, id in ipairs(colIds) do
	colEntries[id] = label(colList, {Size = UDim2.new(1, -8, 0, 26), LayoutOrder = i, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, Text = "???"})
end

------------------------------------------------------------------
-- Página: Códigos
------------------------------------------------------------------
local codePage = newPage("code")
label(codePage, {Size = UDim2.new(1, -24, 0, 28), Position = UDim2.fromOffset(12, 60), Font = Enum.Font.Gotham, Text = "Digite um código para ganhar moedas:"})
local codeBox = make("TextBox", {
	Size = UDim2.new(1, -24, 0, 48), Position = UDim2.fromOffset(12, 100),
	BackgroundColor3 = Color3.fromRGB(40, 40, 55), TextColor3 = Color3.new(1, 1, 1),
	PlaceholderText = "Ex: LANCAMENTO", Font = Enum.Font.GothamBold, TextScaled = true, Text = "",
	ClearTextOnFocus = false,
}, codePage)
corner(codeBox, 8)
pad(codeBox, 8)
button(codePage, {Size = UDim2.new(1, -24, 0, 48), Position = UDim2.fromOffset(12, 160), Text = "Resgatar", BackgroundColor3 = GREEN}, function()
	RedeemCode:FireServer(codeBox.Text)
	codeBox.Text = ""
end)

------------------------------------------------------------------
-- Página: Montarias
------------------------------------------------------------------
local mountPage = newPage("mount")
local mountList = scrolling(mountPage)
label(mountList, {Size = UDim2.new(1, -8, 0, 40), LayoutOrder = 0, Font = Enum.Font.Gotham,
	Text = "🪽 Uirapuru VOA (Espaço sobe • Ctrl/Q desce • Shift acelera)\n🐆 Onça corre muito rápido e pula alto"})
local mountButtons = {}
local mountIds = {}
for id in pairs(Data.Mounts) do
	table.insert(mountIds, id)
end
table.sort(mountIds, function(a, b) return Data.Mounts[a].order < Data.Mounts[b].order end)
for i, id in ipairs(mountIds) do
	local m = Data.Mounts[id]
	mountButtons[id] = button(mountList, {Size = UDim2.new(1, -8, 0, 64), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(70, 50, 130)}, function()
		if lastState and lastState.mounts and lastState.mounts[id] then
			MountRemote:FireServer(id)
		else
			local gp = Data.GamePasses[m.pass]
			if gp and gp.id > 0 then
				MarketplaceService:PromptGamePassPurchase(player, gp.id)
			else
				pendingNotice = "⚙️ Gamepass da montaria ainda não configurado (coloque o ID no módulo Data)."
			end
		end
	end)
end

------------------------------------------------------------------
-- Barra de botões
------------------------------------------------------------------
button(bar, {Size = UDim2.fromOffset(115, 54), Text = "🎒 Inventário"}, function()
	openPage("inv", "🎒 Inventário")
end)
button(bar, {Size = UDim2.fromOffset(115, 54), Text = "🛒 Loja"}, function()
	openPage("shop", "🛒 Loja")
end)
button(bar, {Size = UDim2.fromOffset(115, 54), Text = "📖 Coleção"}, function()
	openPage("col", "📖 Coleção")
end)
local lockButton = button(bar, {Size = UDim2.fromOffset(115, 54), Text = "🔒 Trancar", BackgroundColor3 = Color3.fromRGB(150, 60, 40)}, function()
	LockBase:FireServer()
end)
button(bar, {Size = UDim2.fromOffset(115, 54), Text = "🎟️ Códigos"}, function()
	openPage("code", "🎟️ Códigos")
end)
button(bar, {Size = UDim2.fromOffset(115, 54), Text = "🪽 Montarias", BackgroundColor3 = Color3.fromRGB(90, 60, 160)}, function()
	openPage("mount", "🪽 Montarias Míticas")
end)

------------------------------------------------------------------
-- Notificações
------------------------------------------------------------------
local notifToken = 0
local function showNotif(text, kind)
	notifToken += 1
	local mine = notifToken
	notif.Text = text
	if kind == "success" then
		notif.TextColor3 = Color3.fromRGB(120, 255, 140)
	elseif kind == "fail" then
		notif.TextColor3 = Color3.fromRGB(255, 120, 120)
	else
		notif.TextColor3 = Color3.fromRGB(255, 230, 120)
	end
	notif.TextTransparency = 0
	notif.BackgroundTransparency = 0.2
	task.delay(3.5, function()
		if mine == notifToken then
			TweenService:Create(notif, TweenInfo.new(0.5), {TextTransparency = 1, BackgroundTransparency = 1}):Play()
		end
	end)
end
Notify.OnClientEvent:Connect(showNotif)

-- aviso de gamepass sem ID configurado
for key, btn in pairs(passButtons) do
	local gp = Data.GamePasses[key]
	if not (gp.id and gp.id > 0) then
		btn.MouseButton1Click:Connect(function()
			showNotif("⚙️ Gamepass ainda não configurado (coloque o ID no módulo Data).", "info")
		end)
	end
end

------------------------------------------------------------------
-- Esconder o "Roubar" nas próprias criaturas
------------------------------------------------------------------
local plotsFolder = workspace:WaitForChild("Plots")
local function checkPrompt(obj)
	if obj:IsA("ProximityPrompt") and obj.Name == "StealPrompt" then
		local body = obj.Parent
		if body and body:GetAttribute("OwnerId") == player.UserId then
			obj.Enabled = false
		end
	end
end
for _, d in ipairs(plotsFolder:GetDescendants()) do
	checkPrompt(d)
end
plotsFolder.DescendantAdded:Connect(checkPrompt)

------------------------------------------------------------------
-- Barreiras das fases (só para você)
------------------------------------------------------------------
local barrierFolder = Instance.new("Folder")
barrierFolder.Name = "MyBarriers"
barrierFolder.Parent = workspace
local barrierSig = ""

local function makeBarrier(zoneId, along, text, onTrigger)
	local d = Data.ZoneDir(zoneId)
	local p = Data.ZonePoint(zoneId, along, 0)
	local wall = Instance.new("Part")
	wall.Anchored = true
	wall.CanCollide = false
	wall.Size = Vector3.new(MAP.Width, 300, 1.5)
	wall.CFrame = CFrame.lookAt(p + Vector3.new(0, 150, 0), p + Vector3.new(0, 150, 0) + d)
	wall.Color = Color3.fromRGB(255, 60, 60)
	wall.Material = Enum.Material.Neon
	wall.Transparency = 0.82
	wall.Parent = barrierFolder

	local pp = Data.ZonePoint(zoneId, along - 3, 0)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.Transparency = 1
	holder.Size = Vector3.new(4, 4, 4)
	holder.Position = pp + Vector3.new(0, 4, 0)
	holder.Parent = barrierFolder

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, 50)
	gui.StudsOffset = Vector3.new(0, 5, 0)
	gui.MaxDistance = 120
	gui.Parent = holder
	label(gui, {Size = UDim2.fromScale(1, 1), Text = text, TextStrokeTransparency = 0})

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Desbloquear"
	prompt.ObjectText = text
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 16
	prompt.RequiresLineOfSight = false
	prompt.Parent = holder
	prompt.Triggered:Connect(onTrigger)
end

rebuildBarriers = function(s)
	local sig = ""
	for zoneId in pairs(Data.Zones) do
		sig ..= zoneId .. tostring(s.zones[zoneId]) .. tostring(s.phases and s.phases[zoneId]) .. ";"
	end
	if sig == barrierSig then
		return
	end
	barrierSig = sig
	barrierFolder:ClearAllChildren()
	for zoneId, zone in pairs(Data.Zones) do
		if not s.zones[zoneId] then
			makeBarrier(zoneId, 0, string.format("🔒 %s • 💰 %s", zone.name, fmt(zone.price)), function()
				UnlockZone:FireServer(zoneId)
			end)
		else
			local ph = (s.phases and s.phases[zoneId]) or 1
			if ph < MAP.Phases then
				makeBarrier(zoneId, ph * MAP.PhaseLength, string.format("🔒 Fase %d • 💰 %s", ph + 1, fmt(Data.PhaseCost(zoneId, ph + 1))), function()
					UnlockPhase:FireServer(zoneId)
				end)
			end
		end
	end
end

------------------------------------------------------------------
-- Animação da roleta
------------------------------------------------------------------
local spinFrame = make("Frame", {
	Size = UDim2.fromOffset(420, 200), Position = UDim2.new(0.5, -210, 0.5, -100),
	BackgroundColor3 = Color3.fromRGB(20, 15, 35), BackgroundTransparency = 0.05, Visible = false, ZIndex = 10,
}, gui)
corner(spinFrame, 16)
make("UIStroke", {Color = Color3.fromRGB(255, 210, 60), Thickness = 3}, spinFrame)
local spinTitle = label(spinFrame, {Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 8), Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 210, 60), ZIndex = 11})
local spinName = label(spinFrame, {Size = UDim2.new(1, -20, 0, 70), Position = UDim2.fromOffset(10, 50), Font = Enum.Font.GothamBlack, ZIndex = 11})
local spinInfo = label(spinFrame, {Size = UDim2.new(1, -20, 0, 50), Position = UDim2.fromOffset(10, 130), Font = Enum.Font.Gotham, ZIndex = 11})

SpinResult.OnClientEvent:Connect(function(r)
	local pool = {}
	for id, c in pairs(Data.Creatures) do
		if c.zone == r.zone or c.zone == "*" then
			table.insert(pool, id)
		end
	end
	spinTitle.Text = "🎰 Roleta • " .. Data.Zones[r.zone].name
	spinInfo.Text = ""
	spinFrame.Visible = true
	local delay = 0.05
	while delay < 0.32 do
		local id = pool[math.random(1, #pool)]
		local c = Data.Creatures[id]
		spinName.Text = c.name
		spinName.TextColor3 = Data.Rarities[c.rarity].color
		task.wait(delay)
		delay *= 1.12
	end
	local c = Data.Creatures[r.id]
	local prefix = (r.mutation ~= "Normal") and (r.mutation .. " ") or ""
	spinName.Text = prefix .. c.name
	spinName.TextColor3 = Data.Rarities[r.rarity].color
	spinInfo.Text = string.format('<font color="#%s">%s</font> • Nv %d • <font color="#7CFF8C">+%s/s</font>', Data.Rarities[r.rarity].color:ToHex(), Data.RarityNames[r.rarity], r.level, fmt(r.income))
	task.wait(2.5)
	spinFrame.Visible = false
end)

------------------------------------------------------------------
-- Voo nas montarias
------------------------------------------------------------------
local flight = nil
local upHeld, downHeld = false, false

local flyButtons = make("Frame", {Size = UDim2.fromOffset(70, 150), Position = UDim2.new(1, -90, 1, -250), BackgroundTransparency = 1, Visible = false}, gui)
local upBtn = button(flyButtons, {Size = UDim2.fromOffset(70, 70), Text = "⬆️", BackgroundColor3 = Color3.fromRGB(70, 50, 130)})
local downBtn = button(flyButtons, {Size = UDim2.fromOffset(70, 70), Position = UDim2.fromOffset(0, 80), Text = "⬇️", BackgroundColor3 = Color3.fromRGB(70, 50, 130)})
upBtn.MouseButton1Down:Connect(function() upHeld = true end)
upBtn.MouseButton1Up:Connect(function() upHeld = false end)
upBtn.MouseLeave:Connect(function() upHeld = false end)
downBtn.MouseButton1Down:Connect(function() downHeld = true end)
downBtn.MouseButton1Up:Connect(function() downHeld = false end)
downBtn.MouseLeave:Connect(function() downHeld = false end)

local function stopFlight()
	if flight then
		for _, o in ipairs({flight.lv, flight.ao, flight.att}) do
			if o then
				o:Destroy()
			end
		end
		if flight.hum and flight.hum.Parent then
			flight.hum.PlatformStand = false
			flight.hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
	flight = nil
	flyButtons.Visible = false
end

local function startFlight(speed)
	stopFlight()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then
		return
	end
	local att = Instance.new("Attachment")
	att.Name = "FlyAttachment"
	att.Parent = hrp
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = math.huge
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = Vector3.zero
	lv.Parent = hrp
	local ao = Instance.new("AlignOrientation")
	ao.Attachment0 = att
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.MaxTorque = math.huge
	ao.Responsiveness = 12
	ao.MaxAngularVelocity = 8
	ao.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z))
	ao.Parent = hrp
	hum.PlatformStand = true
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	flight = {lv = lv, ao = ao, att = att, hum = hum, hrp = hrp, speed = speed or 70}
	flyButtons.Visible = UserInputService.TouchEnabled
end

-- montaria corredora (Onça): fica mais alta, corre e pula muito
local groundMount = nil
local function stopGround()
	if groundMount and groundMount.hum.Parent then
		groundMount.hum.HipHeight = groundMount.hip
		groundMount.hum.WalkSpeed = groundMount.walk
		groundMount.hum.UseJumpPower = groundMount.useJP
		groundMount.hum.JumpPower = groundMount.jp
	end
	groundMount = nil
end

local function startGround(speed)
	stopGround()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	groundMount = {hum = hum, hip = hum.HipHeight, walk = hum.WalkSpeed, useJP = hum.UseJumpPower, jp = hum.JumpPower}
	hum.HipHeight += 5
	hum.WalkSpeed = speed or 48
	hum.UseJumpPower = true
	hum.JumpPower = 70
end

MountState.OnClientEvent:Connect(function(mountId, speed, mode)
	if mountId and mode == "ground" then
		stopFlight()
		startGround(speed)
	elseif mountId then
		stopGround()
		startFlight(speed)
	else
		stopFlight()
		stopGround()
	end
end)

player.CharacterAdded:Connect(function()
	stopFlight()
	groundMount = nil
end)

RunService.RenderStepped:Connect(function()
	if not flight then
		return
	end
	if not flight.hrp.Parent then
		stopFlight()
		return
	end
	local moveDir = flight.hum.MoveDirection
	local vertical = 0
	if upHeld or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		vertical += 1
	end
	if downHeld or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
		vertical -= 1
	end
	local speed = flight.speed
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
		speed *= 1.8
	end
	local target = moveDir * speed + Vector3.new(0, vertical * speed * 0.6, 0)
	flight.lv.VectorVelocity = flight.lv.VectorVelocity:Lerp(target, 0.15)
	if moveDir.Magnitude > 0.1 then
		flight.ao.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(moveDir.X, 0, moveDir.Z))
	end
end)

------------------------------------------------------------------
-- Atualização do estado
------------------------------------------------------------------
local function rebuildInventory(s)
	local sig = tostring(s.slots)
	for _, st in ipairs(s.stacks) do
		sig ..= st.id .. st.mutation .. (st.evo or 0) .. st.count .. ";"
	end
	if sig == invSignature then
		return
	end
	invSignature = sig
	for _, c in ipairs(invList:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
	label(invList, {Size = UDim2.new(1, -8, 0, 24), LayoutOrder = 0, Font = Enum.Font.Gotham, Text = string.format("Base: %d/%d espaços • as 3 melhores te seguem!", s.used, s.slots)})
	if #s.stacks == 0 then
		label(invList, {Size = UDim2.new(1, -8, 0, 24), LayoutOrder = 1, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(170, 170, 170), Text = "Nenhuma criatura ainda. Vá capturar!"})
	end
	for i, st in ipairs(s.stacks) do
		local info = Data.Creatures[st.id]
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 46), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(40, 40, 55)}, invList)
		corner(row, 8)
		local prefix = (st.mutation ~= "Normal") and (st.mutation .. " ") or ""
		local evo = st.evo or 0
		local stars = (evo > 0) and (' <font color="#FFD700">' .. string.rep("★", evo) .. "</font>") or ""
		local canEvolve = st.count >= 3 and evo < Data.MaxEvo
		label(row, {
			Size = UDim2.new(1, canEvolve and -250 or -170, 1, -8), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Left,
			Text = string.format('<font color="#%s">●</font> %s%s%s x%d  <font color="#7CFF8C">+%s/s</font>', Data.Rarities[info.rarity].color:ToHex(), prefix, info.name, stars, st.count, fmt(st.income)),
		})
		if canEvolve then
			button(row, {Size = UDim2.fromOffset(76, 36), Position = UDim2.new(1, -244, 0, 5), Text = "🌟 Evoluir", BackgroundColor3 = Color3.fromRGB(120, 60, 180)}, function()
				EvolveRemote:FireServer(st.id, st.mutation, evo)
			end)
		end
		button(row, {Size = UDim2.fromOffset(80, 36), Position = UDim2.new(1, -164, 0, 5), Text = "💸 " .. fmt(st.sell), BackgroundColor3 = Color3.fromRGB(150, 110, 20)}, function()
			SellItem:FireServer(st.id, st.mutation, evo)
		end)
		button(row, {Size = UDim2.fromOffset(74, 36), Position = UDim2.new(1, -80, 0, 5), Text = "🎁 Doar"}, function()
			GiftItem:FireServer(st.id, st.mutation, evo)
		end)
	end
end

StateUpdate.OnClientEvent:Connect(function(s)
	lastState = s
	if pendingNotice then
		showNotif(pendingNotice, "info")
		pendingNotice = nil
	end
	for id, btn in pairs(mountButtons) do
		local m = Data.Mounts[id]
		if s.mounted == id then
			btn.Text = string.format("%s\n<font color=\"#7CFF8C\">✔ Montado — clique para descer</font>", m.name)
		elseif s.mounts and s.mounts[id] then
			btn.Text = string.format("%s (velocidade %d)\n<font color=\"#7CFF8C\">Clique para montar e %s</font>", m.name, m.speed, (m.mode == "fly") and "voar" or "correr")
		else
			btn.Text = string.format("%s (velocidade %d)\n<font color=\"#FFD700\">Comprar por %d Robux</font>", m.name, m.speed, m.robux)
		end
	end
	rebuildBarriers(s)
	if s.level then
		local span = math.max(1, s.xpNext - s.xpThis)
		levelFill.Size = UDim2.fromScale(math.clamp((s.xp - s.xpThis) / span, 0, 1), 1)
		levelText.Text = string.format("⭐ Nv %d • %s  (%d/%d XP)", s.level, Data.TitleFor(s.level), s.xp - s.xpThis, span)
	end
	if s.quests then
		for i, q in ipairs(s.quests) do
			if questLines[i] then
				if q.done then
					questLines[i].Text = string.format('<font color="#7CFF8C">✔ %s</font>', q.text)
				else
					questLines[i].Text = string.format('%s <font color="#FFD700">%d/%d</font> <font color="#AAAAAA">(💰%s)</font>', q.text, q.progress, q.goal, fmt(q.reward))
				end
			end
		end
	end
	coinsLabel.Text = "💰 " .. fmt(s.coins)
	infoLabel.Text = string.format("+%s/s • x%.1f • Base %d/%d • %d capturas", fmt(s.income), s.multiplier, s.used, s.slots, s.captures)

	for id, btn in pairs(boxButtons) do
		local box = Data.Boxes[id]
		local status
		if s.equipped == id then
			status = '<font color="#7CFF8C">✔ Equipada</font>'
		elseif s.owned[id] then
			status = "Clique para equipar"
		else
			status = '<font color="#FFD700">💰 ' .. fmt(box.price) .. "</font>"
		end
		btn.Text = string.format("%s (poder x%.1f)  —  %s", box.name, box.power, status)
		btn.BackgroundColor3 = (s.equipped == id) and GREEN or BTN
	end

	for id, btn in pairs(zoneButtons) do
		local zone = Data.Zones[id]
		if s.zones[id] then
			local ph = (s.phases and s.phases[id]) or 1
			if ph >= MAP.Phases then
				btn.Text = string.format("%s (x%d) — <font color=\"#7CFF8C\">✔ Fase %d/%d completa</font>", zone.name, zone.mult, ph, MAP.Phases)
			else
				btn.Text = string.format("%s (x%d) — Fase %d/%d • <font color=\"#FFD700\">próxima 💰 %s</font>", zone.name, zone.mult, ph, MAP.Phases, fmt(Data.PhaseCost(id, ph + 1)))
			end
			btn.BackgroundColor3 = GREEN
		else
			btn.Text = string.format("%s (renda x%d)  —  <font color=\"#FFD700\">🔒 %s</font>", zone.name, zone.mult, fmt(zone.price))
			btn.BackgroundColor3 = BTN
		end
	end

	rebirthButton.Text = string.format("Rebirth %d → %d  (custa %s)\nZera tudo, mas ganha +%d%% de moedas para sempre",
		s.rebirths, s.rebirths + 1, fmt(s.rebirthCost), math.floor(Data.Settings.RebirthBonus * 100))

	for key, btn in pairs(passButtons) do
		local gp = Data.GamePasses[key]
		if s.passes[key] then
			btn.Text = string.format("%s — %s  —  <font color=\"#7CFF8C\">✔ Ativo</font>", gp.name, gp.desc)
		else
			btn.Text = string.format("%s — %s  —  Comprar", gp.name, gp.desc)
		end
	end

	if s.lockLeft > 0 then
		lockButton.Text = string.format("🔒 %ds", s.lockLeft)
	elseif s.lockCooldown > 0 then
		lockButton.Text = string.format("⏳ %ds", s.lockCooldown)
	else
		lockButton.Text = "🔒 Trancar"
	end

	if s.carrying then
		carryLabel.Visible = true
		carryLabel.Text = "🏃 Carregando " .. s.carrying .. " — leve até a SUA base!"
	else
		carryLabel.Visible = false
	end

	for id, lbl in pairs(colEntries) do
		local info = Data.Creatures[id]
		local hex = Data.Rarities[info.rarity].color:ToHex()
		local n = s.counts[id] or 0
		if n > 0 then
			lbl.Text = string.format('<font color="#%s">●</font> %s <font color="#AAAAAA">(%s)</font> x%d', hex, info.name, Data.RarityNames[info.rarity], n)
			lbl.TextColor3 = Color3.new(1, 1, 1)
		else
			lbl.Text = string.format('<font color="#%s">●</font> ??? <font color="#777777">(%s • %s)</font>', hex, Data.RarityNames[info.rarity], info.element)
			lbl.TextColor3 = Color3.fromRGB(150, 150, 150)
		end
	end

	rebuildInventory(s)
end)

------------------------------------------------------------------
-- Banner do evento
------------------------------------------------------------------
task.spawn(function()
	while true do
		local kind = ReplicatedStorage:GetAttribute("Event")
		local ends = ReplicatedStorage:GetAttribute("EventEnds") or 0
		if kind and kind ~= "" then
			local left = math.max(0, ends - os.time())
			eventBanner.Visible = true
			if kind == "rainbow" then
				eventBanner.Text = string.format("🌈 EVENTO ARCO-ÍRIS — %d:%02d", left // 60, left % 60)
			else
				eventBanner.Text = string.format("⭐ CHUVA DE LENDÁRIOS — %d:%02d", left // 60, left % 60)
			end
		else
			eventBanner.Visible = false
		end
		task.wait(1)
	end
end)

------------------------------------------------------------------
-- Efeitos de captura / nível / chefão
------------------------------------------------------------------
local flash = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, ZIndex = 20}, gui)
gui.IgnoreGuiInset = false

CaptureFX.OnClientEvent:Connect(function(pos, rarity, big)
	local color = Data.Rarities[rarity] and Data.Rarities[rarity].color or Color3.new(1, 1, 1)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.Position = pos
	holder.Parent = workspace
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(big and 1.6 or 0.8, 0)
	e.Speed = NumberRange.new(big and 18 or 10, big and 30 or 16)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Rate = 0
	e.Parent = holder
	e:Emit(big and 80 or 30)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = big and 30 or 14
	light.Brightness = 3
	light.Parent = holder
	TweenService:Create(light, TweenInfo.new(0.8), {Brightness = 0}):Play()
	game:GetService("Debris"):AddItem(holder, 1.5)
	if big then
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.5
		TweenService:Create(flash, TweenInfo.new(0.6), {BackgroundTransparency = 1}):Play()
	end
end)

task.spawn(function()
	while true do
		local name = ReplicatedStorage:GetAttribute("BossName")
		if name and name ~= "" then
			local hp = ReplicatedStorage:GetAttribute("BossHP") or 0
			local maxHP = math.max(1, ReplicatedStorage:GetAttribute("BossMax") or 1)
			local left = math.max(0, (ReplicatedStorage:GetAttribute("BossEnds") or 0) - os.time())
			bossBanner.Visible = true
			bossText.Text = string.format("👑 %s • %s • %d:%02d", name, ReplicatedStorage:GetAttribute("BossZone") or "", left // 60, left % 60)
			bossFill.Size = UDim2.new((1 - 12 / 420) * hp / maxHP, 0, 0, 10)
		else
			bossBanner.Visible = false
		end
		task.wait(0.25)
	end
end)

------------------------------------------------------------------
-- Animação das criaturas (pulo, flutuar, arco-íris)
------------------------------------------------------------------
local animCache = setmetatable({}, {__mode = "k"})
local camPos = Vector3.zero

local function track(root)
	local info = animCache[root]
	if info then
		return info
	end
	local core = root:FindFirstChild("Core")
	local hop = core and core:FindFirstChild("Hop")
	if not hop then
		return nil
	end
	local mains = {}
	if root:GetAttribute("Rainbow") then
		for _, d in ipairs(core:GetChildren()) do
			if d:IsA("BasePart") and d:GetAttribute("Main") then
				table.insert(mains, d)
			end
		end
	end
	info = {
		hop = hop,
		u = root:GetAttribute("U") or 1,
		float = root:GetAttribute("Float"),
		phase = math.random() * 10,
		mains = mains,
	}
	animCache[root] = info
	return info
end

local function animateFolder(folder, speed, amp, t)
	for _, root in ipairs(folder:GetChildren()) do
		if root:IsA("BasePart") and (root.Position - camPos).Magnitude < 160 then
			local info = track(root)
			if info then
				local y, tilt
				if info.float then
					y = (math.sin(t * 2 + info.phase) * 0.5 + 0.5) * 0.6 * info.u
					tilt = math.sin(t * 1.5 + info.phase) * 0.08
				else
					y = math.abs(math.sin(t * speed + info.phase)) * amp * info.u
					tilt = math.sin(t * speed * 2 + info.phase) * 0.06
				end
				info.hop.C0 = CFrame.new(0, y, 0) * CFrame.Angles(0, 0, tilt)
				if #info.mains > 0 then
					local c = Color3.fromHSV((t * 0.25 + info.phase) % 1, 0.7, 1)
					for _, part in ipairs(info.mains) do
						part.Color = c
					end
				end
			end
		end
	end
end

local creaturesF = workspace:WaitForChild("Creatures")
local followersF = workspace:WaitForChild("Followers")
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	camPos = workspace.CurrentCamera.CFrame.Position
	animateFolder(creaturesF, 6, 0.35, t)
	animateFolder(followersF, 9, 0.45, t)
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		local disp = plot:FindFirstChild("Display")
		if disp then
			animateFolder(disp, 2.5, 0.12, t)
		end
	end
end)

RequestState:FireServer()
