-- ExtrasData (ReplicatedStorage): dados das Sessões 1, 2, 3 e 5
-- Prêmio diário, Álbum, Missões semanais, Eventos, Clãs, Rankings, Produtos Robux e Passe de Temporada
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("Data"))
local Visuals = require(ReplicatedStorage:WaitForChild("Visuals"))

local X = {}

------------------------------------------------------------------
-- Criaturas de evento (só aparecem quando o evento está ativo)
------------------------------------------------------------------
X.EventCreatures = {
	Lobisomem   = {name = "Lobisomem",     rarity = "Secret", element = "Floresta", zone = "Evento", event = "lua"},
	CurupiraNoel = {name = "Curupira Noel", rarity = "Secret", element = "Gelo",     zone = "Evento", event = "natal"},
}
for id, c in pairs(X.EventCreatures) do
	Data.Creatures[id] = c
end
Data.Abilities.Lobisomem = {name = "Uivo da Lua Cheia", kind = "crit", power = 0.65}
Data.Abilities.CurupiraNoel = {name = "Presente Gelado", kind = "freeze", power = 0.55}

-- visuais das criaturas novas
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local designs = Visuals.DESIGNS
if designs then
	designs.Lobisomem = function(B)
		local fur, dark, white = rgb(95, 85, 110), rgb(55, 45, 70), rgb(240, 240, 250)
		B.oval(1.7, 2.0, 1.4, fur, 0, -0.2, 0, {main = true})
		B.oval(1.1, 1.2, 0.5, rgb(170, 160, 185), 0, -0.2, -0.6)
		B.ball(1.4, fur, 0, 1.25, -0.1, {main = true})
		B.oval(0.7, 0.5, 0.9, fur, 0, 1.05, -0.75, {main = true})
		B.ball(0.25, dark, 0, 1.15, -1.2)
		for _, s in ipairs({-1, 1}) do
			B.wedge(0.25, 0.7, 0.45, fur, s * 0.45, 2.0, 0, {main = true})
			B.wedge(0.12, 0.4, 0.2, rgb(230, 150, 170), s * 0.45, 1.95, -0.1)
			B.oval(0.45, 1.4, 0.45, fur, s * 1.0, -0.2, -0.1, {rot = {0, 0, s * 18}, main = true})
			B.wedge(0.12, 0.25, 0.12, white, s * 1.15, -0.95, -0.25)
			B.oval(0.55, 0.9, 0.6, dark, s * 0.45, -1.3, 0)
			B.wedge(0.1, 0.2, 0.1, white, s * 0.12, 0.9, -1.15, {rot = {180, 0, 0}})
		end
		B.glowEyes(1.4, -0.68, 0.3, 0.26, rgb(255, 230, 80))
		B.oval(0.4, 0.4, 1.4, fur, 0, -0.6, 1.0, {rot = {-35, 0, 0}, main = true})
		B.ball(0.8, rgb(255, 250, 210), 0.9, 2.4, 0.6, {neon = true, transp = 0.2}) -- lua
	end
	designs.CurupiraNoel = function(B)
		local skin, red, white, hair = rgb(170, 115, 75), rgb(210, 30, 40), rgb(250, 250, 250), rgb(255, 90, 30)
		B.oval(1.2, 1.4, 1.0, red, 0, -0.3, 0, {main = true})
		B.box(1.25, 0.2, 1.05, white, 0, -0.95, 0)
		B.box(0.2, 1.3, 0.2, white, 0, -0.3, -0.5)
		B.ball(1.3, skin, 0, 0.75, 0)
		B.oval(1.3, 0.5, 1.2, hair, 0, 1.15, 0.15, {neon = true})
		B.cyl(0.25, 1.4, white, 0, 1.4, 0)
		B.oval(0.9, 1.0, 0.9, red, 0, 1.85, 0.05, {main = true, rot = {0, 0, 15}})
		B.ball(0.4, white, 0.35, 2.35, 0.05)
		B.oval(0.9, 0.6, 0.4, white, 0, 0.45, -0.45) -- barba
		B.eyes(0.85, -0.6, 0.25, 0.3)
		B.cheeks(0.6, -0.6, 0.45)
		for _, s in ipairs({-1, 1}) do
			B.cyl(0.6, 0.3, skin, s * 0.25, -1.15, 0)
			B.oval(0.35, 0.25, 0.75, rgb(40, 30, 30), s * 0.25, -1.45, 0.3) -- pés para trás
		end
		B.box(0.6, 0.6, 0.6, rgb(60, 180, 90), 0.95, -0.7, 0.2, {rot = {0, 20, 0}}) -- presente
		B.box(0.65, 0.12, 0.65, rgb(255, 210, 40), 0.95, -0.7, 0.2, {rot = {0, 20, 0}, neon = true})
	end
