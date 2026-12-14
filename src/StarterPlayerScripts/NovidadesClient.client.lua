-- NovidadesClient (StarterPlayerScripts, LocalScript)
--   • 🎲 Chances da roleta (botão aparece perto de cada roleta)
--   • ✨ Banner de criatura rara nova
--   • 🎓 Tutorial dos novatos (seta até o objetivo)
--   • 🔮 Tela do Caldeirão de Fusão
--   • Tela preta rápida nos portais do Pantanal
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Data = require(ReplicatedStorage:WaitForChild("Data"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Ev = Remotes:WaitForChild("NovidadesEvent", 60)
local Fn = Remotes:WaitForChild("NovidadesFn", 60)
if not Ev or not Fn then
	warn("[NovidadesClient] remotes não encontrados")
	return
end

-- LIGA/DESLIGA cada novidade (Item 2 desligado por enquanto)
local ATIVO = {chances = true, banner = true, tutorial = true}

local fmt = Data.Format
local PANEL = Color3.fromRGB(25, 25, 35)
local BTN = Color3.fromRGB(50, 50, 70)
local GREEN = Color3.fromRGB(40, 140, 70)
local PURPLE = Color3.fromRGB(120, 60, 180)
local GREY = Color3.fromRGB(70, 70, 80)
local ORDER = {"Common", "Rare", "Epic", "Legendary", "Mythic", "Secret"}

local cam = workspace.CurrentCamera
local SMALL = UserInputService.TouchEnabled and math.min(cam.ViewportSize.X, cam.ViewportSize.Y) < 600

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
local function hex(r)
	return Data.Rarities[r] and Data.Rarities[r].color:ToHex() or "FFFFFF"
end
local function pctText(p)
	if p >= 10 then
		return string.format("%d%%", math.floor(p + 0.5))
	elseif p >= 1 then
		return string.format("%.1f%%", p)
	end
	return string.format("%.2f%%", p)
end
local function invoke(...)
	local ok, a, b = pcall(Fn.InvokeServer, Fn, ...)
	if ok then
		return a, b
	end
	return nil
end
local function root()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

local gui = make("ScreenGui", {Name = "NovidadesUI", ResetOnSpawn = false, DisplayOrder = 18, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, IgnoreGuiInset = true}, player:WaitForChild("PlayerGui"))

local function window(title, w, h)
	local f = make("Frame", {Size = UDim2.fromOffset(w, h), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = PANEL, BackgroundTransparency = 0.04, Visible = false, ZIndex = 5}, gui)
	corner(f, 14)
	make("UIStroke", {Color = Color3.fromRGB(255, 210, 60), Thickness = 2}, f)
	if SMALL then
		make("UIScale", {Scale = 0.72}, f)
	end
	label(f, {Size = UDim2.new(1, -60, 0, 34), Position = UDim2.fromOffset(14, 8), Text = title, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 210, 60), ZIndex = 6})
	button(f, {Size = UDim2.fromOffset(36, 36), Position = UDim2.new(1, -44, 0, 8), Text = "✖", BackgroundColor3 = Color3.fromRGB(160, 50, 50), ZIndex = 6}, function()
		f.Visible = false
	end)
	local body = scrolling(f, {Size = UDim2.new(1, -20, 1, -58), Position = UDim2.fromOffset(10, 50), ZIndex = 6})
	return f, body
end

------------------------------------------------------------------
-- 1) 🎲 Chances da roleta
------------------------------------------------------------------
local function rouletteOdds(zoneId)
	-- mesma conta do servidor: sorteia a raridade pelo peso de Data.Roulette
	-- (só as raridades que existem nesse bioma) e depois uma criatura dessa raridade
	local byRarity = {}
	for id, c in pairs(Data.Creatures) do
		if c.zone == zoneId or c.zone == "*" then
			byRarity[c.rarity] = byRarity[c.rarity] or {}
			table.insert(byRarity[c.rarity], id)
		end
	end
	local total = 0
	for r in pairs(byRarity) do
		total += Data.Roulette[r] or 0
	end
	local rows = {}
	for _, r in ipairs(ORDER) do
		local list = byRarity[r]
		if list and total > 0 then
			table.sort(list, function(a, b)
				return Data.Creatures[a].name < Data.Creatures[b].name
			end)
			local p = (Data.Roulette[r] or 0) / total * 100
			local each = {}
			for _, id in ipairs(list) do
				table.insert(each, {id = id, pct = p / #list})
			end
			table.insert(rows, {rarity = r, pct = p, creatures = each})
		end
	end
	return rows
end

local oddsWin, oddsBody = window("🎲 Chances da Roleta", 460, 430)

local function showOdds(zoneId)
	clear(oddsBody)
	local zone = Data.Zones[zoneId]
	local n = 0
	local function nextO()
		n += 1
		return n
	end
	label(oddsBody, {Size = UDim2.new(1, -8, 0, 26), LayoutOrder = nextO(), Text = string.format("%s • 💰 %s moedas por giro", zone.name, fmt(zone.spinCost)), ZIndex = 6})
	for _, row in ipairs(rouletteOdds(zoneId)) do
		label(oddsBody, {Size = UDim2.new(1, -8, 0, 26), LayoutOrder = nextO(), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6,
			Text = string.format('<font color="#%s">● %s</font>  <b>%s</b>', hex(row.rarity), Data.RarityNames[row.rarity], pctText(row.pct))})
		for _, c in ipairs(row.creatures) do
			label(oddsBody, {Size = UDim2.new(1, -8, 0, 20), LayoutOrder = nextO(), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham, ZIndex = 6,
				Text = string.format("      %s  <font color=\"#BBBBBB\">%s</font>", Data.Creatures[c.id].name, pctText(c.pct))})
		end
	end
	-- mutações (bônus de renda) também são sorteadas
	local mt, parts = 0, {}
	for _, m in ipairs(Data.Mutations) do
		mt += m.chance
	end
	for _, m in ipairs(Data.Mutations) do
		if m.chance > 0 then
			table.insert(parts, string.format("%s %s", m.name, pctText(m.chance / mt * 100)))
		end
	end
	label(oddsBody, {Size = UDim2.new(1, -8, 0, 40), LayoutOrder = nextO(), Font = Enum.Font.Gotham, TextWrapped = true, ZIndex = 6, TextColor3 = Color3.fromRGB(200, 200, 220),
		Text = "✨ Mutação: " .. table.concat(parts, " • ") .. "\n(no evento 🌈 Arco-Íris as mutações ficam mais comuns)"})
	label(oddsBody, {Size = UDim2.new(1, -8, 0, 22), LayoutOrder = nextO(), Font = Enum.Font.Gotham, ZIndex = 6, TextColor3 = Color3.fromRGB(150, 220, 150),
		Text = "A roleta usa só 💰 moedas do jogo."})
	oddsWin.Visible = true
end

local oddsBtn = button(gui, {Name = "ChancesBtn", Size = UDim2.fromOffset(SMALL and 120 or 160, SMALL and 38 or 46), AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, SMALL and -150 or -120), Text = "🎲 Ver chances", BackgroundColor3 = Color3.fromRGB(170, 120, 20), Visible = false, ZIndex = 3})
make("UIStroke", {Color = Color3.new(1, 1, 1), Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, oddsBtn)
local nearZone = nil
oddsBtn.MouseButton1Click:Connect(function()
	if nearZone then
		showOdds(nearZone)
	end
end)

local roulettes = {} -- {zoneId, part}
task.spawn(function()
	local zones = workspace:WaitForChild("Zones", 60)
	if not zones then
		return
	end
	for _ = 1, 30 do
		roulettes = {}
		for zoneId in pairs(Data.Zones) do
			local zf = zones:FindFirstChild(zoneId)
			local r = zf and zf:FindFirstChild(zoneId .. "Roulette")
			local base = r and r:FindFirstChild("Base")
			if base then
				table.insert(roulettes, {zone = zoneId, part = base})
			end
		end
		if #roulettes >= 6 then
			break
		end
		task.wait(2)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.3)
		local r = root()
		local found = nil
		if r then
			for _, e in ipairs(roulettes) do
				if e.part.Parent and (e.part.Position - r.Position).Magnitude < 24 then
					found = e.zone
					break
				end
			end
		end
		nearZone = found
		oddsBtn.Visible = ATIVO.chances and found ~= nil
	end
end)

------------------------------------------------------------------
-- 2) ✨ Criatura rara nova
------------------------------------------------------------------
local TITLES = {Epic = "ÉPICO!", Legendary = "✨ LENDÁRIO! ✨", Mythic = "🌟 MÍTICO! 🌟", Secret = "👑 SECRETO!!! 👑"}
local queue, showing = {}, false
local flash = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 30, Active = false}, gui)

