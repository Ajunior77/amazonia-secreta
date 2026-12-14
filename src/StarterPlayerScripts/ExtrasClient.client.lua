-- ExtrasClient (StarterPlayerScripts, LocalScript): botão ⭐ MAIS e telas das Sessões 1, 2, 3 e 5
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("Data"))
local X = require(ReplicatedStorage:WaitForChild("ExtrasData"))
local Ev = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ExtrasEvent", 60)
if not Ev then
	warn("[ExtrasClient] ExtrasEvent não encontrado")
	return
end

local fmt = Data.Format
local PANEL = Color3.fromRGB(25, 25, 35)
local BTN = Color3.fromRGB(50, 50, 70)
local GREEN = Color3.fromRGB(40, 140, 70)
local GOLD = Color3.fromRGB(170, 120, 20)
local RED = Color3.fromRGB(160, 50, 50)
local GREY = Color3.fromRGB(70, 70, 80)

local cam = workspace.CurrentCamera
local SMALL = UserInputService.TouchEnabled and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 600

local S = nil -- último estado do servidor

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
	make("UIPadding", {PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n), PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n)}, p)
end
local function label(parent, props)
	local base = {BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, RichText = true, TextColor3 = Color3.new(1, 1, 1), Text = ""}
	for k, v in pairs(props) do
		base[k] = v
	end
	return make("TextLabel", base, parent)
end
local function button(parent, props, onClick)
	local base = {BackgroundColor3 = BTN, Font = Enum.Font.GothamBold, TextScaled = true, RichText = true, TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = true, Text = ""}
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
local function scrolling(parent, props)
	local base = {BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y}
	for k, v in pairs(props) do
		base[k] = v
	end
	local sf = make("ScrollingFrame", base, parent)
	make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, sf)
	return sf
end
local function clear(frame)
	for _, c in ipairs(frame:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
local function send(...)
	Ev:FireServer(...)
end
local function rarityHex(r)
	return Data.Rarities[r] and Data.Rarities[r].color:ToHex() or "FFFFFF"
end
local function timeText(secs)
	secs = math.max(0, math.floor(secs))
	local d = math.floor(secs / 86400)
	local h = math.floor(secs % 86400 / 3600)
	local m = math.floor(secs % 3600 / 60)
	if d > 0 then
		return string.format("%dd %dh", d, h)
	elseif h > 0 then
		return string.format("%dh %02dmin", h, m)
	end
	return string.format("%d:%02d", m, secs % 60)
end

------------------------------------------------------------------
-- Tela
------------------------------------------------------------------
local gui = make("ScreenGui", {Name = "ExtrasUI", ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player:WaitForChild("PlayerGui"))

-- botão principal
local mainBtn = button(gui, {
	Size = UDim2.fromOffset(SMALL and 58 or 76, SMALL and 58 or 76), AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, SMALL and -95 or -150), Text = "⭐\nMAIS", BackgroundColor3 = Color3.fromRGB(150, 90, 220),
})
mainBtn:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(1, 0)
local badge = make("Frame", {Size = UDim2.fromOffset(18, 18), Position = UDim2.new(1, -16, 0, -2), BackgroundColor3 = Color3.fromRGB(255, 50, 50), Visible = false, ZIndex = 3}, mainBtn)
corner(badge, 9)

-- avisos de evento (pílulas)
local pills = make("Frame", {Size = UDim2.fromOffset(SMALL and 170 or 230, 150), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0.5, SMALL and -60 or -100), BackgroundTransparency = 1}, gui)
make("UIListLayout", {Padding = UDim.new(0, 4), VerticalAlignment = Enum.VerticalAlignment.Top, HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder}, pills)
local function pill(order, color)
	local l = label(pills, {Size = UDim2.new(1, 0, 0, SMALL and 20 or 26), LayoutOrder = order, BackgroundTransparency = 0.15, BackgroundColor3 = color, Visible = false})
	corner(l, 8)
	pad(l, 3)
	return l
end
local moonPill = pill(1, Color3.fromRGB(40, 40, 90))
local weekendPill = pill(2, Color3.fromRGB(150, 60, 160))
local boitataPill = pill(3, Color3.fromRGB(30, 80, 190))
local natalPill = pill(4, Color3.fromRGB(170, 30, 40))
local bonusPill = pill(5, Color3.fromRGB(30, 120, 70))

-- painel principal
local hub = make("Frame", {Size = UDim2.fromOffset(560, 470), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = PANEL, BackgroundTransparency = 0.03, Visible = false, ZIndex = 10}, gui)
corner(hub, 14)
make("UIScale", {Scale = SMALL and 0.66 or 1}, hub)
make("UIStroke", {Color = Color3.fromRGB(150, 90, 220), Thickness = 2}, hub)
local hubTitle = label(hub, {Size = UDim2.new(1, -70, 0, 32), Position = UDim2.fromOffset(14, 6), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "⭐ Mais"})
button(hub, {Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -44, 0, 6), Text = "X", BackgroundColor3 = RED}, function()
	hub.Visible = false
end)

local tabsFrame = make("Frame", {Size = UDim2.new(1, -20, 0, 76), Position = UDim2.fromOffset(10, 44), BackgroundTransparency = 1}, hub)
make("UIGridLayout", {CellSize = UDim2.new(0.25, -6, 0, 34), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder}, tabsFrame)
local content = make("Frame", {Size = UDim2.new(1, -20, 1, -134), Position = UDim2.fromOffset(10, 126), BackgroundTransparency = 1}, hub)