end

------------------------------------------------------------------
-- Sessão 1: prêmio diário (ciclo de 7 dias)
------------------------------------------------------------------
-- kind: coins (x multiplicador do melhor bioma), Sorte/Moedas (poção em segundos), egg (Ovo Lendário: escolhe uma Lendária)
X.Daily = {
	{text = "💰 Moedas", kind = "coins", amount = 400},
	{text = "🍀 Poção da Sorte (10 min)", kind = "Sorte", amount = 600},
	{text = "💰 Muitas moedas", kind = "coins", amount = 1200},
	{text = "💸 Poção de Moedas (10 min)", kind = "Moedas", amount = 600},
	{text = "💰 Saco de moedas", kind = "coins", amount = 3000},
	{text = "🍀💸 As duas poções (15 min)", kind = "both", amount = 900},
	{text = "🥚 OVO LENDÁRIO", kind = "egg", amount = 1},
}

X.VipDaily = {coins = 2500, luck = 900} -- baú diário extra do VIP

------------------------------------------------------------------
-- Sessão 1: missões semanais (semana começa na segunda-feira)
------------------------------------------------------------------
X.Weekly = {
	{id = "capture", text = "Capture %d criaturas",               goal = 150, reward = 4000,  sxp = 300},
	{id = "rare",    text = "Capture %d Épicas ou melhores",      goal = 20,  reward = 6000,  sxp = 300},
	{id = "spin",    text = "Gire as roletas %d vezes",           goal = 30,  reward = 5000,  sxp = 250},
	{id = "boss",    text = "Ajude a derrotar %d Chefões",        goal = 5,   reward = 10000, sxp = 400},
}

------------------------------------------------------------------
-- Sessão 1: Álbum (prêmio por completar cada bioma)
------------------------------------------------------------------
X.AlbumReward = 6000      -- x multiplicador do bioma
X.FolkloreReward = 50000  -- completar todas as lendas (Secretas)

------------------------------------------------------------------
-- Sessão 2: eventos (horário de Brasília)
------------------------------------------------------------------
X.TimeZoneOffset = -3 * 3600
X.Moon = {every = 1200, duration = 180, rareMult = 3, wolfWeight = 8} -- Lua Cheia a cada 20 min por 3 min
X.Weekend = {coinMult = 1.5, secretMult = 2}                         -- sábado e domingo
X.BoitataHour = {weekday = 7, startHour = 19, endHour = 21, mult = 6}   -- sábado 19h-21h
X.Christmas = {from = {12, 1}, to = {1, 6}, noelWeight = 6}             -- 1º/dez a 6/jan
Data.Codes.NATAL2026 = 2500
Data.Codes.FOLCLORE = 1500

------------------------------------------------------------------
-- Sessão 3: social
------------------------------------------------------------------
X.FriendBonus = 0.10   -- +10% de moedas com amigo no servidor
X.ClanBonus = 0.10     -- +10% com outro membro do clã no servidor
X.Clan = {createCost = 25000, maxMembers = 12, nameMin = 3, nameMax = 16}
X.ClanPoints = {capture = 1, rare = 3, spin = 1, boss = 25}
X.TradeMaxItems = 4

------------------------------------------------------------------
-- Sessão 5: produtos Robux e Passe de Temporada
------------------------------------------------------------------
-- crie os produtos no Creator Hub (Monetização > Produtos do desenvolvedor) e coloque os IDs aqui
X.Products = {
	Sorte15   = {id = 3737824327, robux = 25, name = "🍀 Sorte x1.5 (15 min)",  kind = "Sorte",  amount = 900,  order = 1},
	Moedas15  = {id = 3737824501, robux = 35, name = "💸 Moedas x2 (15 min)",   kind = "Moedas", amount = 900,  order = 2},
	Pacote    = {id = 0 --[[3737824663: fora de venda ate a roleta mostrar as chances]], robux = 49, name = "💰 Pacote de Moedas",     kind = "coins",  amount = 1200, order = 3}, -- 20 min de renda (mín. 10.000)
	OvoLenda  = {id = 3737824771, robux = 99, name = "🥚 Ovo Lendário (escolha a sua!)", kind = "egg", amount = 1, order = 4},
}