local function playSound(id, vol)
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = id
		s.Volume = vol or 0.6
		s.Parent = gui
		s:Play()
		game:GetService("Debris"):AddItem(s, 4)
	end)
end

local function confetti(color)
	local vp = cam.ViewportSize
	for i = 1, 40 do
		local c = (i % 3 == 0) and Color3.new(1, 1, 1) or ((i % 3 == 1) and color or Color3.fromRGB(255, 220, 60))
		local f = make("Frame", {Size = UDim2.fromOffset(math.random(6, 12), math.random(10, 18)), Position = UDim2.fromOffset(math.random(0, vp.X), -20),
			BackgroundColor3 = c, BorderSizePixel = 0, Rotation = math.random(0, 360), ZIndex = 31}, gui)
		local t = math.random(18, 32) / 10
		TweenService:Create(f, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{Position = UDim2.fromOffset(math.random(0, vp.X), vp.Y + 30), Rotation = f.Rotation + math.random(-360, 360)}):Play()
		game:GetService("Debris"):AddItem(f, t + 0.1)
	end
end

local function showNext()
	if showing or #queue == 0 then
		return
	end
	showing = true
	local info = table.remove(queue, 1)
	local color = Data.Rarities[info.rarity] and Data.Rarities[info.rarity].color or Color3.new(1, 1, 1)
	local big = Data.RarityOrder[info.rarity] >= 4
	if big then
		local holder = make("Frame", {Size = UDim2.fromOffset(SMALL and 360 or 560, SMALL and 130 or 180), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), BackgroundTransparency = 1, ZIndex = 32}, gui)
		local sc = make("UIScale", {Scale = 0.2}, holder)
		label(holder, {Size = UDim2.new(1, 0, 0.55, 0), Text = TITLES[info.rarity] or "", TextColor3 = color, Font = Enum.Font.GothamBlack, ZIndex = 33, TextStrokeTransparency = 0, TextStrokeColor3 = Color3.new(0, 0, 0)})
		label(holder, {Size = UDim2.new(1, 0, 0.32, 0), Position = UDim2.fromScale(0, 0.6), Text = "Você conseguiu: " .. (info.name or ""), ZIndex = 33, TextStrokeTransparency = 0})
		TweenService:Create(sc, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.35
		TweenService:Create(flash, TweenInfo.new(0.9), {BackgroundTransparency = 1}):Play()
		confetti(color)
		playSound("rbxasset://sounds/electronicpingshort.wav", 0.8)
		local fov = cam.FieldOfView
		TweenService:Create(cam, TweenInfo.new(0.15), {FieldOfView = fov + 8}):Play()
		task.delay(0.2, function()
			TweenService:Create(cam, TweenInfo.new(0.5), {FieldOfView = fov}):Play()
		end)
		task.wait(2.8)
		TweenService:Create(sc, TweenInfo.new(0.25), {Scale = 0}):Play()
		task.wait(0.3)
		holder:Destroy()
	else
		local toast = make("Frame", {Size = UDim2.fromOffset(SMALL and 260 or 340, SMALL and 40 or 50), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -60), BackgroundColor3 = PANEL, ZIndex = 32}, gui)
		corner(toast, 12)
		make("UIStroke", {Color = color, Thickness = 3}, toast)
		label(toast, {Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = string.format('<font color="#%s">%s</font> %s', hex(info.rarity), TITLES[info.rarity] or "", info.name or ""), ZIndex = 33})
		TweenService:Create(toast, TweenInfo.new(0.3, Enum.EasingStyle.Back), {Position = UDim2.new(0.5, 0, 0, 70)}):Play()
		task.wait(2.2)
		TweenService:Create(toast, TweenInfo.new(0.25), {Position = UDim2.new(0.5, 0, 0, -60)}):Play()
		task.wait(0.3)
		toast:Destroy()
	end
	showing = false
	showNext()
