local Data = {}

------------------------------------------------------------------
-- Raridades
------------------------------------------------------------------
Data.Rarities = {
	Common    = {weight = 60,  income = 1,   baseCatch = 0.60, color = Color3.fromRGB(210, 210, 210)},
	Rare      = {weight = 25,  income = 3,   baseCatch = 0.35, color = Color3.fromRGB(60, 140, 255)},
	Epic      = {weight = 10,  income = 8,   baseCatch = 0.18, color = Color3.fromRGB(170, 60, 255)},
	Legendary = {weight = 5,   income = 20,  baseCatch = 0.07, color = Color3.fromRGB(255, 180, 0)},
	Mythic    = {weight = 1,   income = 60,  baseCatch = 0.045, color = Color3.fromRGB(0, 220, 180)},
	Secret    = {weight = 0.4, income = 150, baseCatch = 0.03, color = Color3.fromRGB(255, 90, 200)},
}

Data.RarityNames = {Common = "Comum", Rare = "Raro", Epic = "Épico", Legendary = "Lendário", Mythic = "Mítico", Secret = "SECRETO"}
Data.RarityOrder = {Common = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5, Secret = 6}

------------------------------------------------------------------
-- Criaturas (zone = "*" aparece em qualquer zona)
------------------------------------------------------------------
Data.Creatures = {
	Folhito     = {name = "Folhito",          rarity = "Common",    element = "Grama", zone = "GrassZone"},
	Brotossauro = {name = "Brotossauro",      rarity = "Rare",      element = "Grama", zone = "GrassZone"},
	Cogumelao   = {name = "Cogumelão",        rarity = "Epic",      element = "Grama", zone = "GrassZone"},
	ReiIpe      = {name = "Rei Ipê",          rarity = "Legendary", element = "Grama", zone = "GrassZone"},
	Pinguinho   = {name = "Pinguinho",        rarity = "Common",    element = "Gelo",  zone = "IceZone"},
	Gelatto     = {name = "Gelatto",          rarity = "Rare",      element = "Gelo",  zone = "IceZone"},
	Nevasco     = {name = "Nevasco",          rarity = "Epic",      element = "Gelo",  zone = "IceZone"},
	Glaciador   = {name = "Glaciador",        rarity = "Legendary", element = "Gelo",  zone = "IceZone"},
	Brasinha    = {name = "Brasinha",         rarity = "Common",    element = "Fogo",  zone = "FireZone"},
	Fagulho     = {name = "Fagulho",          rarity = "Rare",      element = "Fogo",  zone = "FireZone"},
	Vulcano     = {name = "Vulcano",          rarity = "Epic",      element = "Fogo",  zone = "FireZone"},
	Fenixa      = {name = "Fênixa",           rarity = "Legendary", element = "Fogo",  zone = "FireZone"},
	-- Folclore amazônico (SECRETOS: os mais raros e fortes do jogo)
	Curupira    = {name = "Curupira",         rarity = "Secret",    element = "Floresta", zone = "GrassZone"},
	Iara        = {name = "Iara",             rarity = "Secret",    element = "Água",     zone = "IceZone"},
	Boitata     = {name = "Boitatá",          rarity = "Secret",    element = "Fogo",     zone = "FireZone"},
	Mapinguari  = {name = "Mapinguari",       rarity = "Secret",    element = "Floresta", zone = "*"},
	BotoRosa    = {name = "Boto Cor-de-Rosa", rarity = "Secret",    element = "Água",     zone = "*"},
	-- Deserto
	Cactinho    = {name = "Cactinho",         rarity = "Common",    element = "Areia",    zone = "DesertZone"},
	Escorpix    = {name = "Escorpix",         rarity = "Rare",      element = "Areia",    zone = "DesertZone"},
	Camelao     = {name = "Camelão",          rarity = "Epic",      element = "Areia",    zone = "DesertZone"},
	Faraonix    = {name = "Faraônix",         rarity = "Legendary", element = "Areia",    zone = "DesertZone"},
	Saci        = {name = "Saci",             rarity = "Secret",    element = "Areia",    zone = "DesertZone"},
	-- Igarapé
	Sapinho     = {name = "Sapinho",          rarity = "Common",    element = "Água",     zone = "SwampZone"},
	Tracaja     = {name = "Tracajá",          rarity = "Rare",      element = "Água",     zone = "SwampZone"},
	Pirarucu    = {name = "Pirarucu",         rarity = "Epic",      element = "Água",     zone = "SwampZone"},
	Ariranha    = {name = "Ariranha Real",    rarity = "Legendary", element = "Água",     zone = "SwampZone"},
	Boiuna      = {name = "Boiúna",           rarity = "Secret",    element = "Água",     zone = "SwampZone"},
	-- Reino de Cristal
	Cristalito  = {name = "Cristalito",       rarity = "Common",    element = "Cristal",  zone = "CrystalZone"},
	Morcegao    = {name = "Morcegão",         rarity = "Rare",      element = "Cristal",  zone = "CrystalZone"},
	Cristalicornio = {name = "Cristalicórnio", rarity = "Epic",     element = "Cristal",  zone = "CrystalZone"},
	DragaoPrisma = {name = "Dragão Prisma",   rarity = "Legendary", element = "Cristal",  zone = "CrystalZone"},
	Matinta     = {name = "Matinta Pereira",  rarity = "Secret",    element = "Cristal",  zone = "CrystalZone"},
	-- Pantanal Selvagem
	Capivarinha = {name = "Capivarinha",      rarity = "Common",    element = "Água",     zone = "PantanalZone"},
	Tuiuiu      = {name = "Tuiuiú",           rarity = "Rare",      element = "Água",     zone = "PantanalZone"},
	AraraAzul   = {name = "Arara-Azul",       rarity = "Rare",      element = "Floresta", zone = "PantanalZone"},
	Jacare      = {name = "Jacaré Papo-Amarelo", rarity = "Epic",   element = "Água",     zone = "PantanalZone"},
	OncaPintada = {name = "Onça-Pintada",     rarity = "Legendary", element = "Floresta", zone = "PantanalZone"},
	Sucuri      = {name = "Sucuri Gigante",   rarity = "Mythic",    element = "Água",     zone = "PantanalZone"},
	Minhocao    = {name = "Minhocão",         rarity = "Secret",    element = "Água",     zone = "PantanalZone"},
	-- Reino das Nuvens
	Nuvenzinho  = {name = "Nuvenzinho",       rarity = "Common",    element = "Gelo",     zone = "SkyZone"},
	Pipinha     = {name = "Pipinha",          rarity = "Rare",      element = "Grama",    zone = "SkyZone"},
	GaviaoReal  = {name = "Gavião-Real",      rarity = "Rare",      element = "Floresta", zone = "SkyZone"},
	Trovaozinho = {name = "Trovãozinho",      rarity = "Epic",      element = "Cristal",  zone = "SkyZone"},
	ArcoIrisSerpente = {name = "Serpente Arco-Íris", rarity = "Legendary", element = "Cristal", zone = "SkyZone"},
	MaeDoOuro   = {name = "Mãe-do-Ouro",      rarity = "Mythic",    element = "Fogo",     zone = "SkyZone"},
	DragaoNuvens = {name = "Dragão das Nuvens", rarity = "Secret",  element = "Gelo",     zone = "SkyZone"},
}

