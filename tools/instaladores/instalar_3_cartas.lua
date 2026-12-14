-- Pacote 3: 🃏 Cartas (servidor + tela)
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local function R(s, a, b, nome)
	local i, j = string.find(s, a, 1, true)
	assert(i, "NAO ACHEI em " .. nome .. ": " .. string.sub(a, 1, 60))
	assert(not string.find(s, a, j + 1, true), "REPETIDO em " .. nome .. ": " .. string.sub(a, 1, 40))
	return string.sub(s, 1, i - 1) .. b .. string.sub(s, j + 1)
end
local out = {}
-- Data
do
	local s = RS.Data.Source
	if string.find(s, "function Data.PickTeam", 1, true) then
		print("Data: ja")
	else
		local i = string.find(s, "\nreturn Data%s*$")
		assert(i, "fim do Data nao achado")
		out[RS.Data] = string.sub(s, 1, i) .. [====[

-- 🃏 Cartas: time equipado (até 3) -> segue o jogador e luta nas batalhas
function Data.CardKey(item)
	return item.id .. "|" .. (item.mutation or "Normal") .. "|" .. (item.evo or 0)
end
function Data.PickTeam(d, n)
	n = n or 3
	local team, used = {}, {}
	local inv = d.inventory or {}
	if type(d.team) == "table" then
		for _, key in ipairs(d.team) do
			local best, bp = nil, -1
			for i, it in ipairs(inv) do
				if not used[i] and Data.CardKey(it) == key then
					local p = Data.BattleStats(it).power
					if p > bp then
						best, bp = i, p
					end
				end
			end
			if best then
				used[best] = true
				table.insert(team, inv[best])
			end
			if #team >= n then
				break
			end
		end
	end
	if #team < n then
		local rest = {}
		for i, it in ipairs(inv) do
			if not used[i] then
				table.insert(rest, it)
			end
		end
		table.sort(rest, function(a, b)
			return Data.BattleStats(a).power > Data.BattleStats(b).power
		end)
		for _, it in ipairs(rest) do
			if #team >= n then
				break
			end
			table.insert(team, it)
		end
	end
	return team
end

]====] .. string.sub(s, i + 1)
	end
end
-- GameServer
do
	local s = SSS.GameServer.Source
	if string.find(s, "Data.PickTeam", 1, true) then
		print("GameServer: ja")
	else
		s = R(s, "local top = sortedInventory(d)", "local top = Data.PickTeam(d)", "GameServer")
		s = R(s, [====[
	local sorted = table.clone(d.inventory)
	table.sort(sorted, function(a, b)
		return Data.BattleStats(a).power > Data.BattleStats(b).power
	end)
]====], "\tlocal sorted = Data.PickTeam(d)\n", "GameServer")
		out[SSS.GameServer] = s
	end
end
-- Arena
do
	local s = SSS.Arena.Source
	if string.find(s, "Data.PickTeam", 1, true) then
		print("Arena: ja")
	else
		out[SSS.Arena] = R(s, [====[
			local sorted = table.clone(d.inventory)
			table.sort(sorted, function(a, b)
				return Data.BattleStats(a).power > Data.BattleStats(b).power
			end)
]====], "\t\t\tlocal sorted = Data.PickTeam(d, #d.inventory)\n", "Arena")
	end