end

------------------------------------------------------------------
-- 3) 🔮 Caldeirão de Fusão
------------------------------------------------------------------
local fuseWin, fuseBody = window("🔮 Caldeirão de Fusão", 500, 440)

local renderFusion
local function chooseTarget(g)
	clear(fuseBody)
	local n = 0
	local function nextO()
		n += 1
		return n
	end
	label(fuseBody, {Size = UDim2.new(1, -8, 0, 30), LayoutOrder = nextO(), ZIndex = 6,
		Text = string.format("Escolha quem vai nascer das %d %s:", g.need, g.name)})
	for _, tid in ipairs(g.targets or {}) do
		local c = Data.Creatures[tid]
		button(fuseBody, {Size = UDim2.new(1, -8, 0, 44), LayoutOrder = nextO(), BackgroundColor3 = PURPLE, ZIndex = 6,
			Text = string.format('<font color="#%s">●</font> %s <font color="#%s">(%s)</font>', hex(c.rarity), c.name, hex(c.rarity), Data.RarityNames[c.rarity])}, function()
			local ok, list = invoke("fundir", g.id, g.mutation, tid)
			renderFusion(list)
			if ok then
				fuseWin.Visible = false
			end
		end)
	end
	button(fuseBody, {Size = UDim2.new(1, -8, 0, 36), LayoutOrder = nextO(), Text = "⬅ Voltar", ZIndex = 6}, function()
		renderFusion(invoke("fusoes"))
	end)