------------------------------------------------------------------
-- Zonas
------------------------------------------------------------------
Data.Zones = {
	GrassZone   = {name = "Zona da Grama",     price = 0,     order = 1, mult = 1,  angle = 180, spinCost = 100, start = 1800, far = true},
	IceZone     = {name = "Zona do Gelo",      price = 150,   order = 2, mult = 2,  angle = 0,   spinCost = 400, start = 1800, far = true},
	FireZone    = {name = "Zona do Fogo",      price = 1500,  order = 3, mult = 4,  angle = 240, spinCost = 2500, start = 1800, far = true},
	DesertZone  = {name = "Deserto Dourado",   price = 6000,  order = 4, mult = 8,  angle = 60,  spinCost = 10000, start = 1800, far = true},
	SwampZone   = {name = "Igarapé Encantado", price = 20000, order = 5, mult = 15, angle = 120, spinCost = 30000, start = 1800, far = true},
	CrystalZone = {name = "Reino de Cristal",  price = 75000, order = 6, mult = 30, angle = 300, spinCost = 100000, start = 1800, far = true},
	PantanalZone = {name = "Pantanal Selvagem", price = 250000, order = 7, mult = 60, angle = 30, spinCost = 300000, start = 1800, far = true}, -- longe do mapa: entra pelo portal
	SkyZone = {name = "Reino das Nuvens", price = 800000, order = 8, mult = 120, angle = 150, spinCost = 1000000, start = 1800, far = true}, -- ilha em cima das nuvens
}