end
-- Aventura
do
	local s = SSS.Aventura.Source
	if string.find(s, "handlers.cartas", 1, true) then
		print("Aventura: ja")
	else
		s = R(s, [====[
	local sorted = table.clone(d.inventory)
	table.sort(sorted, function(a, b)
		return Data.BattleStats(a).power > Data.BattleStats(b).power
	end)
]====], "\tlocal sorted = Data.PickTeam(d)\n", "Aventura")
		s = R(s, [====[
------------------------------------------------------------------
-- Inicialização
]====], [====[
function handlers.cartas(player, d)
	local byKey, cards = {}, {}
	for _, it in ipairs(d.inventory) do
		local key = Data.CardKey(it)
		local power = math.floor(Data.BattleStats(it).power * 10)
		local c = byKey[key]
		if not c then
			c = {key = key, id = it.id, mutation = it.mutation or "Normal", evo = it.evo or 0, count = 0, power = power, level = it.level or 1, income = Data.ItemIncome(it), sell = Data.SellPrice(it)}
			byKey[key] = c
			table.insert(cards, c)
		end
		c.count += 1
		if power > c.power then
			c.power = power
			c.level = it.level or 1
		end
	end
	local chosen = {}
	for _, k in ipairs(type(d.team) == "table" and d.team or {}) do
		if byKey[k] and not table.find(chosen, k) then
			table.insert(chosen, k)
		end
	end
	d.team = chosen
	return {cards = cards, chosen = chosen, used = #d.inventory, slots = api.slotsFor(player), maxEvo = Data.MaxEvo or 3}
end

function handlers.equipar(player, d, key)
	if type(key) ~= "string" then
		return false
	end
	d.team = type(d.team) == "table" and d.team or {}
	local idx = table.find(d.team, key)
	if idx then
		table.remove(d.team, idx)
	else
		local exists = false
		for _, it in ipairs(d.inventory) do
			if Data.CardKey(it) == key then
				exists = true
				break
			end
		end
		if not exists then
			return false, "Carta não encontrada."
		end
		if #d.team >= 3 then
			return false, "Você já tem 3 cartas equipadas. Tire uma primeiro!"
		end
		table.insert(d.team, key)
	end
	api.inventoryChanged(player)
	return true
end

------------------------------------------------------------------
-- Inicialização
]====], "Aventura")
		out[SSS.Aventura] = s
	end
end
for sc, src in pairs(out) do
	sc.Source = src
	print(sc.Name .. ": atualizado")
end
local cc = SPS:FindFirstChild("CartasClient") or Instance.new("LocalScript")
cc.Name = "CartasClient"
cc.Source = [====[
-- CartasClient (StarterPlayerScripts, LocalScript): 🃏 criaturas como cartas, toque para equipar (até 3)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("Data"))
local Visuals = require(ReplicatedStorage:WaitForChild("Visuals"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Fn = remotes:WaitForChild("AventuraFn", 60)
if not Fn then
	warn("[CartasClient] AventuraFn não encontrado")
	return
end
local SellItem = remotes:WaitForChild("SellItem")
local GiftItem = remotes:WaitForChild("GiftItem")
local Evolve = remotes:FindFirstChild("Evolve")
local StateUpdate = remotes:WaitForChild("StateUpdate")

local fmt = Data.Format
local cam = workspace.CurrentCamera
local SMALL = UserInputService.TouchEnabled and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 600

local RAR_NAME = {Common = "Comum", Rare = "Rara", Epic = "Épica", Legendary = "Lendária", Mythic = "Mítica", Secret = "Secreta"}
local ZONE_ICON = {GrassZone = "🌳", IceZone = "❄️", FireZone = "🔥", DesertZone = "🏜️", SwampZone = "🌊", CrystalZone = "💎", PantanalZone = "🌾", SkyZone = "☁️"}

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

local gui = make("ScreenGui", {Name = "CartasUI", ResetOnSpawn = false, DisplayOrder = 22, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = false}, player:WaitForChild("PlayerGui"))

------------------------------------------------------------------
-- Painel
------------------------------------------------------------------
local panel = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = SMALL and UDim2.new(0.94, 0, 0.92, 0) or UDim2.fromOffset(700, 500),
	BackgroundColor3 = Color3.fromRGB(24, 22, 40), Visible = false, ZIndex = 30}, gui)
corner(panel, 16)
make("UIStroke", {Color = Color3.fromRGB(255, 210, 90), Thickness = 3}, panel)
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(40, 32, 70), Color3.fromRGB(18, 18, 30)), Rotation = 90}, panel)

local HEAD = SMALL and 30 or 38
label(panel, {Size = UDim2.new(0.5, 0, 0, HEAD), Position = UDim2.fromOffset(12, 6), Text = "🃏 Minhas Cartas", Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31})
local closeBtn = button(panel, {Size = UDim2.fromOffset(HEAD, HEAD), Position = UDim2.new(1, -HEAD - 8, 0, 6), Text = "X", BackgroundColor3 = Color3.fromRGB(170, 50, 50), ZIndex = 31})
local teamLbl = label(panel, {Size = UDim2.new(0.5, -HEAD - 24, 0, HEAD * 0.6), Position = UDim2.new(0.5, 0, 0, 6 + HEAD * 0.2), Font = Enum.Font.GothamMedium,
	TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 230, 150), ZIndex = 31})

local hint = label(panel, {Size = UDim2.new(1, -24, 0, SMALL and 14 or 18), Position = UDim2.fromOffset(12, HEAD + 8), Font = Enum.Font.Gotham,
	Text = "Toque numa carta e aperte ⭐ EQUIPAR. As 3 equipadas te seguem e lutam por você!", TextColor3 = Color3.fromRGB(200, 200, 230), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 31})