end

renderFusion = function(list)
	clear(fuseBody)
	local n = 0
	local function nextO()
		n += 1
		return n
	end
	label(fuseBody, {Size = UDim2.new(1, -8, 0, 40), LayoutOrder = nextO(), Font = Enum.Font.Gotham, TextWrapped = true, ZIndex = 6, TextColor3 = Color3.fromRGB(210, 210, 230),
		Text = "Junte criaturas IGUAIS e transforme numa da próxima raridade do mesmo bioma. Você escolhe qual! (Lendária que vira Secreta precisa de 5)"})
	if type(list) ~= "table" or #list == 0 then
		label(fuseBody, {Size = UDim2.new(1, -8, 0, 30), LayoutOrder = nextO(), ZIndex = 6, TextColor3 = Color3.fromRGB(170, 170, 170), Text = "Nenhuma criatura para fundir ainda. Vá capturar!"})
		return
	end
	for _, g in ipairs(list) do
		local ready = g.count >= g.need
		local row = make("Frame", {Size = UDim2.new(1, -8, 0, 46), LayoutOrder = nextO(), BackgroundColor3 = Color3.fromRGB(40, 40, 55), ZIndex = 6}, fuseBody)
		corner(row, 8)
		local nextName = g.targetOrder and Data.RarityNames[ORDER[g.targetOrder]] or "?"
		label(row, {Size = UDim2.new(1, -130, 1, -8), Position = UDim2.fromOffset(8, 4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 7,
			Text = string.format('<font color="#%s">●</font> %s  <font color="%s">%d/%d</font>  → <font color="#%s">%s</font>', hex(g.rarity), g.name, ready and "#7CFF8C" or "#FF9090", g.count, g.need, hex(ORDER[g.targetOrder] or "Common"), nextName)})
		local b = button(row, {Size = UDim2.fromOffset(110, 36), Position = UDim2.new(1, -116, 0, 5), Text = ready and "🔮 Fundir" or "Faltam " .. (g.need - g.count),
			BackgroundColor3 = ready and PURPLE or GREY, ZIndex = 7}, function()
			if ready then
				chooseTarget(g)
			end
		end)
		b.AutoButtonColor = ready
	end
end

local function openFusion()
	renderFusion(invoke("fusoes"))
	fuseWin.Visible = true
end

------------------------------------------------------------------
-- 4) Tela preta dos portais
------------------------------------------------------------------
local fade = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, ZIndex = 40}, gui)
local fadeText = label(fade, {Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromScale(0, 0.45), Text = "🌀 Viajando...", TextTransparency = 1, ZIndex = 41})
local function portalFade()
	TweenService:Create(fade, TweenInfo.new(0.3), {BackgroundTransparency = 0}):Play()
	TweenService:Create(fadeText, TweenInfo.new(0.3), {TextTransparency = 0}):Play()
	playSound("rbxasset://sounds/swoosh.wav", 0.7)
	task.wait(1.1)
	TweenService:Create(fade, TweenInfo.new(0.5), {BackgroundTransparency = 1}):Play()
	TweenService:Create(fadeText, TweenInfo.new(0.5), {TextTransparency = 1}):Play()
end