-- novo gamepass do passe premium (crie em Monetização > Passes e coloque o ID)
Data.GamePasses.PasseTemporada = {id = 2098508468, name = "Passe de Temporada", desc = "Libera os prêmios premium da temporada", order = 6}

X.Season = {
	id = "S1",
	name = "Temporada 1: Lendas do Natal",
	levels = 30,
	xpPerLevel = 250,
	xp = {capture = 5, rare = 15, spin = 8, boss = 60, daily = 40, weekly = 0},
}

-- prêmio de cada nível: free e premium
function X.SeasonReward(level, premium)
	if premium then
		if level == 30 then
			return {kind = "creature", id = "Curupira", mutation = "Arco-Íris", text = "🌈 Curupira Arco-Íris (exclusivo)"}
		elseif level == 10 or level == 20 then
			return {kind = "egg", amount = 1, text = "🥚 Ovo Lendário"}
		elseif level % 3 == 0 then
			return {kind = "both", amount = 900, text = "🍀💸 Poções (15 min)"}
		end
		return {kind = "coins", amount = 900 * level, text = "💰 Moedas"}
	end
	if level == 15 or level == 30 then
		return {kind = "egg", amount = 1, text = "🥚 Ovo Lendário"}
	elseif level % 5 == 0 then
		return {kind = "Sorte", amount = 600, text = "🍀 Poção da Sorte"}
	end
	return {kind = "coins", amount = 400 * level, text = "💰 Moedas"}
end

-- Lendárias que o Ovo Lendário deixa escolher (não é aleatório: o jogador escolhe)
function X.LegendaryList()
	local list = {}
	for id, c in pairs(Data.Creatures) do
		if c.rarity == "Legendary" then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		local za, zb = Data.Zones[Data.Creatures[a].zone], Data.Zones[Data.Creatures[b].zone]
		return (za and za.order or 99) < (zb and zb.order or 99)
	end)
	return list
end

-- criaturas que contam para o Álbum de cada bioma
function X.AlbumZone(zoneId)
	local list = {}
	for id, c in pairs(Data.Creatures) do
		if c.zone == zoneId and not c.event then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		return Data.RarityOrder[Data.Creatures[a].rarity] < Data.RarityOrder[Data.Creatures[b].rarity]
	end)
	return list
end

function X.FolkloreList()
	local list = {}
	for id, c in pairs(Data.Creatures) do
		if c.rarity == "Secret" and not c.event then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list
end

-- horário de Brasília
function X.LocalTime(t)
	return os.date("!*t", (t or os.time()) + X.TimeZoneOffset)
end

function X.MoonActive(t)
	t = t or os.time()
	return (t % X.Moon.every) < X.Moon.duration
end

function X.MoonNext(t)
	t = t or os.time()
	return X.Moon.every - (t % X.Moon.every)
end

function X.WeekendActive(t)
	local lt = X.LocalTime(t)
	return lt.wday == 1 or lt.wday == 7 -- domingo = 1, sábado = 7
end

function X.BoitataActive(t)
	local lt = X.LocalTime(t)
	local b = X.BoitataHour
	return lt.wday == b.weekday and lt.hour >= b.startHour and lt.hour < b.endHour
end

function X.ChristmasActive(t)
	local lt = X.LocalTime(t)
	local f, e = X.Christmas.from, X.Christmas.to
	if lt.month == f[1] and lt.day >= f[2] then
		return true
	end
	if lt.month == e[1] and lt.day <= e[2] then
		return true
	end
	return false
end

function X.DayNumber(t)
	return math.floor(((t or os.time()) + X.TimeZoneOffset) / 86400)
end

function X.WeekNumber(t)
	-- 01/01/1970 foi quinta-feira: +3 dias faz a semana virar na segunda
	return math.floor((X.DayNumber(t) + 3) / 7)
end

return X
