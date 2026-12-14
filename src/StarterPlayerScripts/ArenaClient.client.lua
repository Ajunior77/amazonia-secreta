-- ArenaClient (LocalScript em StarterPlayerScripts): escolher criaturas e ver a batalha
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Data = require(ReplicatedStorage:WaitForChild("Data"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local ArenaPick = remotes:WaitForChild("ArenaPick")
local ArenaEvent = remotes:WaitForChild("ArenaEvent")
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

local gui = make("ScreenGui", {Name = "ArenaUI", ResetOnSpawn = false}, player:WaitForChild("PlayerGui"))

------------------------------------------------------------------
-- Escolha das 3 criaturas
------------------------------------------------------------------
local pick = make("Frame", {Size = UDim2.fromOffset(500, 440), Position = UDim2.new(0.5, -250, 0.5, -220), BackgroundColor3 = Color3.fromRGB(25, 20, 40), Visible = false, ZIndex = 20}, gui)
corner(pick, 16)
make("UIStroke", {Color = Color3.fromRGB(255, 200, 60), Thickness = 3}, pick)
local pickTitle = text(pick, {Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, 8), Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 210, 60), ZIndex = 21})
local list = make("ScrollingFrame", {Size = UDim2.new(1, -20, 1, -110), Position = UDim2.fromOffset(10, 48), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ZIndex = 21}, pick)
make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, list)
local confirm = make("TextButton", {Size = UDim2.new(1, -20, 0, 48), Position = UDim2.new(0, 10, 1, -58), BackgroundColor3 = Color3.fromRGB(40, 140, 70),
	Font = Enum.Font.GothamBlack, TextScaled = true, TextColor3 = Color3.new(1, 1, 1), Text = "⚔️ BATALHAR!", ZIndex = 21}, pick)
corner(confirm, 10)

local selected, sent, pickToken = {}, false, 0

local function sendPick()
	if sent then
		return
	end
	sent = true
	local uids = {}
	for _, uid in ipairs(selected) do
		table.insert(uids, uid)
	end
	ArenaPick:FireServer(uids)
	pick.Visible = false
end
confirm.MouseButton1Click:Connect(sendPick)

local KIND_ICON = {burn = "🔥", freeze = "❄️", heal = "💚", shield = "🛡️", dodge = "💨", crit = "💥", drain = "🩸", stun = "😵", multi = "⚡"}

ArenaPick.OnClientEvent:Connect(function(options, timeout)
	pickToken += 1
	local my = pickToken
	selected, sent = {}, false
	for _, c in ipairs(list:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local buttons = {}
	local function refresh()
		for uid, b in pairs(buttons) do
			local idx = table.find(selected, uid)
			b.BackgroundColor3 = idx and Color3.fromRGB(40, 130, 70) or Color3.fromRGB(45, 40, 65)
		end
		confirm.Text = string.format("⚔️ BATALHAR! (%d/3 escolhidas)", #selected)
	end
	for i, o in ipairs(options) do
		local color = Data.Rarities[o.rarity].color:ToHex()
		local b = make("TextButton", {Size = UDim2.new(1, -8, 0, 52), LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(45, 40, 65), AutoButtonColor = true,
			Font = Enum.Font.GothamBold, TextScaled = true, RichText = true, TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 22,
			Text = string.format('  <font color="#%s">●</font> %s Nv %d  <font color="#FFD700">⚡%d</font>\n  <font size="14">❤️ %d  ⚔️ %d  %s %s</font>',
				color, o.name, o.level, o.power, o.hp, o.atk, KIND_ICON[o.kind] or "✨", o.ability)}, list)
		corner(b, 8)
		buttons[o.uid] = b
		b.MouseButton1Click:Connect(function()
			local idx = table.find(selected, o.uid)
			if idx then
				table.remove(selected, idx)
			elseif #selected < 3 then
				table.insert(selected, o.uid)
			end
			refresh()
		end)
	end
	refresh()
	pick.Visible = true
	task.spawn(function()
		for left = timeout, 1, -1 do
			if my ~= pickToken or sent then
				return
			end
			pickTitle.Text = string.format("⚔️ Escolha 3 criaturas • %ds", left)
			task.wait(1)
		end
		if my == pickToken then
			sendPick() -- sem escolher: o jogo completa com as mais fortes
		end
	end)
end)

------------------------------------------------------------------
-- Painel da batalha
------------------------------------------------------------------
local hud = make("Frame", {Size = UDim2.fromOffset(340, 210), Position = UDim2.new(1, -350, 0.5, -105), BackgroundColor3 = Color3.fromRGB(20, 15, 30), BackgroundTransparency = 0.15, Visible = false}, gui)
corner(hud, 12)
local hudTitle = text(hud, {Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 6), Font = Enum.Font.GothamBlack, TextColor3 = Color3.fromRGB(255, 210, 60)})
local lines = {}
for i = 1, 6 do
	lines[i] = text(hud, {Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 38 + (i - 1) * 28), Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left})
end
local logBuf = {}

local banner = text(gui, {Size = UDim2.fromOffset(640, 90), Position = UDim2.new(0.5, -320, 0.35, 0), Font = Enum.Font.GothamBlack, BackgroundTransparency = 0.1,
	BackgroundColor3 = Color3.fromRGB(20, 15, 30), Visible = false, ZIndex = 30})
corner(banner, 14)

ArenaEvent.OnClientEvent:Connect(function(ev)
	if ev.type == "start" then
		logBuf = {}
		for _, l in ipairs(lines) do
			l.Text = ""
		end
		hudTitle.Text = string.format("⚔️ Você (%s) vs %s", ev.side, ev.enemy)
		hud.Visible = true
		banner.Text = "⚔️ A BATALHA VAI COMEÇAR!"
		banner.TextColor3 = Color3.fromRGB(255, 210, 60)
		banner.Visible = true
		task.delay(1.6, function()
			banner.Visible = false
		end)
	elseif ev.type == "log" then
		table.insert(logBuf, ev.text)
		while #logBuf > #lines do
			table.remove(logBuf, 1)
		end
		for i, l in ipairs(lines) do
			l.Text = logBuf[i] or ""
		end
	elseif ev.type == "end" then
		banner.Text = ev.text
		banner.TextColor3 = ev.win and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 120, 120)
		banner.Visible = true
		task.delay(4, function()
			banner.Visible = false
			hud.Visible = false
		end)
	end
end)