Ev.OnClientEvent:Connect(function(kind, info)
	if kind == "nova" and ATIVO.banner and type(info) == "table" and Data.Rarities[info.rarity] then
		table.insert(queue, info)
		task.spawn(showNext)
	elseif kind == "abrirFusao" then
		openFusion()
	elseif kind == "teleporte" then
		task.spawn(portalFade)
	end
end)

------------------------------------------------------------------
-- 5) 🎓 Tutorial
------------------------------------------------------------------
local tutCard = make("Frame", {Size = UDim2.fromOffset(SMALL and 330 or 460, SMALL and 112 or 132), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, SMALL and -200 or -175),
	BackgroundColor3 = Color3.fromRGB(20, 40, 30), BackgroundTransparency = 0.05, Visible = false, ZIndex = 20}, gui)
corner(tutCard, 14)
make("UIStroke", {Color = Color3.fromRGB(120, 255, 140), Thickness = 3}, tutCard)
local tutStep = label(tutCard, {Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 6), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(120, 255, 140), ZIndex = 21})
local tutText = label(tutCard, {Size = UDim2.new(1, -20, 1, -74), Position = UDim2.fromOffset(10, 28), TextWrapped = true, Font = Enum.Font.GothamMedium, ZIndex = 21})
local tutNext = button(tutCard, {Size = UDim2.new(0.5, -15, 0, 34), Position = UDim2.new(0.5, 5, 1, -42), Text = "Próximo ▶", BackgroundColor3 = GREEN, ZIndex = 21})
local tutSkip = button(tutCard, {Size = UDim2.new(0.5, -15, 0, 34), Position = UDim2.new(0, 10, 1, -42), Text = "Pular tutorial", BackgroundColor3 = GREY, ZIndex = 21})

-- seta 3D (feixe brilhante do jogador até o objetivo) + ⬇ em cima do objetivo
local beamFolder = make("Folder", {Name = "TutorialSeta"}, workspace)
local targetPart = make("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.new(1, 1, 1)}, beamFolder)
local targetAtt = make("Attachment", {}, targetPart)
local beam = make("Beam", {Attachment1 = targetAtt, Color = ColorSequence.new(Color3.fromRGB(120, 255, 140)), LightEmission = 1, Width0 = 0.6, Width1 = 0.6,
	FaceCamera = true, Segments = 20, Transparency = NumberSequence.new(0.2), Enabled = false}, beamFolder)
local arrowGui = make("BillboardGui", {Size = UDim2.fromOffset(70, 70), StudsOffset = Vector3.new(0, 6, 0), AlwaysOnTop = true, Enabled = false}, targetPart)
local arrowLbl = label(arrowGui, {Size = UDim2.fromScale(1, 1), Text = "⬇", TextColor3 = Color3.fromRGB(120, 255, 140), TextStrokeTransparency = 0})

-- seta 2D para botões da tela
local uiArrow = label(gui, {Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(0.5, 0.5), Text = "👉", Visible = false, ZIndex = 22})

local targetFn = nil    -- function() -> Vector3 ou nil
local uiTargetFn = nil  -- function() -> GuiObject ou nil

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local pos = targetFn and targetFn()
	local r = root()
	if pos and r then
		targetPart.Position = pos
		local att = r:FindFirstChild("TutorialAtt") or make("Attachment", {Name = "TutorialAtt"}, r)
		beam.Attachment0 = att
		beam.Enabled = (pos - r.Position).Magnitude > 8
		arrowGui.Enabled = true
		arrowGui.StudsOffset = Vector3.new(0, 6 + math.sin(t * 5) * 0.8, 0)
	else
		beam.Enabled = false
		arrowGui.Enabled = false
	end
	local ui = uiTargetFn and uiTargetFn()
	if ui and ui.Visible then
		local p, s = ui.AbsolutePosition, ui.AbsoluteSize
		local inset = game:GetService("GuiService"):GetGuiInset()
		uiArrow.Position = UDim2.fromOffset(p.X - 34 + math.sin(t * 6) * 6, p.Y + s.Y / 2 + inset.Y)
		uiArrow.Visible = true
	else
		uiArrow.Visible = false
	end
end)

local function findButton(guiName, test)
	local pg = player:FindFirstChild("PlayerGui")
	local g = pg and pg:FindFirstChild(guiName)
	if not g then
		return nil
	end
	for _, o in ipairs(g:GetDescendants()) do
		if o:IsA("TextButton") and test(o) then
			return o
		end
	end
	return nil
