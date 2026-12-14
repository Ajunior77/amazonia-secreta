-- Correções 2: ordem da barra, ícones, selo da carta
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local function R(s, a, b, nome)
	local i, j = string.find(s, a, 1, true)
	assert(i, "NAO ACHEI em " .. nome .. ": " .. string.sub(a, 1, 60))
	return string.sub(s, 1, i - 1) .. b .. string.sub(s, j + 1)
end
do
	local sc = SPS.CartasClient
	local s = sc.Source
	if not string.find(s, [====[
AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), ZIndex = 36,]====], 1, true) then s = R(s, [====[
AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 2, 0, -4), ZIndex = 36,]====], [====[
AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -3, 0, 3), ZIndex = 36,]====], "CartasClient") end
	if not string.find(s, [====[
	for i, b in ipairs(kids) do
		b.LayoutOrder = i * 10
		if string.sub(b.Text, 1, #"🪽") == "🪽" then
			b.Text = "🦜" .. string.sub(b.Text, #"🪽" + 1)
		end
	end
	local layout = bar:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.SortOrder = Enum.SortOrder.LayoutOrder
	end
]====], 1, true) then s = R(s, [====[
	for i, b in ipairs(kids) do
		b.LayoutOrder = i * 10
	end
]====], [====[
	for i, b in ipairs(kids) do
		b.LayoutOrder = i * 10
		if string.sub(b.Text, 1, #"🪽") == "🪽" then
			b.Text = "🦜" .. string.sub(b.Text, #"🪽" + 1)
		end
	end
	local layout = bar:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.SortOrder = Enum.SortOrder.LayoutOrder
	end
]====], "CartasClient") end
	sc.Source = s
	print("CartasClient: corrigido")
end
do
	local sc = SPS.MobileUI
	local s = sc.Source
	if not string.find(s, [====[
["🪽"] = "Voar", ["🦜"] = "Voar",]====], 1, true) then s = R(s, [====[
["🪽"] = "Voar",]====], [====[
["🪽"] = "Voar", ["🦜"] = "Voar",]====], "MobileUI") end
	if not string.find(s, [====[
more.Text = "📋\nMais"]====], 1, true) then s = R(s, [====[
more.Text = "☰\nMais"]====], [====[
more.Text = "📋\nMais"]====], "MobileUI") end
	sc.Source = s
	print("MobileUI: corrigido")
end