------------------------------------------------------------------
-- Mapa: cada bioma é um corredor saindo do centro, com 10 fases
------------------------------------------------------------------
Data.Map = {
	Start = 360,       -- raio da ilha do centro (lobby)
	PhaseLength = 160, -- comprimento de cada fase (ilhas maiores)
	Width = 420,       -- largura de cada ilha
	Phases = 10,
}

function Data.ZoneDir(zoneId)
	local a = math.rad(Data.Zones[zoneId].angle)
	local d = Vector3.new(math.cos(a), 0, math.sin(a))
	local right = Vector3.new(-d.Z, 0, d.X)
	return d, right
end

-- posição no mundo a partir de (distância no corredor, deslocamento lateral)
function Data.ZoneStart(zoneId)
	return Data.Zones[zoneId].start or Data.Map.Start
end

function Data.ZonePoint(zoneId, along, across)
	local d, right = Data.ZoneDir(zoneId)
	return d * (Data.ZoneStart(zoneId) + along) + right * across
end

function Data.PhaseCost(zoneId, phase)
	if phase <= 1 then
		return 0
	end
	local base = math.max(Data.Zones[zoneId].price, 100)
	return math.floor(base * 0.5 * (phase - 1) ^ 1.7 / 10) * 10
end

function Data.PhaseIncomeMult(phase)
	return 1 + ((phase or 1) - 1) * 0.35
end

function Data.PhaseLevels(phase)
	local minL = 1 + (phase - 1) * 4
	return minL, minL + 9
end

-- fases mais fundas deixam raridades altas mais comuns
function Data.PhaseRarityBoost(rarity, phase)
	return 1 + ((phase or 1) - 1) * 0.15 * ((Data.RarityOrder[rarity] or 1) - 1)
end

------------------------------------------------------------------
-- Roleta (chance por raridade, em %)
------------------------------------------------------------------
Data.Roulette = {
	Common = 55, Rare = 27, Epic = 12, Legendary = 4.5, Mythic = 1.3, Secret = 0.2,
}

------------------------------------------------------------------
-- Montarias voadoras (compradas com Robux via gamepass)
------------------------------------------------------------------
Data.Mounts = {
	-- mode "ground" = corre e pula alto; "fly" = voa batendo as asas
	OncaSombria = {name = "Onça Sombria",       pass = "MountOnca",     robux = 499, speed = 48, mode = "ground", order = 1},
	Uirapuru    = {name = "Uirapuru Celestial", pass = "MountUirapuru", robux = 899, speed = 95, mode = "fly",    order = 2},
}

------------------------------------------------------------------
-- Mutações (eventChance = chance durante o Evento Arco-Íris)
------------------------------------------------------------------
Data.Mutations = {
	{name = "Normal",    chance = 90, eventChance = 55, mult = 1},
	{name = "Ouro",      chance = 6,  eventChance = 18, mult = 3,  color = Color3.fromRGB(255, 215, 0)},
	{name = "Lava",      chance = 3,  eventChance = 12, mult = 5,  color = Color3.fromRGB(255, 80, 20)},
	{name = "Gelo",      chance = 1,  eventChance = 7,  mult = 8,  color = Color3.fromRGB(150, 230, 255)},
	{name = "Arco-Íris", chance = 0,  eventChance = 8,  mult = 15, color = Color3.fromRGB(255, 120, 220)},
	{name = "Chefão", chance = 0, eventChance = 0, mult = 20, color = Color3.fromRGB(255, 60, 60)}, -- só ganha derrotando o Chefão
}

