-- Correções: painéis por cima, encaixe na tela, presentes, Boto menor
local SSS = game:GetService("ServerScriptService")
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
DisplayOrder = 60,]====], 1, true) then s = R(s, [====[
DisplayOrder = 22,]====], [====[
DisplayOrder = 60,]====], "CartasClient") end
	if not string.find(s, [====[
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(40, 32, 70), Color3.fromRGB(18, 18, 30)), Rotation = 90}, panel)
local fit = make("UIScale", {}, panel)
local function refit()
	local vs = cam.ViewportSize
	if SMALL then
		fit.Scale = 1
		return
	end
	fit.Scale = math.clamp(math.min((vs.Y - 70) / 500, (vs.X - 30) / 700), 0.5, 1)
end
refit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
]====], 1, true) then s = R(s, [====[
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(40, 32, 70), Color3.fromRGB(18, 18, 30)), Rotation = 90}, panel)
]====], [====[
make("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(40, 32, 70), Color3.fromRGB(18, 18, 30)), Rotation = 90}, panel)
local fit = make("UIScale", {}, panel)
local function refit()
	local vs = cam.ViewportSize
	if SMALL then
		fit.Scale = 1
		return
	end
	fit.Scale = math.clamp(math.min((vs.Y - 70) / 500, (vs.X - 30) / 700), 0.5, 1)
end
refit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
]====], "CartasClient") end
	sc.Source = s
	print("CartasClient: corrigido")
end
do
	local sc = SPS.AventuraClient
	local s = sc.Source
	if not string.find(s, [====[
DisplayOrder = 55,]====], 1, true) then s = R(s, [====[
DisplayOrder = 19,]====], [====[
DisplayOrder = 55,]====], "AventuraClient") end
	if not string.find(s, [====[
make("UIStroke", {Color = Color3.fromRGB(120, 210, 255), Thickness = 3}, panel)
local fit = make("UIScale", {}, panel)
local function refit()
	local vs = cam.ViewportSize
	fit.Scale = math.clamp(math.min((vs.Y - 70) / H, (vs.X - 30) / W), 0.5, 1)
end
refit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
]====], 1, true) then s = R(s, [====[
make("UIStroke", {Color = Color3.fromRGB(120, 210, 255), Thickness = 3}, panel)
]====], [====[
make("UIStroke", {Color = Color3.fromRGB(120, 210, 255), Thickness = 3}, panel)
local fit = make("UIScale", {}, panel)
local function refit()
	local vs = cam.ViewportSize
	fit.Scale = math.clamp(math.min((vs.Y - 70) / H, (vs.X - 30) / W), 0.5, 1)
end
refit()
cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
]====], "AventuraClient") end
	if not string.find(s, [====[
Position = UDim2.new(0, 10, 0.5, SMALL and 34 or 98)]====], 1, true) then s = R(s, [====[
Position = UDim2.new(0, 10, 0.5, SMALL and -100 or -100)]====], [====[
Position = UDim2.new(0, 10, 0.5, SMALL and 34 or 98)]====], "AventuraClient") end
	sc.Source = s
	print("AventuraClient: corrigido")
end
do
	local sc = SSS.Aventura
	local s = sc.Source
	if not string.find(s, [====[
api.buildCreature("BotoRosa", "Arco-Íris", 1.4)]====], 1, true) then s = R(s, [====[
api.buildCreature("BotoRosa", "Arco-Íris", 2.6)]====], [====[
api.buildCreature("BotoRosa", "Arco-Íris", 1.4)]====], "Aventura") end
	sc.Source = s
	print("Aventura: corrigido")
end