local pages, tabButtons, renderers = {}, {}, {}
local currentTab = "daily"
local function newPage(id, text, order)
	local f = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false}, content)
	pages[id] = f
	tabButtons[id] = button(tabsFrame, {Text = text, LayoutOrder = order}, function()
		currentTab = id
		for pid, p in pairs(pages) do
			p.Visible = pid == id
			tabButtons[pid].BackgroundColor3 = pid == id and Color3.fromRGB(150, 90, 220) or BTN
		end
		hubTitle.Text = text
		if id == "rank" then
			send("rankings")
		elseif id == "trade" then
			send("tradePlayers")
		end
		if renderers[id] then
			renderers[id]()
		end
	end)
	return f
end

local function openTab(id)
	hub.Visible = true
	send("state")
	currentTab = id
	hubTitle.Text = tabButtons[id] and tabButtons[id].Text or "⭐ Mais"
	for pid, p in pairs(pages) do
		p.Visible = pid == id
		tabButtons[pid].BackgroundColor3 = pid == id and Color3.fromRGB(150, 90, 220) or BTN
	end
	if id == "rank" then
		send("rankings")
	elseif id == "trade" then
		send("tradePlayers")
	end
	if renderers[id] then
		renderers[id]()
	end
end

mainBtn.MouseButton1Click:Connect(function()
	if hub.Visible then
		hub.Visible = false
	else
		openTab(currentTab)
	end
end)

------------------------------------------------------------------
-- Popup genérico (convites, prêmio diário)
------------------------------------------------------------------
local popup = make("Frame", {Size = UDim2.fromOffset(380, 170), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, SMALL and 70 or 120), BackgroundColor3 = Color3.fromRGB(35, 30, 55), Visible = false, ZIndex = 30}, gui)
corner(popup, 14)
make("UIScale", {Scale = SMALL and 0.75 or 1}, popup)
make("UIStroke", {Color = Color3.fromRGB(255, 210, 60), Thickness = 2}, popup)
local popupText = label(popup, {Size = UDim2.new(1, -24, 0, 92), Position = UDim2.fromOffset(12, 10), Font = Enum.Font.GothamBold, ZIndex = 31})
local popupYes = button(popup, {Size = UDim2.new(0.5, -18, 0, 46), Position = UDim2.new(0, 12, 1, -58), BackgroundColor3 = GREEN, Text = "Aceitar", ZIndex = 31})
local popupNo = button(popup, {Size = UDim2.new(0.5, -18, 0, 46), Position = UDim2.new(0.5, 6, 1, -58), BackgroundColor3 = RED, Text = "Recusar", ZIndex = 31})
local popupYesCb, popupNoCb = nil, nil
local popupToken = 0
local function showPopup(text, yesText, noText, onYes, onNo, timeout)
	popupToken += 1
	local token = popupToken
	popupText.Text = text
	popupYes.Text = yesText
	popupNo.Text = noText
	popupYesCb, popupNoCb = onYes, onNo
	popup.Visible = true
	if timeout then
		task.delay(timeout, function()
			if popupToken == token and popup.Visible then
				popup.Visible = false
				if popupNoCb then
					popupNoCb()
				end
			end
		end)
	end
end
popupYes.MouseButton1Click:Connect(function()
	popup.Visible = false
	if popupYesCb then
		popupYesCb()
	end
end)
popupNo.MouseButton1Click:Connect(function()
	popup.Visible = false
	if popupNoCb then
		popupNoCb()
	end
end)

------------------------------------------------------------------
-- Aba: Diário (7 dias + VIP + Ovos)
------------------------------------------------------------------
local dailyPage = newPage("daily", "📅 Diário", 1)
local dayRow = make("Frame", {Size = UDim2.new(1, 0, 0, 120), BackgroundTransparency = 1}, dailyPage)
make("UIGridLayout", {CellSize = UDim2.new(1 / 7, -5, 1, 0), CellPadding = UDim2.fromOffset(5, 0), SortOrder = Enum.SortOrder.LayoutOrder}, dayRow)
local dayCards = {}
for i, r in ipairs(X.Daily) do
	local card = make("Frame", {BackgroundColor3 = GREY, LayoutOrder = i}, dayRow)
	corner(card, 10)
	local stroke = make("UIStroke", {Color = Color3.fromRGB(255, 210, 60), Thickness = 0}, card)
	label(card, {Size = UDim2.new(1, -6, 0, 22), Position = UDim2.fromOffset(3, 4), Text = "Dia " .. i})
	label(card, {Size = UDim2.new(1, -6, 1, -32), Position = UDim2.fromOffset(3, 28), Font = Enum.Font.Gotham, Text = r.text})
	dayCards[i] = {card = card, stroke = stroke}
end
local dailyInfo = label(dailyPage, {Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 128), Font = Enum.Font.Gotham})
local dailyBtn = button(dailyPage, {Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 160), BackgroundColor3 = GREEN, Text = "🎁 Pegar prêmio de hoje"}, function()
	send("claimDaily")