Data.MutationsByName = {}
for _, m in ipairs(Data.Mutations) do
	Data.MutationsByName[m.name] = m
end

------------------------------------------------------------------
-- Caixas de captura
------------------------------------------------------------------
Data.Boxes = {
	Basica = {name = "Caixa Básica", price = 0,    power = 1.0, order = 1},
	Super  = {name = "Super Caixa",  price = 50,   power = 1.8, order = 2},
	Ultra  = {name = "Ultra Caixa",  price = 250,  power = 3.0, order = 3},
	Mestre = {name = "Caixa Mestre", price = 2500, power = 5.0, order = 4},
	Cristal = {name = "Caixa Cristal", price = 25000, power = 8.0, order = 5},
}

------------------------------------------------------------------
-- Gamepasses: crie no site do Roblox e cole o ID de cada um aqui
------------------------------------------------------------------
Data.GamePasses = {
	VIP       = {id = 2099552465, name = "VIP",        desc = "x2 moedas para sempre", order = 1},
	Sorte     = {id = 0, name = "Sorte x2",   desc = "Dobra a chance de captura", order = 2},
	BaseMaior = {id = 0, name = "Base Maior", desc = "+15 espaços na base", order = 3},
	-- crie estes 2 no Creator Hub: Onça Sombria = 499 Robux, Uirapuru Celestial = 899 Robux
	MountOnca     = {id = 0, name = "Onça Sombria",       desc = "Montaria voadora (499 R$)", order = 4},
	MountUirapuru = {id = 0, name = "Uirapuru Celestial", desc = "Montaria voadora (899 R$)", order = 5},
}

------------------------------------------------------------------
-- Códigos (sempre em MAIÚSCULAS)
------------------------------------------------------------------
Data.Codes = {
	LANCAMENTO = 500,
	BRAINROT   = 250,
}

------------------------------------------------------------------
-- Configurações gerais
------------------------------------------------------------------
Data.Settings = {
	BaseSlots       = 20,
	BaseMaiorBonus  = 15,
	OfflineCap      = 8 * 3600, -- máximo de 8h de ganho offline
	OfflineRate     = 0.5,      -- ganha 50% do normal offline
	SellMultiplier  = 30,       -- vender = 30 segundos de renda
	RebirthBase     = 10000,
	RebirthBonus    = 0.5,      -- +50% de moedas por rebirth
	EventEvery      = 600,      -- evento a cada 10 min
	EventDuration   = 180,      -- dura 3 min
	StealHold       = 3,
	StealTimeout    = 40,
	LockDuration    = 60,
	LockCooldown    = 180,
	SpawnPerPhase   = 4,        -- criaturas por fase
	SpawnPerPhaseEvent = 7,
	BossEvery       = 300,      -- um Chefão a cada 5 min
	BossDuration    = 180,      -- ele foge depois de 3 min
	SpinCooldown    = 3,
	TestMountsInStudio = true,  -- no Studio as montarias ficam liberadas para testar
}

------------------------------------------------------------------
-- Missões diárias (recompensa multiplicada pela melhor zona liberada)
------------------------------------------------------------------
Data.Quests = {
	{id = "capture", text = "Capture %d criaturas", goal = 15, reward = 300},
	{id = "spin",    text = "Gire a roleta %d vezes", goal = 3, reward = 400},
	{id = "rare",    text = "Capture %d criaturas Épicas ou melhores", goal = 2, reward = 800},
	{id = "boss",    text = "Ajude a derrotar %d Chefão", goal = 1, reward = 1200},
}