local DETAIL_H = SMALL and 64 or 78
local gridTop = HEAD + (SMALL and 26 or 32)
local grid = make("ScrollingFrame", {Size = UDim2.new(1, -16, 1, -(gridTop + DETAIL_H + 12)), Position = UDim2.fromOffset(8, gridTop),
	BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = SMALL and 5 or 8, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 31}, panel)
local CW, CH = SMALL and 84 or 116, SMALL and 120 or 166
make("UIGridLayout", {CellSize = UDim2.fromOffset(CW, CH), CellPadding = UDim2.fromOffset(SMALL and 6 or 10, SMALL and 6 or 10), SortOrder = Enum.SortOrder.LayoutOrder,
	HorizontalAlignment = Enum.HorizontalAlignment.Center}, grid)
make("UIPadding", {PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8)}, grid)
local empty = label(grid, {Size = UDim2.fromOffset(CW * 3, 40), Text = "Nenhuma carta ainda. Vá capturar criaturas!", Font = Enum.Font.Gotham, Visible = false, ZIndex = 32})

-- barra de detalhes (embaixo)
local detail = make("Frame", {Size = UDim2.new(1, -16, 0, DETAIL_H), Position = UDim2.new(0, 8, 1, -DETAIL_H - 8), BackgroundColor3 = Color3.fromRGB(36, 34, 58), ZIndex = 31}, panel)
corner(detail, 12)
local detailText = label(detail, {Size = UDim2.new(0.42, -10, 1, -10), Position = UDim2.fromOffset(8, 5), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, ZIndex = 32,
	Text = "Escolha uma carta 👆"})
local btnArea = make("Frame", {Size = UDim2.new(0.58, -6, 1, -12), Position = UDim2.new(0.42, 0, 0, 6), BackgroundTransparency = 1, ZIndex = 32}, detail)
make("UIListLayout", {FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Center}, btnArea)
local function actBtn(text, color)
	return button(btnArea, {Size = UDim2.new(0.25, -5, 1, 0), Text = text, BackgroundColor3 = color, ZIndex = 33, Visible = false})
end
local equipBtn = actBtn("⭐ EQUIPAR", Color3.fromRGB(40, 150, 70))
local evoBtn = actBtn("🌟 Evoluir", Color3.fromRGB(120, 60, 180))
local sellBtn = actBtn("💸 Vender", Color3.fromRGB(160, 115, 20))
local giftBtn = actBtn("🎁 Doar", Color3.fromRGB(60, 90, 160))

------------------------------------------------------------------
-- Cartas
------------------------------------------------------------------
local data = nil
local cardFrames = {} -- [key] = {frame, ...}
local selected = nil
local busy = false

local function rarityColor(r)
	return (Data.Rarities[r] and Data.Rarities[r].color) or Color3.new(1, 1, 1)
end

local function makeViewport(parent, id, mutation)
	local vp = make("ViewportFrame", {Size = UDim2.new(1, -10, 0.56, 0), Position = UDim2.new(0, 5, 0, SMALL and 16 or 22), BackgroundTransparency = 1, ZIndex = 34,
		LightColor = Color3.new(1, 1, 1), Ambient = Color3.fromRGB(170, 170, 170)}, parent)
	task.spawn(function()
		local ok, model, size = pcall(Visuals.Build, id, mutation, 1)
		if not ok or not model then
			return
		end
		for _, x in ipairs(model:GetDescendants()) do
			if x:IsA("ParticleEmitter") or x:IsA("Sparkles") or x:IsA("Fire") or x:IsA("Smoke") or x:IsA("Light") or x:IsA("BillboardGui") then
				x:Destroy()
			end
		end
		model.CFrame = CFrame.new()
		model.Parent = vp
		local c = make("Camera", {FieldOfView = 40}, vp)
		local dist = (size or 3) * 2.1
		c.CFrame = CFrame.lookAt(Vector3.new(dist * 0.35, (size or 3) * 0.25, -dist), Vector3.new(0, 0, 0))
		vp.CurrentCamera = c
	end)
	return vp
end

local function cardOrder(c)
	local idx = data and table.find(data.chosen, c.key)
	if idx then
		return idx
	end
	return 10 + (100000 - math.min(99999, c.power))
end

local function styleCard(ref, c)
	local equippedIdx = data and table.find(data.chosen, c.key)
	ref.badge.Visible = equippedIdx ~= nil
	ref.badge.Text = equippedIdx and ("⭐" .. equippedIdx) or ""
	ref.stroke.Thickness = (selected == c.key) and 4 or 2.5
	ref.stroke.Color = (selected == c.key) and Color3.new(1, 1, 1) or rarityColor(Data.Creatures[c.id].rarity)
	ref.count.Text = c.count > 1 and ("x" .. c.count) or ""
	ref.power.Text = "⚔️ " .. fmt(c.power)
	ref.frame.LayoutOrder = cardOrder(c)