end)
local vipBtn = button(dailyPage, {Size = UDim2.new(0.5, -4, 0, 44), Position = UDim2.fromOffset(0, 216), BackgroundColor3 = GOLD, Text = "👑 Baú VIP diário"}, function()
	if S and S.vip then
		send("claimVip")
	else
		send("buyPass", "VIP")
	end
end)
local eggBtn = button(dailyPage, {Size = UDim2.new(0.5, -4, 0, 44), Position = UDim2.new(0.5, 4, 0, 216), BackgroundColor3 = Color3.fromRGB(120, 60, 180), Text = "🥚 Ovos: 0"})
local eggList = scrolling(dailyPage, {Size = UDim2.new(1, 0, 1, -270), Position = UDim2.fromOffset(0, 268), Visible = false})
eggBtn.MouseButton1Click:Connect(function()
	if not S or S.eggs <= 0 then
		eggList.Visible = false
		return
	end
	eggList.Visible = not eggList.Visible
	clear(eggList)
	label(eggList, {Size = UDim2.new(1, -8, 0, 24), LayoutOrder = 0, Text = "Escolha a Lendária que vai nascer:", TextColor3 = Color3.fromRGB(255, 210, 60)})
	for i, id in ipairs(X.LegendaryList()) do
		local c = Data.Creatures[id]
		local z = Data.Zones[c.zone]
		button(eggList, {Size = UDim2.new(1, -8, 0, 40), LayoutOrder = i, Text = string.format('<font color="#%s">%s</font> • %s', rarityHex(c.rarity), c.name, z and z.name or ""), BackgroundColor3 = Color3.fromRGB(60, 45, 90)}, function()
			send("openEgg", id)
			eggList.Visible = false
		end)
	end
end)

renderers.daily = function()
	if not S then
		return
	end
	for i, dc in ipairs(dayCards) do
		local isToday = i == S.cycleDay
		local done = i < S.cycleDay or (isToday and not S.canDaily)
		dc.card.BackgroundColor3 = done and Color3.fromRGB(40, 90, 50) or (isToday and Color3.fromRGB(110, 70, 160) or GREY)
		dc.stroke.Thickness = isToday and 3 or 0
	end
	dailyInfo.Text = string.format("🔥 Sequência: %d dia(s) seguidos. Não perca nenhum dia!", S.streak)
	dailyBtn.Text = S.canDaily and "🎁 Pegar prêmio de hoje" or "✅ Prêmio de hoje já pego. Volte amanhã!"
	dailyBtn.BackgroundColor3 = S.canDaily and GREEN or GREY
	if S.vip then
		vipBtn.Text = S.canVip and "👑 Abrir Baú VIP" or "👑 Baú VIP: amanhã tem mais"
		vipBtn.BackgroundColor3 = S.canVip and GOLD or GREY
	else
		vipBtn.Text = "👑 Seja VIP: x2 moedas + baú diário"
		vipBtn.BackgroundColor3 = GOLD
	end
	eggBtn.Text = string.format("🥚 Ovos Lendários: %d%s", S.eggs, S.eggs > 0 and " (abrir)" or "")
end

------------------------------------------------------------------
-- Aba: Álbum
------------------------------------------------------------------
local albumPage = newPage("album", "📖 Álbum", 2)
local albumList = scrolling(albumPage, {Size = UDim2.fromScale(1, 1)})