------------------------------------------------------------------
-- Nível do jogador
------------------------------------------------------------------
Data.Titles = {
	{level = 1,  name = "Novato"},
	{level = 5,  name = "Caçador"},
	{level = 10, name = "Explorador"},
	{level = 20, name = "Domador"},
	{level = 35, name = "Mestre das Feras"},
	{level = 50, name = "Lenda da Amazônia"},
}

function Data.LevelFromXP(xp)
	return math.floor(math.sqrt((xp or 0) / 40)) + 1
end

function Data.XPForLevel(level)
	return (level - 1) ^ 2 * 40
end

function Data.TitleFor(level)
	local t = Data.Titles[1].name
	for _, row in ipairs(Data.Titles) do
		if level >= row.level then
			t = row.name
		end
	end
	return t
end

------------------------------------------------------------------
-- Funções
------------------------------------------------------------------
function Data.CaptureChance(rarity, level, boxPower)
	local base = Data.Rarities[rarity].baseCatch
	local chance = base * boxPower / (1 + (level - 1) * 0.04)
	return math.clamp(chance, 0.01, 0.95)
end

function Data.ItemIncome(item)
	local info = Data.Creatures[item.id]
	if not info then
		return 0
	end
	local mut = Data.MutationsByName[item.mutation] or Data.MutationsByName.Normal
	local zoneMult = (Data.Zones[info.zone] and Data.Zones[info.zone].mult) or 3
	return Data.Rarities[info.rarity].income * mut.mult * zoneMult * Data.PhaseIncomeMult(item.phase) * (2 ^ (item.evo or 0))
end

function Data.SellPrice(item)
	return math.floor(Data.ItemIncome(item) * Data.Settings.SellMultiplier)
end

function Data.RebirthCost(rebirths)
	return Data.Settings.RebirthBase * (rebirths + 1)
end

function Data.DailyReward(streak)
	return 100 * math.min(streak, 7)
end

function Data.Format(n)
	n = math.floor(n)
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return tostring(n)
end

------------------------------------------------------------------
-- Arena: poder de cada criatura na batalha
-- força = raridade x nível x bioma (o 1º bioma é o mais fraco) x mutação
------------------------------------------------------------------
Data.RarityPower = {Common = 1, Rare = 1.6, Epic = 2.5, Legendary = 4, Mythic = 6, Secret = 9}