end

local refreshDetail -- forward

local function newCard(c)
	local info = Data.Creatures[c.id]
	local rc = rarityColor(info.rarity)
	local f = make("TextButton", {Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(30, 30, 45), ZIndex = 32}, grid)
	corner(f, 10)
	local stroke = make("UIStroke", {Color = rc, Thickness = 2.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, f)
	make("UIGradient", {Color = ColorSequence.new(rc:Lerp(Color3.new(0, 0, 0), 0.35), Color3.fromRGB(20, 20, 32)), Rotation = 90}, f)
	-- topo: raridade e bioma
	label(f, {Size = UDim2.new(1, -8, 0, SMALL and 13 or 18), Position = UDim2.fromOffset(4, 2), ZIndex = 35, TextXAlignment = Enum.TextXAlignment.Left,
		Text = string.format("%s %s", ZONE_ICON[info.zone] or "✨", RAR_NAME[info.rarity] or info.rarity), Font = Enum.Font.GothamBlack})
	makeViewport(f, c.id, c.mutation)
	local stars = (c.evo > 0) and (" " .. string.rep("★", c.evo)) or ""
	local mut = (c.mutation ~= "Normal") and (c.mutation .. " ") or ""
	label(f, {Size = UDim2.new(1, -6, 0.16, 0), Position = UDim2.new(0, 3, 0.62, 0), ZIndex = 35, Font = Enum.Font.GothamBlack,
		Text = string.format('%s%s<font color="#FFD54A">%s</font>', mut, info.name, stars)})
	local power = label(f, {Size = UDim2.new(0.62, -4, 0.14, 0), Position = UDim2.new(0, 4, 0.82, 0), ZIndex = 35, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 200, 120)})
	local count = label(f, {Size = UDim2.new(0.38, -4, 0.14, 0), Position = UDim2.new(0.62, 0, 0.82, 0), ZIndex = 35, TextXAlignment = Enum.TextXAlignment.Right})
	local badge = label(f, {Size = UDim2.fromOffset(SMALL and 30 or 40, SMALL and 20 or 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 2, 0, -4), ZIndex = 36,
		BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(255, 200, 40), TextColor3 = Color3.fromRGB(60, 30, 0), Font = Enum.Font.GothamBlack, Visible = false})
	corner(badge, 8)
	local ref = {frame = f, stroke = stroke, power = power, count = count, badge = badge, card = c}
	f.MouseButton1Click:Connect(function()
		selected = ref.card.key
		for _, r in pairs(cardFrames) do
			styleCard(r, r.card)
		end
		refreshDetail()
	end)
	return ref
end

local function findCard(key)
	if not data then
		return nil
	end
	for _, c in ipairs(data.cards) do
		if c.key == key then
			return c
		end
	end
end

refreshDetail = function()
	local c = selected and findCard(selected)
	if not c then
		detailText.Text = "Escolha uma carta 👆"
		for _, b in ipairs({equipBtn, evoBtn, sellBtn, giftBtn}) do
			b.Visible = false
		end
		return
	end
	local info = Data.Creatures[c.id]
	local mut = (c.mutation ~= "Normal") and (c.mutation .. " ") or ""
	detailText.Text = string.format('<font color="#%s">%s%s</font>%s\n<font size="12">⚔️ %s • 💰 +%s/s • Nv %d</font>', rarityColor(info.rarity):ToHex(), mut, info.name,
		c.evo > 0 and (" " .. string.rep("★", c.evo)) or "", fmt(c.power), fmt(c.income), c.level)
	local eq = table.find(data.chosen, c.key) ~= nil
	equipBtn.Visible = true
	equipBtn.Text = eq and "✖ TIRAR" or "⭐ EQUIPAR"
	equipBtn.BackgroundColor3 = eq and Color3.fromRGB(150, 60, 60) or Color3.fromRGB(40, 150, 70)
	evoBtn.Visible = Evolve ~= nil and c.count >= 3 and c.evo < (data.maxEvo or 3)
	sellBtn.Visible = true
	sellBtn.Text = "💸 " .. fmt(c.sell)
	giftBtn.Visible = true
end