renderers.album = function()
	if not S then
		return
	end
	clear(albumList)
	local order = 0
	local function nextO()
		order += 1
		return order
	end
	local total, have = 0, 0
	local zoneIds = {}
	for id in pairs(Data.Zones) do
		table.insert(zoneIds, id)
	end
	table.sort(zoneIds, function(a, b) return Data.Zones[a].order < Data.Zones[b].order end)
	local sections = {}
	for _, zid in ipairs(zoneIds) do
		table.insert(sections, {key = zid, title = Data.Zones[zid].name, list = X.AlbumZone(zid), reward = X.AlbumReward * Data.Zones[zid].mult})
	end
	table.insert(sections, {key = "folklore", title = "🌟 Lendas do Folclore", list = X.FolkloreList(), reward = nil})
	for _, sec in ipairs(sections) do
		local got = 0
		for _, id in ipairs(sec.list) do
			if S.discovered[id] then
				got += 1
			end
		end
		total += #sec.list
		have += got
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 34), LayoutOrder = nextO(), BackgroundTransparency = 1}, albumList)
		label(row, {Size = UDim2.new(1, -150, 1, 0), Text = string.format("%s  <font color=\"#AAAAAA\">%d/%d</font>", sec.title, got, #sec.list), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 215, 0)})
		local claimed = S.album[sec.key]
		local complete = got == #sec.list
		local b = button(row, {Size = UDim2.fromOffset(140, 32), Position = UDim2.new(1, -140, 0, 1),
			Text = claimed and "✅ Pego" or (complete and "🎁 Pegar prêmio" or (sec.reward and ("🎁 " .. fmt(sec.reward)) or "🎁 Ovo + moedas")),
			BackgroundColor3 = claimed and GREY or (complete and GREEN or BTN)}, function()
			if complete and not claimed then
				send("claimAlbum", sec.key)
			end
		end)
		b.AutoButtonColor = complete and not claimed
		local grid = make("Frame", {Size = UDim2.new(1, -8, 0, math.ceil(#sec.list / 3) * 30), LayoutOrder = nextO(), BackgroundTransparency = 1}, albumList)
		make("UIGridLayout", {CellSize = UDim2.new(1 / 3, -6, 0, 26), CellPadding = UDim2.fromOffset(6, 4), SortOrder = Enum.SortOrder.LayoutOrder}, grid)
		for i, id in ipairs(sec.list) do
			local c = Data.Creatures[id]
			local known = S.discovered[id]
			local cell = label(grid, {LayoutOrder = i, BackgroundTransparency = 0.3, BackgroundColor3 = known and Color3.fromRGB(45, 45, 70) or Color3.fromRGB(30, 30, 38), Font = Enum.Font.Gotham,
				Text = known and string.format('<font color="#%s">●</font> %s', rarityHex(c.rarity), c.name) or string.format('<font color="#%s">●</font> ???', rarityHex(c.rarity))})
			corner(cell, 6)
			pad(cell, 3)
		end
	end
	local head = label(albumList, {Size = UDim2.new(1, -8, 0, 26), LayoutOrder = -1, Text = string.format("📖 Você descobriu %d de %d criaturas", have, total)})
	head.LayoutOrder = 0
end

------------------------------------------------------------------
-- Aba: Missões semanais
------------------------------------------------------------------
local weekPage = newPage("week", "🎯 Semana", 3)
local weekTitle = label(weekPage, {Size = UDim2.new(1, 0, 0, 26), Font = Enum.Font.Gotham})
local weekList = scrolling(weekPage, {Size = UDim2.new(1, 0, 1, -32), Position = UDim2.fromOffset(0, 32)})

renderers.week = function()
	if not S then
		return
	end
	weekTitle.Text = "🎯 Missões da semana • renovam em " .. timeText(S.weekEnds)
	clear(weekList)
	for i, q in ipairs(S.weekly) do
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 62), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(40, 40, 58)}, weekList)
		corner(row, 10)
		label(row, {Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Left,
			Text = (q.done and "✅ " or "") .. q.text .. string.format(' <font color="#FFD700">(💰 %s)</font>', fmt(q.reward))})
		local barBg = make("Frame", {Size = UDim2.new(1, -16, 0, 18), Position = UDim2.fromOffset(8, 36), BackgroundColor3 = Color3.fromRGB(25, 25, 35)}, row)
		corner(barBg, 8)
		local fill = make("Frame", {Size = UDim2.fromScale(math.clamp(q.progress / q.goal, 0, 1), 1), BackgroundColor3 = q.done and Color3.fromRGB(60, 200, 90) or Color3.fromRGB(255, 190, 50)}, barBg)
		corner(fill, 8)
		label(barBg, {Size = UDim2.fromScale(1, 1), Text = string.format("%d / %d", q.progress, q.goal), TextStrokeTransparency = 0.4, ZIndex = 2})
	end
end

------------------------------------------------------------------
-- Aba: Passe de Temporada
------------------------------------------------------------------
local passPage = newPage("pass", "🎫 Passe", 4)
local passHead = label(passPage, {Size = UDim2.new(1, 0, 0, 24), TextColor3 = Color3.fromRGB(255, 215, 0)})
local passBarBg = make("Frame", {Size = UDim2.new(1, 0, 0, 18), Position = UDim2.fromOffset(0, 28), BackgroundColor3 = Color3.fromRGB(25, 25, 35)}, passPage)
corner(passBarBg, 8)
local passFill = make("Frame", {Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(150, 90, 220)}, passBarBg)
corner(passFill, 8)
local passBarText = label(passBarBg, {Size = UDim2.fromScale(1, 1), ZIndex = 2, TextStrokeTransparency = 0.4})
local passBuy = button(passPage, {Size = UDim2.new(1, 0, 0, 36), Position = UDim2.fromOffset(0, 52), BackgroundColor3 = GOLD, Text = "⭐ Desbloquear Passe Premium"}, function()
	send("buyPass", "PasseTemporada")
end)
local passList = scrolling(passPage, {Size = UDim2.new(1, 0, 1, -96), Position = UDim2.fromOffset(0, 94)})

renderers.pass = function()
	if not S then
		return
	end
	local sz = S.season
	passHead.Text = string.format("🎫 %s • Nível %d/%d", X.Season.name, sz.level, X.Season.levels)
	local into = sz.xp - sz.level * X.Season.xpPerLevel
	if sz.level >= X.Season.levels then
		passFill.Size = UDim2.fromScale(1, 1)
		passBarText.Text = "NÍVEL MÁXIMO!"
	else
		passFill.Size = UDim2.fromScale(math.clamp(into / X.Season.xpPerLevel, 0, 1), 1)
		passBarText.Text = string.format("%d / %d XP (capture, gire roletas, derrote chefões)", into, X.Season.xpPerLevel)
	end
	passBuy.Visible = not sz.premium
	clear(passList)
	for lvl = 1, X.Season.levels do
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 40), LayoutOrder = lvl, BackgroundColor3 = lvl <= sz.level and Color3.fromRGB(45, 40, 70) or Color3.fromRGB(32, 32, 42)}, passList)
		corner(row, 8)
		label(row, {Size = UDim2.new(0, 56, 1, -6), Position = UDim2.fromOffset(4, 3), Text = "Nv " .. lvl})
		for col, prem in ipairs({false, true}) do
			local r = X.SeasonReward(lvl, prem)
			local claimed = (prem and sz.prem or sz.free)[tostring(lvl)]
			local canClaim = lvl <= sz.level and not claimed and (not prem or sz.premium)
			local text = (prem and "⭐ " or "") .. r.text
			if claimed then
				text = "✅ " .. text
			elseif prem and not sz.premium then
				text = "🔒 " .. text
			end
			button(row, {Size = UDim2.new(0.5, -36, 1, -8), Position = UDim2.new(col == 1 and 0 or 0.5, col == 1 and 62 or 30, 0, 4), Text = text,
				BackgroundColor3 = canClaim and GREEN or (prem and Color3.fromRGB(90, 70, 30) or GREY)}, function()
				if canClaim then
					send("claimSeason", lvl, prem)
				elseif prem and not sz.premium then
					send("buyPass", "PasseTemporada")
				end
			end)
		end
	end
end

------------------------------------------------------------------
-- Aba: Troca
------------------------------------------------------------------
local tradePage = newPage("trade", "🤝 Troca", 5)
label(tradePage, {Size = UDim2.new(1, 0, 0, 40), Font = Enum.Font.Gotham, Text = "Escolha um jogador do servidor para trocar criaturas.\nOs dois precisam confirmar. Nada muda até os dois aceitarem."})
local tradePlayersList = scrolling(tradePage, {Size = UDim2.new(1, 0, 1, -48), Position = UDim2.fromOffset(0, 46)})

local function renderTradePlayers(list)
	clear(tradePlayersList)
	if #list == 0 then
		label(tradePlayersList, {Size = UDim2.new(1, -8, 0, 30), Text = "Nenhum outro jogador no servidor agora.", Font = Enum.Font.Gotham})
	end
	for i, p in ipairs(list) do
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 42), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(40, 40, 58)}, tradePlayersList)
		corner(row, 8)
		label(row, {Size = UDim2.new(1, -150, 1, -8), Position = UDim2.fromOffset(10, 4), Text = p.name, TextXAlignment = Enum.TextXAlignment.Left})
		button(row, {Size = UDim2.fromOffset(130, 34), Position = UDim2.new(1, -136, 0, 4), Text = p.busy and "Ocupado" or "🤝 Trocar", BackgroundColor3 = p.busy and GREY or GREEN}, function()
			if not p.busy then
				send("tradeRequest", p.id)
			end
		end)
	end
