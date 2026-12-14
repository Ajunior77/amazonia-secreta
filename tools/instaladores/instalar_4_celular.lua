-- Pacote 4: MobileUI v2 (tela do celular mais limpa). Guarda copia da v1 no ServerStorage.
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SS = game:GetService("ServerStorage")
local m = SPS:FindFirstChild("MobileUI")
assert(m, "MobileUI nao achado")
if not SS:FindFirstChild("MobileUI_v1_backup") then
	local b = m:Clone()
	b.Name = "MobileUI_v1_backup"
	b.Disabled = true
	b.Parent = SS
end
m.Source = [====[
-- MobileUI v2: tela sempre deitada + caixas menores + setas para minimizar
-- v2 (celular): topo só com moedas, missões/recursos começam fechados, barra só com ícones + menu ☰
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

pg.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

local cam = workspace.CurrentCamera
local v = cam.ViewportSize
local SMALL = UIS.TouchEnabled and math.min(v.X, v.Y) < 600
local S = SMALL and 0.6 or 0.85 -- escala das caixas de mensagem/aviso
local SB = SMALL and 0.72 or 1  -- escala da barra de botões

local function isSize(o, w, h)
	return o:IsA("GuiObject") and o.Size.X.Scale == 0 and o.Size.Y.Scale == 0
		and o.Size.X.Offset == w and o.Size.Y.Offset == h
end
local function find(gui, w, h)
	if not gui then return nil end
	for _, c in ipairs(gui:GetChildren()) do
		if isSize(c, w, h) then return c end
	end
end
local function scale(o, s)
	if not o then return end
	local u = o:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	u.Scale = s
	u.Parent = o
end

local catch = pg:WaitForChild("CatchUI", 20)
local farm = pg:WaitForChild("FarmUI", 10)
local arena = pg:WaitForChild("ArenaUI", 10)

-- CatchUI
local top = find(catch, 420, 74)
local levelBar = find(catch, 420, 22)
local quest = find(catch, 260, 150)
local boss = find(catch, 420, 46)
local event = find(catch, 420, 30)
local notif = find(catch, 600, 44)
local carry = find(catch, 460, 36)
local bar = find(catch, 760, 54)
-- FarmUI / ArenaUI
local farmBar = find(farm, 260, 74)
local hud = find(arena, 340, 210)
local arenaBanner = find(arena, 640, 90)

-- v2: no celular o topo mostra só as moedas (renda/base aparecem na tela de Cartas)
if SMALL and top then
	for _, c in ipairs(top:GetChildren()) do
		if c:IsA("TextLabel") and c.Position.Y.Offset == 44 then
			c.Visible = false
		end
	end
	top.Size = UDim2.fromOffset(300, 46)
end
if SMALL and levelBar then
	levelBar.Size = UDim2.fromOffset(300, 18)
end

-- pilha central no topo, menor
local y = 4
for _, o in ipairs({top, levelBar, boss, event, notif}) do
	if o then
		local h = o.Size.Y.Offset
		scale(o, S)
		o.AnchorPoint = Vector2.new(0.5, 0)
		o.Position = UDim2.new(0.5, 0, 0, y)
		y = y + math.floor(h * S) + 3
	end
end
-- esquerda: fazenda em cima, missões embaixo
if farmBar then
	scale(farmBar, S)
	farmBar.AnchorPoint = Vector2.new(0, 0)
	farmBar.Position = UDim2.new(0, 6, 0.5, math.floor(-142 * S))
end
if quest then
	scale(quest, S)
	quest.AnchorPoint = Vector2.new(0, 0)
	quest.Position = UDim2.new(0, 6, 0.5, math.floor(-60 * S))
end
if hud then
	scale(hud, S)
	hud.AnchorPoint = Vector2.new(1, 0.5)
	hud.Position = UDim2.new(1, -6, 0.5, 0)
end
if arenaBanner then
	scale(arenaBanner, S)
	arenaBanner.AnchorPoint = Vector2.new(0.5, 0)
	arenaBanner.Position = UDim2.new(0.5, 0, 0.3, 0)
end
if carry then
	scale(carry, S)
	carry.AnchorPoint = Vector2.new(0.5, 1)
	carry.Position = UDim2.new(0.5, 0, 1, math.floor(-70 * SB))
end
if bar and SB ~= 1 then
	scale(bar, SB)
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -6)
end

-- Setas para minimizar
local tg = Instance.new("ScreenGui")
tg.Name = "MinimizarUI"
tg.ResetOnSpawn = false
tg.DisplayOrder = 50
tg.Parent = pg

local toggles = {}
local function makeToggle(frames, openText, closedText, place, startClosed)
	local list = {}
	for _, f in ipairs(frames) do if f then table.insert(list, f) end end
	if #list == 0 then return end
	local t = {frames = list, muted = false, want = {}}
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(SMALL and 30 or 34, SMALL and 30 or 34)
	btn.BackgroundColor3 = Color3.fromRGB(25, 25, 40)
	btn.BackgroundTransparency = 0.2
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBlack
	btn.TextScaled = true
	btn.AutoButtonColor = true
	btn.ZIndex = 50
	local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = btn
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, 6) p.PaddingBottom = UDim.new(0, 6)
	p.PaddingLeft = UDim.new(0, 6) p.PaddingRight = UDim.new(0, 6)
	p.Parent = btn
	btn.Parent = tg
	t.btn = btn

	local function refresh()
		local any = false
		for _, f in ipairs(list) do
			if t.muted then
				if f.Visible then t.want[f] = true f.Visible = false end
			else
				t.want[f] = f.Visible
			end
			if t.want[f] then any = true end
		end
		btn.Visible = any
		btn.Text = t.muted and closedText or openText
	end
	t.refresh = refresh
	for _, f in ipairs(list) do t.want[f] = f.Visible end
	btn.MouseButton1Click:Connect(function()
		if not t.muted then
			for _, f in ipairs(list) do t.want[f] = f.Visible f.Visible = false end
			t.muted = true
		else
			t.muted = false
			for _, f in ipairs(list) do f.Visible = t.want[f] end
		end
		refresh()
	end)
	t.place = place
	if startClosed then
		for _, f in ipairs(list) do t.want[f] = true f.Visible = false end
		t.muted = true
	end
	refresh()
	table.insert(toggles, t)