local function render()
	if not data then
		return
	end
	local seen = {}
	for _, c in ipairs(data.cards) do
		seen[c.key] = true
		local ref = cardFrames[c.key]
		if not ref then
			ref = newCard(c)
			cardFrames[c.key] = ref
		end
		ref.card = c
		styleCard(ref, c)
	end
	for key, ref in pairs(cardFrames) do
		if not seen[key] then
			ref.frame:Destroy()
			cardFrames[key] = nil
		end
	end
	empty.Visible = #data.cards == 0
	local names = {}
	for _, key in ipairs(data.chosen) do
		local c = findCard(key)
		if c then
			table.insert(names, Data.Creatures[c.id].name)
		end
	end
	teamLbl.Text = string.format("⭐ Equipadas %d/3 • 🏡 %d/%d", #data.chosen, data.used, data.slots)
	if selected and not findCard(selected) then
		selected = nil
	end
	refreshDetail()
end

local function fetch()
	local ok, r = pcall(function()
		return Fn:InvokeServer("cartas")
	end)
	if ok and r then
		data = r
		render()
	end
end

local function flash(text, bad)
	hint.Text = text
	hint.TextColor3 = bad and Color3.fromRGB(255, 150, 130) or Color3.fromRGB(150, 255, 170)
	task.delay(3, function()
		hint.Text = "Toque numa carta e aperte ⭐ EQUIPAR. As 3 equipadas te seguem e lutam por você!"
		hint.TextColor3 = Color3.fromRGB(200, 200, 230)
	end)
end

equipBtn.MouseButton1Click:Connect(function()
	if busy or not selected then
		return
	end
	busy = true
	local ok, msg = Fn:InvokeServer("equipar", selected)
	if ok then
		fetch()
		local eq = data and table.find(data.chosen, selected)
		flash(eq and "⭐ Carta equipada! Ela vai te seguir e lutar com você." or "Carta tirada do time.")
	elseif msg then
		flash("⚠️ " .. msg, true)
	end
	busy = false
end)
local function withCard(fn)
	local c = selected and findCard(selected)
	if c and not busy then
		busy = true
		fn(c)
		task.wait(0.6)
		fetch()
		busy = false
	end
end
evoBtn.MouseButton1Click:Connect(function()
	withCard(function(c)
		Evolve:FireServer(c.id, c.mutation, c.evo)
	end)
end)
sellBtn.MouseButton1Click:Connect(function()
	withCard(function(c)
		SellItem:FireServer(c.id, c.mutation, c.evo)
	end)
end)
giftBtn.MouseButton1Click:Connect(function()
	withCard(function(c)
		GiftItem:FireServer(c.id, c.mutation, c.evo)
	end)
end)

local function open()
	panel.Visible = true
	fetch()
end
local function close()
	panel.Visible = false
end
closeBtn.MouseButton1Click:Connect(close)

-- atualiza quando a base muda com o painel aberto
local pending = false
StateUpdate.OnClientEvent:Connect(function()
	if panel.Visible and not pending and not busy then
		pending = true
		task.delay(0.8, function()
			pending = false
			if panel.Visible then
				fetch()
			end
		end)
	end
end)

------------------------------------------------------------------
-- Troca o botão 🎒 Inventário da barra pelo 🃏 Cartas
------------------------------------------------------------------
task.spawn(function()
	local catch = player.PlayerGui:WaitForChild("CatchUI", 30)
	if not catch then
		return
	end
	local inv
	for _ = 1, 40 do
		for _, d in ipairs(catch:GetDescendants()) do
			if d:IsA("TextButton") and d.Text == "🎒 Inventário" then
				inv = d
				break
			end
		end
		if inv then
			break
		end
		task.wait(0.5)
	end
	if not inv then
		return
	end
	local bar = inv.Parent
	-- fixa a ordem atual da barra
	local kids = {}
	for _, b in ipairs(bar:GetChildren()) do
		if b:IsA("GuiButton") then
			table.insert(kids, b)
		end
	end
	table.sort(kids, function(a, b)
		return a.AbsolutePosition.X < b.AbsolutePosition.X
	end)
	for i, b in ipairs(kids) do
		b.LayoutOrder = i * 10
	end
	local cards = inv:Clone()
	cards.Name = "BotaoCartas"
	cards.Text = "🃏 Cartas"
	cards.BackgroundColor3 = Color3.fromRGB(190, 130, 30)
	cards.LayoutOrder = inv.LayoutOrder
	cards.Parent = bar
	inv.Visible = false
	inv.Name = "BotaoInventarioAntigo"
	cards.MouseButton1Click:Connect(function()
		if panel.Visible then
			close()
		else
			open()
		end
	end)
end)

_G.AbrirCartas = open
]====]
cc.Parent = SPS
print("CartasClient: OK", #cc.Source)