end

-- janela da troca
local tradeWin = make("Frame", {Size = UDim2.fromOffset(600, 460), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(28, 32, 45), Visible = false, ZIndex = 25}, gui)
corner(tradeWin, 14)
make("UIScale", {Scale = SMALL and 0.62 or 1}, tradeWin)
make("UIStroke", {Color = Color3.fromRGB(60, 200, 120), Thickness = 2}, tradeWin)
local tradeTitle = label(tradeWin, {Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 6), Font = Enum.Font.GothamBlack, ZIndex = 26})
local function offerBox(x, title)
	local f = make("Frame", {Size = UDim2.new(0.5, -15, 0, 150), Position = UDim2.new(x, x == 0 and 10 or 5, 0, 40), BackgroundColor3 = Color3.fromRGB(38, 44, 60), ZIndex = 26}, tradeWin)
	corner(f, 10)
	local t = label(f, {Size = UDim2.new(1, -10, 0, 24), Position = UDim2.fromOffset(5, 3), Text = title, ZIndex = 27})
	local list = make("Frame", {Size = UDim2.new(1, -10, 1, -32), Position = UDim2.fromOffset(5, 28), BackgroundTransparency = 1, ZIndex = 27}, f)
	make("UIListLayout", {Padding = UDim.new(0, 3)}, list)
	return f, t, list
end
local _, myOfferTitle, myOfferList = offerBox(0, "Você oferece")
local _, theirOfferTitle, theirOfferList = offerBox(0.5, "Ele oferece")
label(tradeWin, {Size = UDim2.new(1, -20, 0, 22), Position = UDim2.fromOffset(10, 196), Text = "Suas criaturas (toque para colocar ou tirar da troca):", Font = Enum.Font.Gotham, ZIndex = 26})
local tradeInv = scrolling(tradeWin, {Size = UDim2.new(1, -20, 0, 168), Position = UDim2.fromOffset(10, 220), ZIndex = 26})
local tradeStatus = label(tradeWin, {Size = UDim2.new(1, -20, 0, 22), Position = UDim2.new(0, 10, 1, -78), Font = Enum.Font.Gotham, ZIndex = 26})
local readyBtn = button(tradeWin, {Size = UDim2.new(0.5, -15, 0, 46), Position = UDim2.new(0, 10, 1, -52), BackgroundColor3 = GREEN, Text = "✅ Pronto", ZIndex = 26})
button(tradeWin, {Size = UDim2.new(0.5, -15, 0, 46), Position = UDim2.new(0.5, 5, 1, -52), BackgroundColor3 = RED, Text = "❌ Cancelar", ZIndex = 26}, function()
	send("tradeCancel")
end)

local tradeState = {inventory = {}, selected = {}, myReady = false, max = 4}
local function selectedList()
	local t = {}
	for _, it in ipairs(tradeState.inventory) do
		if tradeState.selected[it.uid] then
			table.insert(t, it.uid)
		end
	end
	return t
end
local function itemText(it)
	local stars = (it.evo or 0) > 0 and (" " .. string.rep("★", it.evo)) or ""
	return string.format('<font color="#%s">●</font> %s%s <font color="#AAAAAA">Nv %d</font>', rarityHex(it.rarity), it.name, stars, it.level or 1)
end
local function renderTradeInv()
	clear(tradeInv)
	for i, it in ipairs(tradeState.inventory) do
		local sel = tradeState.selected[it.uid]
		button(tradeInv, {Size = UDim2.new(1, -8, 0, 32), LayoutOrder = i, Text = (sel and "✔ " or "") .. itemText(it), TextXAlignment = Enum.TextXAlignment.Left,
			BackgroundColor3 = sel and Color3.fromRGB(40, 110, 70) or BTN, ZIndex = 27}, function()
			if tradeState.selected[it.uid] then
				tradeState.selected[it.uid] = nil
			else
				local n = #selectedList()
				if n >= tradeState.max then
					return
				end
				tradeState.selected[it.uid] = true
			end
			renderTradeInv()
			send("tradeSet", selectedList())
		end)
	end