end

-- topo (moedas + nível)
makeToggle({top, levelBar}, "▲", "▼", function(t)
	local a, s = top.AbsolutePosition, top.AbsoluteSize
	if t.muted then return Vector2.new(cam.ViewportSize.X / 2 - 15, 4) end
	return Vector2.new(a.X + s.X + 4, a.Y)
end)
-- avisos (chefão, evento, notificações)
makeToggle({boss, event, notif}, "🔔", "🔕", function(t)
	local f = top or boss
	local a, s = f.AbsolutePosition, f.AbsoluteSize
	return Vector2.new(a.X - 38, a.Y)
end)
-- missões
if quest then
	makeToggle({quest}, "◀", "▶", function(t)
		local a, s = quest.AbsolutePosition, quest.AbsoluteSize
		if t.muted then return Vector2.new(4, a.Y) end
		return Vector2.new(a.X + s.X + 4, a.Y)
	end, SMALL)
end
-- recursos da fazenda
if farmBar then
	makeToggle({farmBar}, "◀", "▶", function(t)
		local a, s = farmBar.AbsolutePosition, farmBar.AbsoluteSize
		if t.muted then return Vector2.new(4, a.Y) end
		return Vector2.new(a.X + s.X + 4, a.Y)
	end, SMALL)
end
-- placar da arena
if hud then
	makeToggle({hud}, "▶", "◀", function(t)
		local a, s = hud.AbsolutePosition, hud.AbsoluteSize
		if t.muted then return Vector2.new(cam.ViewportSize.X - 38, a.Y) end
		return Vector2.new(a.X - 38, a.Y)
	end)
end

RunService.RenderStepped:Connect(function()
	for _, t in ipairs(toggles) do
		t.refresh()
		if t.btn.Visible then
			local pos = t.place(t)
			t.btn.Position = UDim2.fromOffset(pos.X, pos.Y)
		end
	end
end)