end

local function nearestCreature(zoneId)
	local folder = workspace:FindFirstChild("Creatures")
	local r = root()
	if not folder or not r then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, m in ipairs(folder:GetChildren()) do
		if m:IsA("BasePart") and m:GetAttribute("Zone") == zoneId and (m:GetAttribute("Phase") or 1) == 1 then
			local dd = (m.Position - r.Position).Magnitude
			if dd < bestD then
				best, bestD = m, dd
			end
		end
	end
	return best and best.Position
end

local function rouletteOf(zoneId)
	for _, e in ipairs(roulettes) do
		if e.zone == zoneId then
			return e.part.Position
		end
	end
	return nil
end

local function runTutorial(st)
	local advance = Instance.new("BindableEvent")
	local skipped = false
	local conns = {}
	table.insert(conns, tutNext.MouseButton1Click:Connect(function()
		advance:Fire()
	end))
	table.insert(conns, tutSkip.MouseButton1Click:Connect(function()
		skipped = true
		advance:Fire()
	end))

	local steps = {
		{
			text = "Bem-vindo à Amazônia Secreta! 🐍 Siga a SETA VERDE até uma criatura e segure o botão para CAPTURAR.",
			target = function() return nearestCreature("GrassZone") end,
			-- passa sozinho quando você captura algo
			done = function(s0) local s = invoke("estado") return s and s.captures > s0.captures end,
			hideNext = true,
		},
		{
			text = "Boa! 🎉 Suas criaturas vão para a sua BASE e geram 💰 moedas sozinhas, mesmo parado. Abra o 🎒 Inventário para ver todas.",
			target = function() return st.plot end,
		},
		{
			text = "Com moedas você gira a 🎰 ROLETA de cada bioma. Chegue perto dela e toque em 🎲 Ver chances para ver a chance de cada criatura.",
			target = function() return rouletteOf("GrassZone") end,
		},
		{
			text = "Toque em ⭐ MAIS para pegar o prêmio diário, ver o Álbum, missões da semana e muito mais!",
			ui = function() return findButton("ExtrasUI", function(b) return string.find(b.Text, "MAIS", 1, true) ~= nil end) end,
		},
		{
			text = "Use o 💨 DASH (tecla Q no PC) para correr rápido pelo mapa!",
			ui = function() local pg = player.PlayerGui local g = pg:FindFirstChild("DashUI") return g and g:FindFirstChild("Dash", true) end,
		},
		{
			text = "Junte criaturas iguais no 🔮 CALDEIRÃO DE FUSÃO para ganhar uma mais rara. E procure o 🌾 PORTAL DO PANTANAL: um bioma novo!",
			target = function() return st.cauldron end,
			last = true,
		},
	}

	tutCard.Visible = true
	invoke("funil", 1, "Tutorial comecou")
	for i, step in ipairs(steps) do
		if skipped then
			break
		end
		tutStep.Text = string.format("🎓 TUTORIAL %d/%d", i, #steps)
		if i > 1 then
			invoke("funil", i, "Passo " .. i)
		end
		tutText.Text = step.text
		tutNext.Text = step.last and "Concluir ✅" or "Próximo ▶"
		tutNext.Visible = not step.hideNext
		targetFn = step.target
		uiTargetFn = step.ui
		local finished = false
		local c = advance.Event:Connect(function()
			finished = true
		end)
		local s0 = {captures = st.captures}
		local tick = 0
		while not finished do
			task.wait(0.25)
			tick += 1
			if step.done and tick % 8 == 0 and step.done(s0) then
				finished = true
			end
			-- se demorar muito na captura, libera o botão
			if step.hideNext and tick == 120 then
				tutNext.Visible = true
			end
		end
		c:Disconnect()
	end
	targetFn, uiTargetFn = nil, nil
	tutCard.Visible = false
	for _, c in ipairs(conns) do
		c:Disconnect()
	end
	if not skipped then
		invoke("funil", #steps + 1, "Tutorial completo")
	end
	invoke("tutorialFeito")
end

task.spawn(function()
	task.wait(6) -- espera o jogo carregar
	local st
	for _ = 1, 10 do
		st = invoke("estado")
		if st then
			break
		end
		task.wait(2)
	end
	if ATIVO.tutorial and st and not st.tutorial then
		runTutorial(st)
	end
end)