end
local function renderOffer(list, items)
	clear(list)
	if #items == 0 then
		label(list, {Size = UDim2.new(1, 0, 0, 24), Text = "(nada ainda)", Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(150, 150, 150), ZIndex = 28})
	end
	for _, it in ipairs(items) do
		label(list, {Size = UDim2.new(1, 0, 0, 26), Text = itemText(it), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 28})
	end
end
readyBtn.MouseButton1Click:Connect(function()
	send("tradeReady", not tradeState.myReady)
end)

------------------------------------------------------------------
-- Aba: Clã
------------------------------------------------------------------
local clanPage = newPage("clan", "🏰 Clã", 6)
local clanContent = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1}, clanPage)
local clanPlayers = {}

local function textBox(parent, props)
	local base = {BackgroundColor3 = Color3.fromRGB(40, 40, 55), TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextScaled = true, Text = "", ClearTextOnFocus = false}
	for k, v in pairs(props) do
		base[k] = v
	end
	local b = make("TextBox", base, parent)
	corner(b, 8)
	pad(b, 6)
	return b
end

renderers.clan = function(fromList)
	if not S then
		return
	end
	clear(clanContent)
	if not S.clan then
		label(clanContent, {Size = UDim2.new(1, 0, 0, 52), Font = Enum.Font.Gotham, Text = string.format("Você ainda não tem clã. Crie o seu por 💰 %s ou peça um convite!\nMembros do mesmo clã no servidor ganham +10%% de moedas.", fmt(X.Clan.createCost))})
		local nameBox = textBox(clanContent, {Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 62), PlaceholderText = "Nome do clã (3 a 16 letras)"})
		local tagBox = textBox(clanContent, {Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 112), PlaceholderText = "Sigla (2 a 4 letras, ex: LEND)"})
		button(clanContent, {Size = UDim2.new(1, 0, 0, 48), Position = UDim2.fromOffset(0, 166), BackgroundColor3 = GREEN, Text = "🏰 Criar clã (" .. fmt(X.Clan.createCost) .. ")"}, function()
			send("clanCreate", nameBox.Text, tagBox.Text)
		end)
		return
	end
	local c = S.clan
	label(clanContent, {Size = UDim2.new(1, 0, 0, 28), TextColor3 = Color3.fromRGB(120, 255, 170), Text = string.format("[%s] %s • ⭐ %s pontos • %d/%d membros", c.tag, c.name, fmt(c.points), #c.members, c.max)})
	local list = scrolling(clanContent, {Size = UDim2.new(0.5, -6, 1, -84), Position = UDim2.fromOffset(0, 34)})
	label(list, {Size = UDim2.new(1, -8, 0, 22), LayoutOrder = 0, Text = "👥 Membros", TextColor3 = Color3.fromRGB(255, 215, 0)})
	for i, m in ipairs(c.members) do
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 30), LayoutOrder = i, BackgroundTransparency = 1}, list)
		label(row, {Size = UDim2.new(1, -70, 1, 0), Text = (m.owner and "👑 " or "") .. m.name, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham})
		if c.owner and not m.owner then
			button(row, {Size = UDim2.fromOffset(62, 28), Position = UDim2.new(1, -62, 0, 1), Text = "Remover", BackgroundColor3 = RED}, function()
				send("clanKick", m.id)
			end)
		end
	end
	local inv = scrolling(clanContent, {Size = UDim2.new(0.5, -6, 1, -84), Position = UDim2.new(0.5, 6, 0, 34)})
	label(inv, {Size = UDim2.new(1, -8, 0, 22), LayoutOrder = 0, Text = "✉️ Convidar do servidor", TextColor3 = Color3.fromRGB(255, 215, 0)})
	for i, p in ipairs(clanPlayers) do
		button(inv, {Size = UDim2.new(1, -8, 0, 32), LayoutOrder = i, Text = "+ " .. p.name, BackgroundColor3 = BTN}, function()
			send("clanInvite", p.id)
		end)
	end
	button(clanContent, {Size = UDim2.new(1, 0, 0, 42), Position = UDim2.new(0, 0, 1, -44), BackgroundColor3 = RED, Text = "🚪 Sair do clã"}, function()
		showPopup("Tem certeza que quer sair do clã " .. c.name .. "?", "Sair", "Ficar", function()
			send("clanLeave")
		end)
	end)
	if not fromList then
		send("tradePlayers") -- reaproveita a lista de jogadores para convites
	end
end

------------------------------------------------------------------
-- Aba: Ranking global
------------------------------------------------------------------
local rankPage = newPage("rank", "🏆 Ranking", 7)
local rankKind = "captures"
local rankData = nil
local rankKinds = {{"captures", "📦 Capturas"}, {"trophies", "⚔️ Arena"}, {"bosses", "👑 Chefões"}, {"clans", "🏰 Clãs"}}
local rankTabs = make("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1}, rankPage)
make("UIGridLayout", {CellSize = UDim2.new(0.25, -6, 1, 0), CellPadding = UDim2.fromOffset(6, 0)}, rankTabs)
local rankList = scrolling(rankPage, {Size = UDim2.new(1, 0, 1, -42), Position = UDim2.fromOffset(0, 42)})
local rankButtons = {}
renderers.rank = function()
	for _, rb in ipairs(rankButtons) do
		rb.btn.BackgroundColor3 = rb.kind == rankKind and Color3.fromRGB(150, 90, 220) or BTN
	end
	clear(rankList)
	local list = rankData and rankData[rankKind] or {}
	if #list == 0 then
		label(rankList, {Size = UDim2.new(1, -8, 0, 30), Font = Enum.Font.Gotham, Text = "Carregando o ranking mundial... (atualiza a cada 3 minutos)"})
	end
	local medals = {"🥇", "🥈", "🥉"}
	for i, e in ipairs(list) do
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 32), LayoutOrder = i, BackgroundColor3 = i <= 3 and Color3.fromRGB(60, 50, 30) or Color3.fromRGB(38, 38, 52)}, rankList)
		corner(row, 8)
		label(row, {Size = UDim2.new(0.7, -10, 1, -6), Position = UDim2.fromOffset(8, 3), TextXAlignment = Enum.TextXAlignment.Left, Text = (medals[i] or (i .. "º")) .. "  " .. e.name})
		label(row, {Size = UDim2.new(0.3, -10, 1, -6), Position = UDim2.new(0.7, 0, 0, 3), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 215, 0), Text = fmt(e.value)})
	end