-- poder único de cada criatura: kind = burn | freeze | heal | shield | dodge | crit | drain | stun | multi
Data.Abilities = {
	Folhito = {name = "Chuva de Folhas", kind = "heal", power = 0.25},
	Brotossauro = {name = "Raiz Forte", kind = "shield", power = 0.3},
	Cogumelao = {name = "Esporos do Sono", kind = "stun", power = 0.25},
	ReiIpe = {name = "Flor Real", kind = "heal", power = 0.4},
	Pinguinho = {name = "Deslize Gelado", kind = "dodge", power = 0.3},
	Gelatto = {name = "Cérebro Congelado", kind = "freeze", power = 0.25},
	Nevasco = {name = "Nevasca", kind = "multi", power = 0.5},
	Glaciador = {name = "Prisão de Gelo", kind = "freeze", power = 0.4},
	Brasinha = {name = "Brasa Viva", kind = "burn", power = 0.25},
	Fagulho = {name = "Faísca Dupla", kind = "multi", power = 0.45},
	Vulcano = {name = "Erupção", kind = "burn", power = 0.4},
	Fenixa = {name = "Renascer das Cinzas", kind = "heal", power = 0.5},
	Cactinho = {name = "Espinhos", kind = "shield", power = 0.3},
	Escorpix = {name = "Ferrão Venenoso", kind = "burn", power = 0.35},
	Camelao = {name = "Miragem", kind = "dodge", power = 0.35},
	Faraonix = {name = "Maldição do Faraó", kind = "drain", power = 0.4},
	Sapinho = {name = "Língua Grudenta", kind = "stun", power = 0.25},
	Tracaja = {name = "Casco de Pedra", kind = "shield", power = 0.45},
	Pirarucu = {name = "Golpe de Cauda", kind = "crit", power = 0.4},
	Ariranha = {name = "Fúria do Rio", kind = "multi", power = 0.55},
	Cristalito = {name = "Reflexo", kind = "dodge", power = 0.3},
	Morcegao = {name = "Mordida Vampira", kind = "drain", power = 0.35},
	Cristalicornio = {name = "Chifre Prisma", kind = "crit", power = 0.5},
	DragaoPrisma = {name = "Sopro Arco-Íris", kind = "multi", power = 0.6},
	-- folclore (secretos)
	Curupira = {name = "Rastro Invertido", kind = "dodge", power = 0.5},
	Iara = {name = "Canto da Iara", kind = "stun", power = 0.45},
	Boitata = {name = "Fogo Azul Eterno", kind = "burn", power = 0.6},
	Mapinguari = {name = "Rugido da Floresta", kind = "crit", power = 0.7},
	Saci = {name = "Redemoinho", kind = "dodge", power = 0.55},
	Boiuna = {name = "Abraço da Cobra Grande", kind = "drain", power = 0.6},
	Matinta = {name = "Assobio Assombrado", kind = "freeze", power = 0.5},
	BotoRosa = {name = "Encanto do Boto", kind = "stun", power = 0.6},
	-- Pantanal
	Capivarinha = {name = "Abraço Tranquilo", kind = "heal", power = 0.3},
	Tuiuiu = {name = "Bicada Gigante", kind = "crit", power = 0.4},
	AraraAzul = {name = "Penas Coloridas", kind = "dodge", power = 0.4},
	Jacare = {name = "Mordida de Ferro", kind = "stun", power = 0.4},
	OncaPintada = {name = "Bote Certeiro", kind = "crit", power = 0.6},
	Sucuri = {name = "Aperto da Sucuri", kind = "drain", power = 0.65},
	Minhocao = {name = "Terremoto do Rio", kind = "multi", power = 0.7},
	-- Nuvens
	Nuvenzinho = {name = "Chuvinha Mágica", kind = "heal", power = 0.35},
	Pipinha = {name = "Rabiola Veloz", kind = "dodge", power = 0.45},
	GaviaoReal = {name = "Garras do Céu", kind = "crit", power = 0.5},
	Trovaozinho = {name = "Raio Elétrico", kind = "stun", power = 0.45},
	ArcoIrisSerpente = {name = "Brilho do Arco-Íris", kind = "multi", power = 0.6},
	MaeDoOuro = {name = "Fogo Dourado", kind = "burn", power = 0.7},
	DragaoNuvens = {name = "Sopro de Tempestade", kind = "multi", power = 0.8},
}

function Data.BattleStats(item)
	local info = Data.Creatures[item.id]
	local zone = Data.Zones[info.zone]
	local tier = zone and (1 + (zone.order - 1) * 0.45) or 3.25 -- "*" = nível dos últimos biomas
	local mut = Data.MutationsByName[item.mutation] or Data.MutationsByName.Normal
	local p = Data.RarityPower[info.rarity] * (1 + (item.level or 1) * 0.04) * tier * math.sqrt(mut.mult) * (1.6 ^ (item.evo or 0))
	return {
		power = p,
		hp = math.floor(80 * p),
		atk = math.floor(12 * p),
		ability = Data.Abilities[item.id] or {name = "Investida", kind = "crit", power = 0.3},
	}
end

------------------------------------------------------------------
-- Farm: recursos de cada bioma, Oficina e evolução
------------------------------------------------------------------
Data.MaxEvo = 3 -- até ★★★ (cada estrela: renda x2 e força x1.6)

