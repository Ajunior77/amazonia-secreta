-- FarmClient (LocalScript em StarterPlayerScripts): recursos, poções ativas e a Oficina
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Data = require(ReplicatedStorage:WaitForChild("Data"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local Craft = remotes:WaitForChild("Craft")
local FarmEvent = remotes:WaitForChild("FarmEvent")
local StateUpdate = remotes:WaitForChild("StateUpdate")
local player = Players.LocalPlayer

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
local function text(parent, props)
	local base = {BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextScaled = true, RichText = true, TextColor3 = Color3.new(1, 1, 1), Text = ""}
	for k, v in pairs(props) do
		base[k] = v
	end
	return make("TextLabel", base, parent)
end

local gui = make("ScreenGui", {Name = "FarmUI", ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))

-- ordem dos recursos
local resIds = {}
for id in pairs(Data.Resources) do
	table.insert(resIds, id)
end
table.sort(resIds, function(a, b)
	return Data.Resources[a].order < Data.Resources[b].order
end)

------------------------------------------------------------------
-- Barra de recursos (esquerda, acima das missões)
------------------------------------------------------------------
local bar = make("Frame", {Size = UDim2.fromOffset(260, 74), Position = UDim2.new(0, 10, 0.5, -142), BackgroundColor3 = Color3.fromRGB(25, 25, 35), BackgroundTransparency = 0.2}, gui)
corner(bar, 12)
local resText = text(bar, {Size = UDim2.new(1, -16, 0, 44), Position = UDim2.fromOffset(8, 4), Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left})
local boostText = text(bar, {Size = UDim2.new(1, -16, 0, 22), Position = UDim2.fromOffset(8, 48), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(150, 255, 160)})

local items = {}
local boosts = {Sorte = 0, Moedas = 0}
local boostAt = os.clock()

local function render()
	local parts = {}
	for i, id in ipairs(resIds) do
		table.insert(parts, string.format("%s %d", Data.Resources[id].icon, items[id] or 0))
		if i == 4 then
			table.insert(parts, "\n")
		end
	end
	resText.Text = table.concat(parts, "  "):gsub("  \n  ", "\n")
end

local refreshShop -- forward

StateUpdate.OnClientEvent:Connect(function(s)
	items = s.items or {}
	boosts = s.boosts or boosts
	boostAt = os.clock()
	render()
	if refreshShop then
		refreshShop()
	end
end)

task.spawn(function()
	while true do
		local passed = os.clock() - boostAt
		local list = {}
		for id, name in pairs({Sorte = "🍀 Sorte", Moedas = "💰 Moedas x2"}) do
			local left = math.floor((boosts[id] or 0) - passed)
			if left > 0 then
				table.insert(list, string.format("%s %d:%02d", name, left // 60, left % 60))
			end
		end
		boostText.Text = (#list > 0) and table.concat(list, "  •  ") or "🛠️ Colete recursos e vá à Oficina!"
		task.wait(1)
	end
end)

------------------------------------------------------------------
-- Oficina
------------------------------------------------------------------
local shop = make("Frame", {Size = UDim2.fromOffset(480, 420), Position = UDim2.new(0.5, -240, 0.5, -210), BackgroundColor3 = Color3.fromRGB(30, 25, 22), Visible = false, ZIndex = 15}, gui)
corner(shop, 16)
make("UIStroke", {Color = Color3.fromRGB(140, 255, 160), Thickness = 3}, shop)
text(shop, {Size = UDim2.new(1, -70, 0, 34), Position = UDim2.fromOffset(14, 8), Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Text = "🛠️ Oficina", ZIndex = 16})
local close = make("TextButton", {Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -44, 0, 8), Text = "X", Font = Enum.Font.GothamBlack, TextScaled = true,
	BackgroundColor3 = Color3.fromRGB(160, 50, 50), TextColor3 = Color3.new(1, 1, 1), ZIndex = 16}, shop)
corner(close, 8)
close.MouseButton1Click:Connect(function()
	shop.Visible = false
end)
local list = make("ScrollingFrame", {Size = UDim2.new(1, -20, 1, -96), Position = UDim2.fromOffset(10, 48), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 16}, shop)
make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, list)
text(shop, {Size = UDim2.new(1, -20, 0, 36), Position = UDim2.new(0, 10, 1, -44), Font = Enum.Font.Gotham, ZIndex = 16, TextColor3 = Color3.fromRGB(220, 220, 200),
	Text = "🌟 Evolução: junte 3 criaturas iguais + ⭐ e clique em Evoluir no Inventário"})

local rows = {}
local recipes = table.clone(Data.Recipes)
table.sort(recipes, function(a, b)
	return a.order < b.order
end)

local function costText(cost)
	local parts = {}
	for _, id in ipairs(resIds) do
		local n = cost[id]
		if n then
			local have = items[id] or 0
			local color = (have >= n) and "#7CFF8C" or "#FF7777"
			table.insert(parts, string.format('<font color="%s">%s %d/%d</font>', color, Data.Resources[id].icon, have, n))
		end
	end
	return table.concat(parts, "  ")
end

for i, r in ipairs(recipes) do
	local row = make("Frame", {Size = UDim2.new(1, -8, 0, 64), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(50, 42, 36), ZIndex = 17}, list)
	corner(row, 10)
	text(row, {Size = UDim2.new(1, -120, 0, 26), Position = UDim2.fromOffset(10, 4), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 18,
		Text = string.format('%s <font color="#BBBBBB" size="14">— %s</font>', r.name, r.desc)})
	local cost = text(row, {Size = UDim2.new(1, -120, 0, 24), Position = UDim2.fromOffset(10, 34), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 18})
	local buy = make("TextButton", {Size = UDim2.fromOffset(96, 46), Position = UDim2.new(1, -104, 0, 9), Text = "Criar", Font = Enum.Font.GothamBlack, TextScaled = true,
		BackgroundColor3 = Color3.fromRGB(40, 140, 70), TextColor3 = Color3.new(1, 1, 1), ZIndex = 18}, row)
	corner(buy, 8)
	buy.MouseButton1Click:Connect(function()
		Craft:FireServer(r.id)
	end)
	rows[r.id] = {cost = cost, buy = buy, recipe = r}
end

refreshShop = function()
	for _, row in pairs(rows) do
		row.cost.Text = costText(row.recipe.cost)
		local ok = true
		for id, n in pairs(row.recipe.cost) do
			if (items[id] or 0) < n then
				ok = false
			end
		end
		row.buy.BackgroundColor3 = ok and Color3.fromRGB(40, 140, 70) or Color3.fromRGB(80, 70, 65)
	end
end

------------------------------------------------------------------
-- Popups de coleta e recompensa
------------------------------------------------------------------
local function popup(msg, color, big)
	local l = text(gui, {Size = UDim2.fromOffset(big and 520 or 260, big and 60 or 40), Position = UDim2.new(0.5, big and -260 or -130, 0.62, 0), Font = Enum.Font.GothamBlack,
		TextColor3 = color, TextStrokeTransparency = 0.2, Text = msg, ZIndex = 25})
	TweenService:Create(l, TweenInfo.new(1.6, Enum.EasingStyle.Quad), {Position = l.Position - UDim2.fromOffset(0, 80), TextTransparency = 1, TextStrokeTransparency = 1}):Play()
	task.delay(1.7, function()
		l:Destroy()
	end)
end

FarmEvent.OnClientEvent:Connect(function(ev)
	if ev.type == "shop" then
		refreshShop()
		shop.Visible = true
	elseif ev.type == "collect" then
		local r = Data.Resources[ev.res]
		popup(string.format("+%d %s", ev.amount, r.icon), Color3.fromRGB(255, 240, 150), false)
		if ev.star then
			task.delay(0.3, function()
				popup("⭐ FRAGMENTO ESTELAR!", Color3.fromRGB(255, 215, 0), true)
			end)
		end
	elseif ev.type == "reward" then
		local color = Data.Rarities[ev.rarity] and Data.Rarities[ev.rarity].color or Color3.new(1, 1, 1)
		popup(ev.text, color, true)
	end
end)

render()