end
for _, k in ipairs(rankKinds) do
	local b = button(rankTabs, {Text = k[2]}, function()
		rankKind = k[1]
		renderers.rank()
	end)
	table.insert(rankButtons, {kind = k[1], btn = b})
end

------------------------------------------------------------------
-- Aba: Loja Robux
------------------------------------------------------------------
local shopPage = newPage("shop", "🛒 Robux", 8)
local shopList = scrolling(shopPage, {Size = UDim2.fromScale(1, 1)})
renderers.shop = function()
	clear(shopList)
	local order = 0
	local function o()
		order += 1
		return order
	end
	label(shopList, {Size = UDim2.new(1, -8, 0, 24), LayoutOrder = o(), Text = "⚡ Turbos e ovos", TextColor3 = Color3.fromRGB(255, 215, 0), TextXAlignment = Enum.TextXAlignment.Left})
	local keys = {}
	for k in pairs(X.Products) do
		table.insert(keys, k)
	end
	table.sort(keys, function(a, b) return X.Products[a].order < X.Products[b].order end)
	for _, k in ipairs(keys) do
		local p = X.Products[k]
		local id = S and S.productIds and S.productIds[k] or p.id
		button(shopList, {Size = UDim2.new(1, -8, 0, 44), LayoutOrder = o(), BackgroundColor3 = id > 0 and Color3.fromRGB(30, 120, 60) or GREY,
			Text = string.format("%s  •  <font color=\"#9CFFB0\">R$ %d</font>%s", p.name, p.robux, id > 0 and "" or " (em breve)")}, function()
			send("buyProduct", k)
		end)
	end
	label(shopList, {Size = UDim2.new(1, -8, 0, 36), LayoutOrder = o(), Font = Enum.Font.Gotham, Text = "O Ovo Lendário não é sorteio: você escolhe qual Lendária quer!"})
	label(shopList, {Size = UDim2.new(1, -8, 0, 24), LayoutOrder = o(), Text = "⭐ Passes (para sempre)", TextColor3 = Color3.fromRGB(255, 215, 0), TextXAlignment = Enum.TextXAlignment.Left})
	local passKeys = {}
	for k, gp in pairs(Data.GamePasses) do
		if not Data.Mounts[k] and k ~= "MountOnca" and k ~= "MountUirapuru" then
			table.insert(passKeys, k)
		end
	end
	table.sort(passKeys, function(a, b) return Data.GamePasses[a].order < Data.GamePasses[b].order end)
	for _, k in ipairs(passKeys) do
		local gp = Data.GamePasses[k]
		button(shopList, {Size = UDim2.new(1, -8, 0, 44), LayoutOrder = o(), BackgroundColor3 = gp.id > 0 and GOLD or GREY,
			Text = string.format("%s: %s%s", gp.name, gp.desc, gp.id > 0 and "" or " (em breve)")}, function()
			send("buyPass", k)
		end)
	end
end

------------------------------------------------------------------
-- Eventos visuais (Lua Cheia e Natal)
------------------------------------------------------------------
local moonCC = Instance.new("ColorCorrectionEffect")
moonCC.Name = "LuaCheiaCC"
moonCC.Enabled = false
moonCC.TintColor = Color3.fromRGB(185, 180, 255)
moonCC.Brightness = -0.06
moonCC.Contrast = 0.12
moonCC.Saturation = -0.1
moonCC.Parent = Lighting

local snowPart = Instance.new("Part")
snowPart.Name = "NeveNatal"
snowPart.Anchored = true
snowPart.CanCollide = false
snowPart.CanQuery = false
snowPart.CanTouch = false
snowPart.Transparency = 1
snowPart.Size = Vector3.new(120, 1, 120)
local snow = Instance.new("ParticleEmitter")
snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
snow.Size = NumberSequence.new(0.35)
snow.Rate = 0
snow.Lifetime = NumberRange.new(6, 9)
snow.Speed = NumberRange.new(4, 7)
snow.EmissionDirection = Enum.NormalId.Bottom
snow.SpreadAngle = Vector2.new(15, 15)
snow.LightEmission = 0.4
snow.Parent = snowPart
snowPart.Parent = workspace