Data.Resources = {
	Fruta     = {name = "Fruta Tropical", icon = "🍎", zone = "GrassZone",   order = 1},
	Gelo      = {name = "Cristal de Gelo", icon = "🧊", zone = "IceZone",     order = 2},
	Lava      = {name = "Pedra de Lava",  icon = "🌋", zone = "FireZone",    order = 3},
	Pepita    = {name = "Pepita de Ouro", icon = "🪙", zone = "DesertZone",  order = 4},
	Acai      = {name = "Açaí",           icon = "🫐", zone = "SwampZone",   order = 5},
	Gema      = {name = "Gema Prisma",    icon = "💎", zone = "CrystalZone", order = 6},
	Pena      = {name = "Pena de Tuiuiú", icon = "🪶", zone = "PantanalZone", order = 6.5},
	Nuvem     = {name = "Algodão de Nuvem", icon = "☁️", zone = "SkyZone", order = 6.7},
	Estrela   = {name = "Fragmento Estelar", icon = "⭐", order = 7}, -- drop raro em qualquer bioma
}

Data.Recipes = {
	{id = "Sorte",   name = "Poção da Sorte",    desc = "Captura x1.5 por 10 min",            cost = {Fruta = 25}, order = 1},
	{id = "Moedas",  name = "Poção de Moedas",   desc = "Renda x2 por 10 min",                cost = {Gelo = 20, Fruta = 20}, order = 2},
	{id = "Bau",     name = "Baú Surpresa",      desc = "Muitas moedas ou uma criatura",      cost = {Lava = 20, Pepita = 10}, order = 3},
	{id = "Ovo",     name = "Ovo Misterioso",    desc = "Criatura Épica ou melhor garantida", cost = {Acai = 25, Pepita = 15, Estrela = 2}, order = 4},
	{id = "OvoReal", name = "Ovo Real",          desc = "Lendária ou Secreta garantida!",     cost = {Gema = 30, Estrela = 6}, order = 5},
	{id = "OvoPantanal", name = "Ovo do Pantanal", desc = "Jacaré 62% • Onça 31% • Sucuri 6%", cost = {Pena = 30, Estrela = 3}, order = 6},
	{id = "OvoCeu", name = "Ovo das Nuvens", desc = "Trovãozinho 62% • Serpente 31% • Mãe-do-Ouro 6%", cost = {Nuvem = 30, Estrela = 4}, order = 7},
}
Data.EvolveCost = {Estrela = 1} -- + 3 criaturas iguais
Data.Farm = {NodesPerPhase = 4, Respawn = 45, StarChance = 0.025}

-- Caldeirão de Fusão: N criaturas iguais -> 1 da próxima raridade do MESMO bioma (o jogador escolhe)
Data.FuseCost = {Common = 3, Rare = 3, Epic = 3, Legendary = 3, Mythic = 3}
function Data.FuseTargets(id)
	local c = Data.Creatures[id]
	if not c or not Data.FuseCost[c.rarity] or not Data.Zones[c.zone] then
		return nil
	end
	for nextOrder = Data.RarityOrder[c.rarity] + 1, 6 do
		local list = {}
		for cid, cc in pairs(Data.Creatures) do
			if cc.zone == c.zone and not cc.event and Data.RarityOrder[cc.rarity] == nextOrder then
				table.insert(list, cid)
			end
		end
		if #list > 0 then
			table.sort(list)
			return list, nextOrder
		end
	end
	return nil
end
-- quantas iguais precisa (Lendária pulando direto para Secreta = 5)
function Data.FuseNeed(id)
	local c = Data.Creatures[id]
	local _, nextOrder = Data.FuseTargets(id)
	if not nextOrder then
		return nil
	end
	if c.rarity == "Legendary" and nextOrder == 6 then
		return 5
	end
	return Data.FuseCost[c.rarity]
end

-- altura real do chão (terreno) num ponto; sem terreno, volta 1
local groundParams = nil
function Data.GroundY(x, z)
	if not groundParams then
		groundParams = RaycastParams.new()
		groundParams.FilterType = Enum.RaycastFilterType.Include
		groundParams.FilterDescendantsInstances = {workspace.Terrain}
	end
	local hit = workspace:Raycast(Vector3.new(x, 450, z), Vector3.new(0, -520, 0), groundParams)
	if hit then
		return hit.Position.Y
	end
	return 1
end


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

return Data