------------------------------------------------------------------
-- v2: barra de baixo compacta no celular (ícones grandes + menu ☰)
------------------------------------------------------------------
if SMALL and bar then
	task.spawn(function()
		-- espera o botão 🃏 Cartas aparecer (CartasClient)
		for _ = 1, 30 do
			if bar:FindFirstChild("BotaoCartas") then break end
			task.wait(0.5)
		end
		local ICON = {["🃏"] = "Cartas", ["🛒"] = "Loja", ["🪽"] = "Voar", ["📖"] = "Coleção", ["🎟️"] = "Códigos", ["🔒"] = "Trancar", ["🎒"] = "Itens"}
		local MENU = {["📖"] = true, ["🎟️"] = true, ["🔒"] = true}
		local menu = Instance.new("Frame")
		menu.Name = "MenuMais"
		menu.Size = UDim2.fromOffset(210, 72)
		menu.AnchorPoint = Vector2.new(0.5, 1)
		menu.Position = UDim2.new(0.5, 0, 1, -76)
		menu.BackgroundColor3 = Color3.fromRGB(25, 25, 40)
		menu.BackgroundTransparency = 0.1
		menu.Visible = false
		menu.Parent = bar.Parent
		local mc = Instance.new("UICorner") mc.CornerRadius = UDim.new(0, 12) mc.Parent = menu
		local ml = Instance.new("UIListLayout")
		ml.FillDirection = Enum.FillDirection.Horizontal
		ml.Padding = UDim.new(0, 6)
		ml.HorizontalAlignment = Enum.HorizontalAlignment.Center
		ml.VerticalAlignment = Enum.VerticalAlignment.Center
		ml.Parent = menu
		local function emojiOf(b)
			local t = b.Text
			for e in pairs(ICON) do
				if string.sub(t, 1, #e) == e then return e end
			end
		end
		local function compact(b, e, size)
			b.Size = UDim2.fromOffset(size, size)
			b.TextWrapped = true
			local function apply()
				local e2 = emojiOf(b) or e
				local word = ICON[e2] or ""
				if e2 == "🔒" and not string.find(b.Text, "Trancar", 1, true) then
					word = "Trancada"
				end
				local want = e2 .. "\n" .. word
				if b.Text ~= want then
					b:SetAttribute("TextoOriginal", b.Text)
					b.Text = want
				end
			end
			apply()
			b:GetPropertyChangedSignal("Text"):Connect(function()
				if not string.find(b.Text, "\n", 1, true) then apply() end
			end)
		end
		local kept = 0
		for _, b in ipairs(bar:GetChildren()) do
			if b:IsA("GuiButton") and b.Visible then
				local e = emojiOf(b)
				if e and MENU[e] then
					compact(b, e, 62)
					b.Parent = menu
					b.MouseButton1Click:Connect(function() menu.Visible = false end)
				elseif e then
					compact(b, e, 62)
					kept += 1
				end
			end
		end
		local more = Instance.new("TextButton")
		more.Name = "BotaoMenu"
		more.Size = UDim2.fromOffset(62, 62)
		more.LayoutOrder = 9999
		more.BackgroundColor3 = Color3.fromRGB(60, 60, 85)
		more.TextColor3 = Color3.new(1, 1, 1)
		more.Font = Enum.Font.GothamBold
		more.TextScaled = true
		more.Text = "☰\nMais"
		local c2 = Instance.new("UICorner") c2.CornerRadius = UDim.new(0, 10) c2.Parent = more
		more.Parent = bar
		more.MouseButton1Click:Connect(function() menu.Visible = not menu.Visible end)
		bar.Size = UDim2.fromOffset((kept + 1) * 70, 62)
		bar.AnchorPoint = Vector2.new(0.5, 1)
		bar.Position = UDim2.new(0.5, 0, 1, -6)
		scale(bar, 0.85)
		scale(menu, 0.85)
		menu.Position = UDim2.new(0.5, 0, 1, -66)
	end)
end
]====]
print("MobileUI v2: OK", #m.Source)