local function updateEvents()
	local moon = ReplicatedStorage:GetAttribute("ExLua") == true
	local nextMoon = ReplicatedStorage:GetAttribute("ExLuaNext") or 0
	moonPill.Visible = true
	moonPill.Text = moon and ("🌕 LUA CHEIA • " .. timeText(nextMoon)) or ("🌙 Próxima Lua Cheia: " .. timeText(nextMoon))
	moonPill.BackgroundColor3 = moon and Color3.fromRGB(70, 60, 150) or Color3.fromRGB(35, 35, 60)
	local target = moon and 1 or 0
	if moonCC.Enabled ~= moon then
		moonCC.Enabled = moon
	end
	weekendPill.Visible = ReplicatedStorage:GetAttribute("ExFimDeSemana") == true
	weekendPill.Text = "🎉 Fim de semana: moedas x1.5"
	boitataPill.Visible = ReplicatedStorage:GetAttribute("ExBoitata") == true
	boitataPill.Text = "🔥 Hora do Boitatá: 6x mais comum!"
	local natal = ReplicatedStorage:GetAttribute("ExNatal") == true
	natalPill.Visible = natal
	natalPill.Text = "🎄 Natal: ache o Curupira Noel!"
	snow.Rate = natal and 60 or 0
	if S and (S.friend or S.clanMate) then
		bonusPill.Visible = true
		local parts = {}
		if S.friend then
			table.insert(parts, "👫 Amigo +10%")
		end
		if S.clanMate then
			table.insert(parts, "🏰 Clã +10%")
		end
		bonusPill.Text = table.concat(parts, " • ")
	else
		bonusPill.Visible = false
	end
	return target
end

task.spawn(function()
	while true do
		pcall(updateEvents)
		task.wait(1)
	end
end)

RunService.RenderStepped:Connect(function()
	if snow.Rate > 0 then
		snowPart.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 30, 0))
	end
end)

------------------------------------------------------------------
-- Mensagens do servidor
------------------------------------------------------------------
local function updateBadge()
	if not S then
		return
	end
	local pending = S.canDaily or S.canVip or (S.eggs or 0) > 0
	local sz = S.season
	for lvl = 1, sz.level do
		if not sz.free[tostring(lvl)] or (sz.premium and not sz.prem[tostring(lvl)]) then
			pending = true
			break
		end
	end
	badge.Visible = pending
end

Ev.OnClientEvent:Connect(function(msg)
	if type(msg) ~= "table" then
		return
	end
	local t = msg.type
	if t == "state" then
		S = msg
		updateBadge()
		if hub.Visible and renderers[currentTab] and currentTab ~= "rank" and currentTab ~= "trade" then
			renderers[currentTab]()
		end
	elseif t == "dailyPopup" then
		showPopup("🎁 Seu PRÊMIO DIÁRIO chegou!\nEntre todo dia: no 7º dia ganha um OVO LENDÁRIO!", "Abrir", "Depois", function()
			openTab("daily")
		end, nil, 25)
	elseif t == "rankings" then
		rankData = msg.data
		if currentTab == "rank" then
			renderers.rank()
		end
	elseif t == "tradePlayers" then
		clanPlayers = {}
		for _, p in ipairs(msg.list) do
			table.insert(clanPlayers, p)
		end
		if currentTab == "trade" then
			renderTradePlayers(msg.list)
		elseif currentTab == "clan" and hub.Visible then
			renderers.clan(true)
		end
	elseif t == "tradeInvite" then
		showPopup("🤝 " .. msg.from .. " quer trocar criaturas com você!", "Trocar", "Recusar", function()
			send("tradeRespond", msg.fromId, true)
		end, function()
			send("tradeRespond", msg.fromId, false)
		end, 30)
	elseif t == "tradeOpen" then
		hub.Visible = false
		tradeState = {inventory = msg.inventory or {}, selected = {}, myReady = false, max = msg.max or 4}
		tradeTitle.Text = "🤝 Troca com " .. msg.other
		theirOfferTitle.Text = msg.other .. " oferece"
		tradeStatus.Text = "Escolha até " .. tradeState.max .. " criaturas e aperte Pronto."
		renderTradeInv()
		renderOffer(myOfferList, {})
		renderOffer(theirOfferList, {})
		tradeWin.Visible = true
	elseif t == "tradeUpdate" then
		tradeState.myReady = msg.myReady
		renderOffer(myOfferList, msg.mine)
		renderOffer(theirOfferList, msg.theirs)
		myOfferTitle.Text = "Você oferece" .. (msg.myReady and " ✅" or "")
		theirOfferTitle.Text = msg.other .. " oferece" .. (msg.theirReady and " ✅" or "")
		readyBtn.Text = msg.myReady and "↩️ Mudar" or "✅ Pronto"
		readyBtn.BackgroundColor3 = msg.myReady and GOLD or GREEN
		if msg.myReady and msg.theirReady then
			tradeStatus.Text = "Os dois prontos! Confirmando..."
		elseif msg.myReady then
			tradeStatus.Text = "Esperando " .. msg.other .. " ficar pronto..."
		else
			tradeStatus.Text = "Confira bem a troca antes de apertar Pronto."
		end
	elseif t == "tradeCountdown" then
		local secs = msg.secs or 3
		task.spawn(function()
			for i = secs, 1, -1 do
				if not tradeWin.Visible then
					return
				end
				tradeStatus.Text = string.format("⏳ Trocando em %d... (aperte Mudar para cancelar)", i)
				task.wait(1)
			end
		end)
	elseif t == "tradeClose" then
		tradeWin.Visible = false
		if msg.reason then
			showPopup(msg.reason, "OK", "Fechar", nil, nil, 6)
		end
	elseif t == "clanInvite" then
		showPopup(string.format("🏰 %s te convidou para o clã [%s] %s!", msg.from, msg.tag, msg.clan), "Entrar", "Recusar", function()
			send("clanRespond", true)
		end, function()
			send("clanRespond", false)
		end, 45)
	end
end)

-- abre a primeira aba e pede o estado
currentTab = "daily"
for pid, p in pairs(pages) do
	p.Visible = pid == "daily"
end
send("state")
