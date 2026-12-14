-- Extras (ServerScriptService, ModuleScript): Sessões 1, 2, 3 e 5
-- Diário 7 dias, Álbum, Missões semanais, Eventos (Lua Cheia, fim de semana, Natal),
-- Troca segura, Bônus de amigo/clã, Clãs, Rankings globais, Produtos Robux, VIP e Passe de Temporada.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local Data = require(ReplicatedStorage:WaitForChild("Data"))
local X = require(ReplicatedStorage:WaitForChild("ExtrasData"))

local Extras = {}

local api, sessions, runtime
local Ev -- RemoteEvent "ExtrasEvent"

-- estado global dos eventos (atualizado a cada 2s)
local state = {moon = false, weekend = false, boitata = false, natal = false}

------------------------------------------------------------------
-- Utilidades
------------------------------------------------------------------
local function fmt(n)
	return Data.Format(n)
end

local function notify(player, text, kind)
	if api and player and player.Parent then
		api.Notify:FireClient(player, text, kind or "info")
	end
end

local function bestZoneMult(d)
	local best = 1
	for zoneId in pairs(d.zones or {}) do
		local z = Data.Zones[zoneId]
		if z and z.mult > best then
			best = z.mult
		end
	end
	return best
end

local function bestZone(d)
	local best, bestOrder = "GrassZone", 0
	for zoneId in pairs(d.zones or {}) do
		local z = Data.Zones[zoneId]
		if z and z.order > bestOrder then
			best, bestOrder = zoneId, z.order
		end
	end
	return best
end

local function ensure(d)
	d.ex = d.ex or {}
	local ex = d.ex
	ex.dailyClaimed = ex.dailyClaimed or 0
	ex.vipClaimed = ex.vipClaimed or 0
	ex.discovered = ex.discovered or {}
	ex.album = ex.album or {}
	ex.week = ex.week or {n = 0, progress = {}, claimed = {}}
	ex.eggs = ex.eggs or 0
	ex.bosses = ex.bosses or 0
	ex.receipts = ex.receipts or {}
	if not ex.season or ex.season.id ~= X.Season.id then
		ex.season = {id = X.Season.id, xp = 0, free = {}, prem = {}}
	end
	local wk = X.WeekNumber()
	if ex.week.n ~= wk then
		ex.week = {n = wk, progress = {}, claimed = {}}
	end
	return ex
end

local function hasPass(player, key)
	local rt = runtime[player]
	return rt and rt.passes and rt.passes[key] == true
end

local cooldown = {}
local function throttle(player, key, secs)
	cooldown[player] = cooldown[player] or {}
	local now = os.clock()
	if (cooldown[player][key] or 0) > now then
		return true
	end
	cooldown[player][key] = now + (secs or 0.4)
	return false
end

local function makeItem(d, id, mutation, levelBonus)
	local c = Data.Creatures[id]
	local zone = (c and Data.Zones[c.zone]) and c.zone or bestZone(d)
	local phase = d.phases and d.phases[zone] or 1
	local _, maxL = Data.PhaseLevels(phase)
	return {id = id, mutation = mutation or "Normal", level = maxL + (levelBonus or 0), phase = phase, uid = HttpService:GenerateGUID(false)}
end

-- forward
local push

------------------------------------------------------------------
-- Prêmios (diário, semanal, álbum, passe, produtos)
------------------------------------------------------------------
local function grant(player, reward, source)
	local d = sessions[player]
	if not d then
		return false
	end
	local ex = ensure(d)
	local now = os.time()
	local kind = reward.kind
	if kind == "coins" then
		local amount = math.floor(reward.amount * bestZoneMult(d))
		d.coins += amount
		notify(player, string.format("%s: +%s moedas!", source, fmt(amount)), "success")
	elseif kind == "Sorte" or kind == "Moedas" then
		d.boosts = d.boosts or {}
		d.boosts[kind] = math.max(now, d.boosts[kind] or 0) + reward.amount
		notify(player, string.format("%s: Poção %s ativada por %d min!", source, kind == "Sorte" and "da Sorte" or "de Moedas", math.floor(reward.amount / 60)), "success")
	elseif kind == "both" then
		d.boosts = d.boosts or {}
		d.boosts.Sorte = math.max(now, d.boosts.Sorte or 0) + reward.amount
		d.boosts.Moedas = math.max(now, d.boosts.Moedas or 0) + reward.amount
		notify(player, string.format("%s: Poções da Sorte e de Moedas por %d min!", source, math.floor(reward.amount / 60)), "success")
	elseif kind == "egg" then
		ex.eggs += reward.amount or 1
		notify(player, string.format("%s: 🥚 Ovo Lendário! Abra em ⭐ Mais > Diário e escolha sua Lendária.", source), "success")
	elseif kind == "creature" then
		if #d.inventory >= api.slotsFor(player) then
			notify(player, "🎒 Base cheia! Venda uma criatura para receber o prêmio.", "fail")
			return false
		end
		local item = makeItem(d, reward.id, reward.mutation, 10)
		table.insert(d.inventory, item)
		notify(player, string.format("%s: %s chegou na sua base!", source, api.displayName(item.id, item.mutation)), "success")
		api.notifyAll(string.format("🏆 %s ganhou %s!", player.DisplayName, api.displayName(item.id, item.mutation)), "info")
	end
	api.inventoryChanged(player)
	return true
end

------------------------------------------------------------------
-- Passe de Temporada: XP
------------------------------------------------------------------
local function seasonLevel(ex)
	return math.min(X.Season.levels, math.floor(ex.season.xp / X.Season.xpPerLevel))
end

local function addSeasonXP(player, amount)
	local d = sessions[player]
	if not d or amount <= 0 then
		return
	end
	local ex = ensure(d)
	local before = seasonLevel(ex)
	ex.season.xp += amount
	local after = seasonLevel(ex)
	if after > before then
		notify(player, string.format("🎫 Passe de Temporada: nível %d! Pegue seu prêmio em ⭐ Mais > Passe.", after), "success")
		push(player)
	end
end

------------------------------------------------------------------
-- Clãs (DataStore) e Rankings globais (OrderedDataStore)
------------------------------------------------------------------
local clanStore, clanRank, rankStores = nil, nil, {}
pcall(function()
	clanStore = DataStoreService:GetDataStore("Clans_v1")
	clanRank = DataStoreService:GetOrderedDataStore("ClanPoints_v1")
	rankStores.captures = DataStoreService:GetOrderedDataStore("Rank_Captures_v1")
	rankStores.trophies = DataStoreService:GetOrderedDataStore("Rank_Trophies_v1")
	rankStores.bosses = DataStoreService:GetOrderedDataStore("Rank_Bosses_v1")
end)

local clanCache = {}   -- [key] = {data =, t =}
local clanPending = {} -- [key] = pontos ainda não salvos
local clanInvites = {} -- [player] = {clan =, from =, t =}

local function clanKey(name)
	return "c_" .. string.lower(name)
end

local function getClan(name, fresh)
	if not name or not clanStore then
		return nil
	end
	local key = clanKey(name)
	local c = clanCache[key]
	if c and not fresh and os.clock() - c.t < 60 then
		return c.data
	end
	local ok, data = pcall(function()
		return clanStore:GetAsync(key)
	end)
	if ok then
		if type(data) == "table" and data.deleted then
			data = nil
		end
		clanCache[key] = {data = data, t = os.clock()}
		return data
	end
	return c and c.data or nil
end

local function updateClan(name, fn)
	if not clanStore then
		return false, "Clãs indisponíveis agora."
	end
	local key = clanKey(name)
	local result, msg = nil, nil
	local ok, err = pcall(function()
		clanStore:UpdateAsync(key, function(old)
			local new, m = fn(old)
			msg = m
			result = new
			return new
		end)
	end)
	if not ok then
		warn("[Extras] clã:", err)
		return false, "Erro ao salvar o clã. Tente de novo."
	end
	if type(result) == "table" and result.deleted then
		clanCache[key] = {data = nil, t = os.clock()}
		return true, msg
	end
	clanCache[key] = {data = result, t = os.clock()}
	return result ~= nil, msg
end

local function filterText(text, userId)
	local ok, res = pcall(function()
		local f = TextService:FilterStringAsync(text, userId)
		return f:GetNonChatStringForBroadcastAsync()
	end)
	if not ok or res ~= text then
		return nil
	end
	return res
end

local function myClan(player)
	local d = sessions[player]
	return d and d.ex and d.ex.clan
end

-- só lê o que já está em memória (não espera o banco de dados)
local function cachedClan(name)
	local c = name and clanCache[clanKey(name)]
	return c and c.data or nil
end

local function clanTagFor(player)
	local c = cachedClan(myClan(player))
	return c and c.tag or nil
end

local function addClanPoints(player, pts)
	local name = myClan(player)
	if not name or pts <= 0 then
		return
	end
	local key = clanKey(name)
	clanPending[key] = (clanPending[key] or 0) + pts
end

local function flushClans()
	for key, pts in pairs(clanPending) do
		clanPending[key] = nil
		local cache = clanCache[key]
		local name = cache and cache.data and cache.data.name
		if name then
			local ok = updateClan(name, function(old)
				if not old then
					return nil
				end
				old.points = (old.points or 0) + pts
				return old
			end)
			if ok and clanRank then
				pcall(function()
					clanRank:SetAsync(key, math.floor(clanCache[key].data.points))
				end)
			end
		end
	end
end

-- rankings
local rankings = {captures = {}, trophies = {}, bosses = {}, clans = {}}
local nameCache = {}

local function nameOf(userId)
	if nameCache[userId] then
		return nameCache[userId]
	end
	local p = Players:GetPlayerByUserId(userId)
	if p then
		nameCache[userId] = p.DisplayName
		return p.DisplayName
	end
	local ok, n = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	nameCache[userId] = ok and n or ("Jogador " .. userId)
	return nameCache[userId]
end

local function pushRanks(player)
	local d = sessions[player]
	if not d then
		return
	end
	local ex = ensure(d)
	local key = tostring(player.UserId)
	local vals = {captures = d.captures or 0, trophies = d.trophies or 0, bosses = ex.bosses or 0}
	for k, st in pairs(rankStores) do
		pcall(function()
			st:SetAsync(key, math.floor(vals[k]))
		end)
	end
end

local function fetchRanks()
	for k, st in pairs(rankStores) do
		local ok, pages = pcall(function()
			return st:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			local list = {}
			for _, e in ipairs(pages:GetCurrentPage()) do
				table.insert(list, {name = nameOf(tonumber(e.key)), value = e.value})
			end
			rankings[k] = list
		end
	end
	if clanRank then
		local ok, pages = pcall(function()
			return clanRank:GetSortedAsync(false, 10)
		end)
		if ok and pages then
			local list = {}
			for _, e in ipairs(pages:GetCurrentPage()) do
				local c = getClan(string.sub(e.key, 3))
				table.insert(list, {name = c and string.format("[%s] %s", c.tag, c.name) or string.sub(e.key, 3), value = e.value})
			end
			rankings.clans = list
		end
	end
end

------------------------------------------------------------------
-- Tags acima da cabeça (VIP e clã)
------------------------------------------------------------------
local function updateHeadTag(player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local parts = {}
	if hasPass(player, "VIP") then
		table.insert(parts, '<font color="#FFD700">👑 VIP</font>')
	end
	local tag = clanTagFor(player)
	if tag then
		table.insert(parts, string.format('<font color="#7CFFB2">[%s]</font>', tag))
	end
	local bb = head:FindFirstChild("ExtrasTag")
	if #parts == 0 then
		if bb then
			bb:Destroy()
		end
		return
	end
	if not bb then
		bb = api.makeLabel(head, "", UDim2.fromOffset(160, 26), 3.9, 60)
		bb.Name = "ExtrasTag"
	end
	bb.TextLabel.Text = table.concat(parts, "  ")
end

------------------------------------------------------------------
-- Estado enviado ao cliente
------------------------------------------------------------------
push = function(player)
	local d = sessions[player]
	if not d or not Ev then
		return
	end
	local ex = ensure(d)
	local streak = math.max(1, d.streak or 1)
	local cycleDay = ((streak - 1) % 7) + 1
	local weekly = {}
	for _, q in ipairs(X.Weekly) do
		table.insert(weekly, {
			text = string.format(q.text, q.goal), progress = ex.week.progress[q.id] or 0, goal = q.goal,
			done = ex.week.claimed[q.id] == true, reward = math.floor(q.reward * bestZoneMult(d)),
		})
	end
	local clan = nil
	if ex.clan then
		local c = cachedClan(ex.clan)
		if c then
			local members = {}
			for uid, nm in pairs(c.members or {}) do
				table.insert(members, {id = tonumber(uid), name = nm, owner = tonumber(uid) == c.owner})
			end
			clan = {name = c.name, tag = c.tag, points = c.points or 0, members = members, owner = c.owner == player.UserId, max = X.Clan.maxMembers}
		end
	end
	local secsToWeek = (7 - ((X.DayNumber() + 3) % 7)) * 86400 - ((os.time() + X.TimeZoneOffset) % 86400)
	Ev:FireClient(player, {
		type = "state",
		cycleDay = cycleDay,
		streak = streak,
		canDaily = ex.dailyClaimed ~= (d.lastDaily or 0),
		vip = hasPass(player, "VIP"),
		canVip = hasPass(player, "VIP") and ex.vipClaimed ~= (d.lastDaily or 0),
		eggs = ex.eggs,
		discovered = ex.discovered,
		album = ex.album,
		weekly = weekly,
		weekEnds = secsToWeek,
		season = {xp = ex.season.xp, level = seasonLevel(ex), free = ex.season.free, prem = ex.season.prem, premium = hasPass(player, "PasseTemporada")},
		clan = clan,
		mult = Extras.IncomeMult(player),
		friend = runtime[player] and runtime[player].exFriend or false,
		clanMate = runtime[player] and runtime[player].exClanMate or false,
		productIds = (function()
			local t = {}
			for k, p in pairs(X.Products) do
				t[k] = p.id
			end
			return t
		end)(),
	})
end

------------------------------------------------------------------
-- Álbum: descobre automaticamente o que entra na base (captura, roleta, ovo, troca...)
------------------------------------------------------------------
local function scanDiscovered(player)
	local d = sessions[player]
	if not d then
		return
	end
	local ex = ensure(d)
	local new = {}
	for _, item in ipairs(d.inventory) do
		if not ex.discovered[item.id] and Data.Creatures[item.id] then
			ex.discovered[item.id] = true
			table.insert(new, Data.Creatures[item.id].name)
		end
	end
	if #new > 0 then
		notify(player, "📖 Novo no Álbum: " .. table.concat(new, ", ") .. "!", "success")
		push(player)
	end
end

------------------------------------------------------------------
-- Progresso (chamado pelo questProgress do GameServer)
------------------------------------------------------------------
function Extras.Progress(player, qid, amount)
	local d = sessions and sessions[player]
	if not d then
		return
	end
	amount = amount or 1
	local ex = ensure(d)
	-- semanal
	for _, q in ipairs(X.Weekly) do
		if q.id == qid and not ex.week.claimed[q.id] then
			ex.week.progress[q.id] = math.min(q.goal, (ex.week.progress[q.id] or 0) + amount)
			if ex.week.progress[q.id] >= q.goal then
				ex.week.claimed[q.id] = true
				local reward = math.floor(q.reward * bestZoneMult(d))
				d.coins += reward
				notify(player, string.format("🎯 Missão SEMANAL completa: %s! +%s moedas", string.format(q.text, q.goal), fmt(reward)), "success")
				addSeasonXP(player, q.sxp)
			end
		end
	end
	if qid == "boss" then
		ex.bosses += amount
	end
	addSeasonXP(player, (X.Season.xp[qid] or 0) * amount)
	addClanPoints(player, (X.ClanPoints[qid] or 0) * amount)
end

------------------------------------------------------------------
-- Multiplicadores usados pelo GameServer
------------------------------------------------------------------
function Extras.IncomeMult(player)
	local m = 1
	if state.weekend then
		m *= X.Weekend.coinMult
	end
	local rt = runtime and runtime[player]
	if rt and rt.exFriend then
		m *= 1 + X.FriendBonus
	end
	if rt and rt.exClanMate then
		m *= 1 + X.ClanBonus
	end
	return m
end

function Extras.CreatureWeight(id)
	local info = Data.Creatures[id]
	if not info or info.event then
		return 0
	end
	local w = 1
	if state.moon and Data.RarityOrder[info.rarity] >= 4 then
		w *= X.Moon.rareMult
	end
	if state.weekend and info.rarity == "Secret" then
		w *= X.Weekend.secretMult
	end
	if state.boitata and id == "Boitata" then
		w *= X.BoitataHour.mult
	end
	return w
end

------------------------------------------------------------------
-- Criaturas de evento (Lobisomem na Lua Cheia, Curupira Noel no Natal)
------------------------------------------------------------------
local eventBodies = {} -- [body] = eventName

local function spawnEventCreature(id)
	local zoneIds = {}
	for zoneId in pairs(Data.Zones) do
		table.insert(zoneIds, zoneId)
	end
	local zoneId = zoneIds[math.random(1, #zoneIds)]
	local phase = math.random(1, 3)
	local M = Data.Map
	local along = (phase - 1) * M.PhaseLength + math.random(10, M.PhaseLength - 10)
	local half = math.floor(M.Width / 2 - 20)
	local p = Data.ZonePoint(zoneId, along, math.random(-half, half))
	local minL, maxL = Data.PhaseLevels(phase)
	local level = math.random(minL, maxL) + 5

	local body, size = api.buildCreature(id, "Normal", 1)
	body.CFrame = CFrame.new(p.X, Data.GroundY(p.X, p.Z) + size / 2, p.Z) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	body:SetAttribute("CreatureId", id)
	body:SetAttribute("Mutation", "Normal")
	body:SetAttribute("Level", level)
	body:SetAttribute("Zone", zoneId)
	body:SetAttribute("Phase", phase)
	local rarity = Data.Rarities[Data.Creatures[id].rarity]
	api.makeLabel(body, string.format('%s\n<font color="#%s">EVENTO • SECRETO</font> • Nv %d', Data.Creatures[id].name, rarity.color:ToHex(), level), UDim2.fromOffset(160, 42), size / 2 + 1.5, 80)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Capturar"
	prompt.ObjectText = Data.Creatures[id].name
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		api.tryCapture(player, body)
	end)
	body.Parent = api.creaturesFolder
	eventBodies[body] = Data.Creatures[id].event
	body.Destroying:Connect(function()
		eventBodies[body] = nil
	end)
	api.notifyAll(string.format("🌟 %s apareceu na %s (Fase %d)! Corra!", Data.Creatures[id].name, Data.Zones[zoneId].name, phase), "info")
end

local function clearEventCreatures(eventName)
	for body, ev in pairs(eventBodies) do
		if ev == eventName and body.Parent then
			body:Destroy()
		end
	end
end

local function countEvent(eventName)
	local n = 0
	for body, ev in pairs(eventBodies) do
		if ev == eventName and body.Parent and not body:GetAttribute("Busy") then
			n += 1
		end
	end
	return n
end

------------------------------------------------------------------
-- Decoração de Natal
------------------------------------------------------------------
local xmasModel = nil
local function buildXmas()
	if xmasModel then
		return
	end
	local m = Instance.new("Model")
	m.Name = "ArvoreDeNatal"
	local base = Vector3.new(26, Data.GroundY(26, -40), -40)
	local function part(size, pos, color, shape, mat)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = shape == "trunk"
		p.Size = size
		p.Position = base + pos
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape == "ball" then
			p.Shape = Enum.PartType.Ball
		elseif shape == "trunk" then
			p.Shape = Enum.PartType.Cylinder
			p.Orientation = Vector3.new(0, 0, 90)
		end
		p.Parent = m
		return p
	end
	part(Vector3.new(4, 2.5, 2.5), Vector3.new(0, 2, 0), Color3.fromRGB(110, 70, 40), "trunk")
	for i, s in ipairs({12, 9.5, 7, 4.5}) do
		local cone = Instance.new("Part")
		cone.Anchored = true
		cone.CanCollide = false
		cone.Size = Vector3.new(s, 4.5, s)
		cone.Position = base + Vector3.new(0, 2.5 + i * 3.6, 0)
		cone.Color = Color3.fromRGB(30, 130 + i * 10, 60)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = "rbxassetid://1033714" -- cone
		mesh.Scale = Vector3.new(s * 0.5, 4.5 * 0.9, s * 0.5)
		mesh.Parent = cone
		cone.Parent = m
	end
	local star = part(Vector3.new(2.2, 2.2, 2.2), Vector3.new(0, 19.5, 0), Color3.fromRGB(255, 220, 60), "ball", Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Range = 20
	light.Color = Color3.fromRGB(255, 230, 150)
	light.Parent = star
	local colors = {Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 160, 255), Color3.fromRGB(255, 210, 40), Color3.fromRGB(240, 90, 255)}
	for i = 1, 22 do
		local h = math.random() * 14 + 4
		local r = (16 - h) * 0.42 + 0.4
		local a = math.random() * math.pi * 2
		part(Vector3.new(0.8, 0.8, 0.8), Vector3.new(math.cos(a) * r, h, math.sin(a) * r), colors[(i % #colors) + 1], "ball", Enum.Material.Neon)
	end
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local gift = part(Vector3.new(2, 2, 2), Vector3.new(math.cos(a) * 6.5, 1, math.sin(a) * 6.5), colors[(i % #colors) + 1])
		gift.CanCollide = true
		part(Vector3.new(2.1, 0.4, 2.1), gift.Position - base + Vector3.new(0, 0.3, 0), Color3.fromRGB(255, 255, 255))
	end
	local sign = part(Vector3.new(0.4, 0.4, 0.4), Vector3.new(0, 23, 0), Color3.new(1, 1, 1))
	sign.Transparency = 1
	api.makeLabel(sign, '<font color="#FF6060">🎄 FELIZ NATAL!</font>\nO Curupira Noel está escondido nos biomas!', UDim2.fromOffset(260, 60), 0, 120)
	m.Parent = workspace
	xmasModel = m
end

local function removeXmas()
	if xmasModel then
		xmasModel:Destroy()
		xmasModel = nil
	end
end

------------------------------------------------------------------
-- Loop de eventos
------------------------------------------------------------------
local function setAttr(name, v)
	ReplicatedStorage:SetAttribute(name, v)
end

local function eventTick()
	local now = os.time()
	local moon = X.MoonActive(now)
	local weekend = X.WeekendActive(now)
	local boitata = X.BoitataActive(now)
	local natal = X.ChristmasActive(now)

	if moon ~= state.moon then
		state.moon = moon
		if moon then
			api.notifyAll("🌕 LUA CHEIA! Lendários e Secretos 3x mais comuns e o LOBISOMEM apareceu por 3 minutos!", "info")
			spawnEventCreature("Lobisomem")
		else
			clearEventCreatures("lua")
			api.notifyAll("🌑 A Lua Cheia passou. Volta em 20 minutos!", "info")
		end
	end
	if weekend ~= state.weekend then
		state.weekend = weekend
		if weekend then
			api.notifyAll("🎉 FIM DE SEMANA DO FOLCLORE: moedas x1.5 e Secretos 2x mais comuns até domingo!", "info")
		end
	end
	if boitata ~= state.boitata then
		state.boitata = boitata
		if boitata then
			api.notifyAll("🔥 HORA DO BOITATÁ (sábado 19h-21h): o Boitatá está 6x mais comum na Zona do Fogo!", "info")
		end
	end
	if natal ~= state.natal then
		state.natal = natal
		if natal then
			buildXmas()
		else
			removeXmas()
			clearEventCreatures("natal")
		end
	end
	-- Curupira Noel: 1 por vez durante o Natal; Lobisomem: até 2 na Lua Cheia
	if natal and countEvent("natal") == 0 and math.random() < 0.02 then
		spawnEventCreature("CurupiraNoel")
	end
	if moon and countEvent("lua") == 0 and math.random() < 0.15 then
		spawnEventCreature("Lobisomem")
	end

	setAttr("ExLua", moon)
	setAttr("ExLuaNext", moon and (X.Moon.duration - (now % X.Moon.every)) or X.MoonNext(now))
	setAttr("ExFimDeSemana", weekend)
	setAttr("ExBoitata", boitata)
	setAttr("ExNatal", natal)
end

------------------------------------------------------------------
-- Amigos e colegas de clã no servidor
------------------------------------------------------------------
local friendCache = {}
local function areFriends(a, b)
	local k = a.UserId < b.UserId and (a.UserId .. "_" .. b.UserId) or (b.UserId .. "_" .. a.UserId)
	if friendCache[k] == nil then
		local ok, res = pcall(function()
			return a:IsFriendsWith(b.UserId)
		end)
		friendCache[k] = ok and res or false
	end
	return friendCache[k]
end

local function socialTick()
	local list = Players:GetPlayers()
	for _, p in ipairs(list) do
		local rt = runtime[p]
		if rt then
			local friend, mate = false, false
			local myC = myClan(p)
			for _, o in ipairs(list) do
				if o ~= p and sessions[o] then
					if not friend and areFriends(p, o) then
						friend = true
					end
					if myC and myClan(o) == myC then
						mate = true
					end
				end
			end
			local changed = rt.exFriend ~= friend or rt.exClanMate ~= mate
			rt.exFriend, rt.exClanMate = friend, mate
			if changed then
				if friend then
					notify(p, "👫 Bônus de amigo ativo: +10% de moedas!", "success")
				end
				if mate then
					notify(p, "🏰 Bônus de clã ativo: +10% de moedas!", "success")
				end
				push(p)
			end
		end
	end
end

------------------------------------------------------------------
-- Troca segura
------------------------------------------------------------------
local trades = {}        -- [player] = {other =, offer = {uids}, ready = false, token = n}
local tradeRequests = {} -- [target] = {from =, t =}
local tradeToken = 0

local function invByUid(d)
	local t = {}
	for i, item in ipairs(d.inventory) do
		t[item.uid] = {index = i, item = item}
	end
	return t
end

local function describe(d, uids)
	local inv = invByUid(d)
	local list = {}
	for _, uid in ipairs(uids) do
		local e = inv[uid]
		if e then
			local c = Data.Creatures[e.item.id]
			table.insert(list, {uid = uid, id = e.item.id, name = api.displayName(e.item.id, e.item.mutation), rarity = c.rarity, evo = e.item.evo or 0, level = e.item.level or 1})
		end
	end
	return list
end

local function myInventoryList(d)
	local list = {}
	for _, item in ipairs(d.inventory) do
		local c = Data.Creatures[item.id]
		if c then
			table.insert(list, {uid = item.uid, id = item.id, name = api.displayName(item.id, item.mutation), rarity = c.rarity, evo = item.evo or 0, level = item.level or 1, income = Data.ItemIncome(item)})
		end
	end
	table.sort(list, function(a, b) return a.income > b.income end)
	return list
end

local function tradeUpdate(a)
	local t = trades[a]
	if not t then
		return
	end
	local b = t.other
	local tb = trades[b]
	if not tb then
		return
	end
	local da, db = sessions[a], sessions[b]
	Ev:FireClient(a, {type = "tradeUpdate", mine = describe(da, t.offer), theirs = describe(db, tb.offer), myReady = t.ready, theirReady = tb.ready, other = b.DisplayName})
end

local function closeTrade(p, reason)
	local t = trades[p]
	if not t then
		return
	end
	local o = t.other
	trades[p] = nil
	if trades[o] and trades[o].other == p then
		trades[o] = nil
		Ev:FireClient(o, {type = "tradeClose", reason = reason})
	end
	if p.Parent then
		Ev:FireClient(p, {type = "tradeClose", reason = reason})
	end
end

local function executeTrade(a, b)
	local ta, tb = trades[a], trades[b]
	local da, db = sessions[a], sessions[b]
	if not ta or not tb or not da or not db or not ta.ready or not tb.ready then
		return
	end
	local ia, ib = invByUid(da), invByUid(db)
	for _, uid in ipairs(ta.offer) do
		if not ia[uid] then
			closeTrade(a, "Uma criatura não está mais disponível.")
			return
		end
	end
	for _, uid in ipairs(tb.offer) do
		if not ib[uid] then
			closeTrade(a, "Uma criatura não está mais disponível.")
			return
		end
	end
	if #da.inventory - #ta.offer + #tb.offer > api.slotsFor(a) then
		closeTrade(a, a.DisplayName .. " não tem espaço na base.")
		return
	end
	if #db.inventory - #tb.offer + #ta.offer > api.slotsFor(b) then
		closeTrade(a, b.DisplayName .. " não tem espaço na base.")
		return
	end
	local function take(d, uids)
		local out = {}
		local set = {}
		for _, uid in ipairs(uids) do
			set[uid] = true
		end
		for i = #d.inventory, 1, -1 do
			if set[d.inventory[i].uid] then
				table.insert(out, table.remove(d.inventory, i))
			end
		end
		return out
	end
	local fromA, fromB = take(da, ta.offer), take(db, tb.offer)
	for _, item in ipairs(fromA) do
		table.insert(db.inventory, item)
	end
	for _, item in ipairs(fromB) do
		table.insert(da.inventory, item)
	end
	trades[a], trades[b] = nil, nil
	Ev:FireClient(a, {type = "tradeClose", reason = "✅ Troca concluída!", ok = true})
	Ev:FireClient(b, {type = "tradeClose", reason = "✅ Troca concluída!", ok = true})
	notify(a, "🤝 Troca com " .. b.DisplayName .. " concluída!", "success")
	notify(b, "🤝 Troca com " .. a.DisplayName .. " concluída!", "success")
	api.inventoryChanged(a)
	api.inventoryChanged(b)
	task.spawn(api.saveData, a)
	task.spawn(api.saveData, b)
end

local function checkBothReady(a)
	local ta = trades[a]
	if not ta then
		return
	end
	local b = ta.other
	local tb = trades[b]
	if ta.ready and tb and tb.ready then
		tradeToken += 1
		local token = tradeToken
		ta.token, tb.token = token, token
		Ev:FireClient(a, {type = "tradeCountdown", secs = 3})
		Ev:FireClient(b, {type = "tradeCountdown", secs = 3})
		task.delay(3, function()
			if trades[a] and trades[b] and trades[a].token == token and trades[b].token == token then
				executeTrade(a, b)
			end
		end)
	end
end

------------------------------------------------------------------
-- Ações do cliente
------------------------------------------------------------------
local handlers = {}

handlers.state = function(player)
	push(player)
end

handlers.claimDaily = function(player)
	local d = sessions[player]
	local ex = ensure(d)
	if ex.dailyClaimed == (d.lastDaily or 0) then
		notify(player, "📅 Você já pegou o prêmio de hoje. Volte amanhã!", "fail")
		return
	end
	ex.dailyClaimed = d.lastDaily or 0
	local day = ((math.max(1, d.streak or 1) - 1) % 7) + 1
	local r = X.Daily[day]
	grant(player, r, string.format("📅 Prêmio do dia %d", day))
	addSeasonXP(player, X.Season.xp.daily)
	push(player)
end

handlers.claimVip = function(player)
	local d = sessions[player]
	local ex = ensure(d)
	if not hasPass(player, "VIP") then
		notify(player, "👑 Esse baú é só para VIP.", "fail")
		return
	end
	if ex.vipClaimed == (d.lastDaily or 0) then
		notify(player, "👑 Baú VIP já aberto hoje.", "fail")
		return
	end
	ex.vipClaimed = d.lastDaily or 0
	grant(player, {kind = "coins", amount = X.VipDaily.coins}, "👑 Baú VIP")
	grant(player, {kind = "Sorte", amount = X.VipDaily.luck}, "👑 Baú VIP")
	push(player)
end

handlers.claimAlbum = function(player, zoneId)
	local d = sessions[player]
	local ex = ensure(d)
	if type(zoneId) ~= "string" or ex.album[zoneId] then
		return
	end
	local list = zoneId == "folklore" and X.FolkloreList() or (Data.Zones[zoneId] and X.AlbumZone(zoneId))
	if not list then
		return
	end
	for _, id in ipairs(list) do
		if not ex.discovered[id] then
			notify(player, "📖 Ainda faltam criaturas nesse álbum!", "fail")
			return
		end
	end
	ex.album[zoneId] = true
	if zoneId == "folklore" then
		d.coins += X.FolkloreReward * bestZoneMult(d)
		notify(player, string.format("🏆 MESTRE DO FOLCLORE! +%s moedas e 1 Ovo Lendário!", fmt(X.FolkloreReward * bestZoneMult(d))), "success")
		ex.eggs += 1
		api.notifyAll(string.format("🏆 %s completou TODAS as lendas do folclore!", player.DisplayName), "info")
	else
		local amount = X.AlbumReward * Data.Zones[zoneId].mult
		d.coins += amount
		notify(player, string.format("📖 Álbum da %s completo! +%s moedas", Data.Zones[zoneId].name, fmt(amount)), "success")
	end
	addSeasonXP(player, 150)
	api.inventoryChanged(player)
	push(player)
end

handlers.openEgg = function(player, id)
	local d = sessions[player]
	local ex = ensure(d)
	if ex.eggs <= 0 or type(id) ~= "string" then
		return
	end
	local ok = false
	for _, lid in ipairs(X.LegendaryList()) do
		if lid == id then
			ok = true
		end
	end
	if not ok then
		return
	end
	if #d.inventory >= api.slotsFor(player) then
		notify(player, "🎒 Base cheia! Venda uma criatura antes de abrir o ovo.", "fail")
		return
	end
	ex.eggs -= 1
	local item = makeItem(d, id, "Normal", 0)
	table.insert(d.inventory, item)
	notify(player, string.format("🥚 Nasceu: %s (Lendário) Nv %d!", api.displayName(item.id, item.mutation), item.level), "success")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		api.CaptureFX:FireAllClients(root.Position, "Legendary", true)
	end
	api.inventoryChanged(player)
	push(player)
end

handlers.claimSeason = function(player, level, premium)
	local d = sessions[player]
	local ex = ensure(d)
	level = tonumber(level)
	if not level or level < 1 or level > X.Season.levels or level ~= math.floor(level) then
		return
	end
	if level > seasonLevel(ex) then
		notify(player, "🎫 Você ainda não chegou nesse nível.", "fail")
		return
	end
	local track = premium and ex.season.prem or ex.season.free
	if track[tostring(level)] then
		return
	end
	if premium and not hasPass(player, "PasseTemporada") then
		local gp = Data.GamePasses.PasseTemporada
		if gp and gp.id > 0 then
			MarketplaceService:PromptGamePassPurchase(player, gp.id)
		else
			notify(player, "🎫 O Passe Premium ainda não está à venda.", "fail")
		end
		return
	end
	local reward = X.SeasonReward(level, premium)
	if grant(player, reward, string.format("🎫 Passe nível %d", level)) then
		track[tostring(level)] = true
	end
	push(player)
end

handlers.buyProduct = function(player, key)
	local p = type(key) == "string" and X.Products[key]
	if not p then
		return
	end
	if p.id > 0 then
		MarketplaceService:PromptProductPurchase(player, p.id)
	else
		notify(player, "🛒 Esse produto ainda não está à venda.", "fail")
	end
end

handlers.buyPass = function(player, key)
	local gp = type(key) == "string" and Data.GamePasses[key]
	if gp and gp.id > 0 then
		MarketplaceService:PromptGamePassPurchase(player, gp.id)
	else
		notify(player, "⭐ Esse passe ainda não está à venda.", "fail")
	end
end

handlers.rankings = function(player)
	Ev:FireClient(player, {type = "rankings", data = rankings})
end

-- troca
handlers.tradePlayers = function(player)
	local list = {}
	for _, o in ipairs(Players:GetPlayers()) do
		if o ~= player and sessions[o] then
			table.insert(list, {id = o.UserId, name = o.DisplayName, busy = trades[o] ~= nil})
		end
	end
	Ev:FireClient(player, {type = "tradePlayers", list = list})
end

handlers.tradeRequest = function(player, targetId)
	local target = Players:GetPlayerByUserId(tonumber(targetId) or 0)
	if not target or target == player or not sessions[target] then
		return
	end
	if trades[player] or trades[target] then
		notify(player, "🤝 Um de vocês já está numa troca.", "fail")
		return
	end
	if throttle(player, "tradeReq", 5) then
		notify(player, "Aguarde um pouco para pedir de novo.", "fail")
		return
	end
	tradeRequests[target] = {from = player, t = os.clock()}
	Ev:FireClient(target, {type = "tradeInvite", fromId = player.UserId, from = player.DisplayName})
	notify(player, "🤝 Pedido de troca enviado para " .. target.DisplayName .. ".", "info")
end

handlers.tradeRespond = function(player, fromId, accept)
	local req = tradeRequests[player]
	tradeRequests[player] = nil
	if not req or req.from.UserId ~= tonumber(fromId) or os.clock() - req.t > 60 then
		return
	end
	local from = req.from
	if not accept then
		notify(from, "🤝 " .. player.DisplayName .. " recusou a troca.", "fail")
		return
	end
	if not from.Parent or trades[from] or trades[player] or not sessions[from] then
		return
	end
	trades[from] = {other = player, offer = {}, ready = false}
	trades[player] = {other = from, offer = {}, ready = false}
	Ev:FireClient(from, {type = "tradeOpen", other = player.DisplayName, inventory = myInventoryList(sessions[from]), max = X.TradeMaxItems})
	Ev:FireClient(player, {type = "tradeOpen", other = from.DisplayName, inventory = myInventoryList(sessions[player]), max = X.TradeMaxItems})
	tradeUpdate(from)
	tradeUpdate(player)
end

handlers.tradeSet = function(player, uids)
	local t = trades[player]
	if not t or type(uids) ~= "table" then
		return
	end
	local inv = invByUid(sessions[player])
	local clean, seen = {}, {}
	for _, uid in ipairs(uids) do
		if type(uid) == "string" and inv[uid] and not seen[uid] and #clean < X.TradeMaxItems then
			seen[uid] = true
			table.insert(clean, uid)
		end
	end
	t.offer = clean
	t.ready = false
	t.token = nil
	local tb = trades[t.other]
	if tb then
		tb.ready = false
		tb.token = nil
	end
	tradeUpdate(player)
	tradeUpdate(t.other)
end

handlers.tradeReady = function(player, ready)
	local t = trades[player]
	if not t then
		return
	end
	t.ready = ready == true
	if not t.ready then
		t.token = nil
		if trades[t.other] then
			trades[t.other].token = nil
		end
	end
	tradeUpdate(player)
	tradeUpdate(t.other)
	checkBothReady(player)
end

handlers.tradeCancel = function(player)
	closeTrade(player, "❌ Troca cancelada.")
end

-- clãs
handlers.clanCreate = function(player, name, tag)
	local d = sessions[player]
	local ex = ensure(d)
	if ex.clan then
		notify(player, "🏰 Saia do seu clã antes de criar outro.", "fail")
		return
	end
	if type(name) ~= "string" or type(tag) ~= "string" then
		return
	end
	name = string.gsub(name, "^%s+", "")
	name = string.gsub(name, "%s+$", "")
	tag = string.upper(string.gsub(tag, "%s", ""))
	if #name < X.Clan.nameMin or #name > X.Clan.nameMax or not string.match(name, "^[%w ]+$") then
		notify(player, "🏰 Nome do clã: 3 a 16 letras ou números.", "fail")
		return
	end
	if #tag < 2 or #tag > 4 or not string.match(tag, "^[%w]+$") then
		notify(player, "🏰 Sigla: 2 a 4 letras ou números.", "fail")
		return
	end
	if d.coins < X.Clan.createCost then
		notify(player, string.format("🏰 Criar um clã custa %s moedas.", fmt(X.Clan.createCost)), "fail")
		return
	end
	if throttle(player, "clan", 3) then
		return
	end
	if not filterText(name, player.UserId) or not filterText(tag, player.UserId) then
		notify(player, "🏰 Esse nome não é permitido. Tente outro.", "fail")
		return
	end
	local ok, msg = updateClan(name, function(old)
		if old and not old.deleted then
			return nil, "Já existe um clã com esse nome."
		end
		return {name = name, tag = tag, owner = player.UserId, members = {[tostring(player.UserId)] = player.DisplayName}, points = 0, created = os.time()}
	end)
	if not ok then
		notify(player, "🏰 " .. (msg or "Não deu para criar o clã."), "fail")
		return
	end
	d.coins -= X.Clan.createCost
	ex.clan = name
	notify(player, string.format("🏰 Clã [%s] %s criado! Convide amigos em ⭐ Mais > Clã.", tag, name), "success")
	api.notifyAll(string.format("🏰 %s fundou o clã [%s] %s!", player.DisplayName, tag, name), "info")
	updateHeadTag(player)
	api.sendState(player)
	push(player)
end

handlers.clanInvite = function(player, targetId)
	local name = myClan(player)
	local target = Players:GetPlayerByUserId(tonumber(targetId) or 0)
	if not name or not target or target == player or not sessions[target] then
		return
	end
	if myClan(target) then
		notify(player, target.DisplayName .. " já está em um clã.", "fail")
		return
	end
	if throttle(player, "clanInv", 3) then
		return
	end
	local c = getClan(name)
	if not c then
		return
	end
	clanInvites[target] = {clan = name, from = player, t = os.clock()}
	Ev:FireClient(target, {type = "clanInvite", clan = name, tag = c.tag, from = player.DisplayName})
	notify(player, "🏰 Convite enviado para " .. target.DisplayName .. ".", "info")
end

handlers.clanRespond = function(player, accept)
	local inv = clanInvites[player]
	clanInvites[player] = nil
	if not inv or os.clock() - inv.t > 90 or not accept or myClan(player) then
		return
	end
	local ok, msg = updateClan(inv.clan, function(old)
		if not old or old.deleted then
			return nil, "Esse clã não existe mais."
		end
		local n = 0
		for _ in pairs(old.members) do
			n += 1
		end
		if n >= X.Clan.maxMembers then
			return nil, "O clã está cheio."
		end
		old.members[tostring(player.UserId)] = player.DisplayName
		return old
	end)
	if not ok then
		notify(player, "🏰 " .. (msg or "Não deu para entrar."), "fail")
		return
	end
	sessions[player].ex.clan = inv.clan
	notify(player, "🏰 Você entrou no clã " .. inv.clan .. "!", "success")
	if inv.from.Parent then
		notify(inv.from, "🏰 " .. player.DisplayName .. " entrou no clã!", "success")
	end
	updateHeadTag(player)
	push(player)
	if inv.from.Parent then
		push(inv.from)
	end
end

local function removeFromClan(name, userId)
	return updateClan(name, function(old)
		if not old then
			return nil
		end
		old.members[tostring(userId)] = nil
		if old.owner == userId then
			local nextOwner = nil
			for uid in pairs(old.members) do
				nextOwner = tonumber(uid)
				break
			end
			if not nextOwner then
				old.deleted = true -- clã vazio: some (o nome fica livre)
				old.owner = 0
			else
				old.owner = nextOwner
			end
		end
		return old
	end)
end

handlers.clanLeave = function(player)
	local d = sessions[player]
	local name = myClan(player)
	if not name or throttle(player, "clan", 3) then
		return
	end
	removeFromClan(name, player.UserId)
	d.ex.clan = nil
	notify(player, "🏰 Você saiu do clã.", "info")
	updateHeadTag(player)
	push(player)
end

handlers.clanKick = function(player, targetId)
	local name = myClan(player)
	targetId = tonumber(targetId)
	local c = name and getClan(name, true)
	if not c or c.owner ~= player.UserId or not targetId or targetId == player.UserId then
		return
	end
	removeFromClan(name, targetId)
	local target = Players:GetPlayerByUserId(targetId)
	if target and sessions[target] and sessions[target].ex then
		sessions[target].ex.clan = nil
		notify(target, "🏰 Você foi removido do clã.", "fail")
		updateHeadTag(target)
		push(target)
	end
	push(player)
end

------------------------------------------------------------------
-- Compras (produtos do desenvolvedor)
------------------------------------------------------------------
local function processReceipt(info)
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local d = player and sessions[player]
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ex = ensure(d)
	if ex.receipts[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local product = nil
	for _, p in pairs(X.Products) do
		if p.id == info.ProductId then
			product = p
		end
	end
	if not product then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if product.kind == "coins" then
		local amount = math.max(10000, api.calcIncome(player) * product.amount)
		d.coins += amount
		notify(player, string.format("💰 Obrigado! +%s moedas!", fmt(amount)), "success")
		api.inventoryChanged(player)
	else
		grant(player, {kind = product.kind, amount = product.amount}, "🛒 Obrigado")
	end
	ex.receipts[info.PurchaseId] = os.time()
	-- guarda só os 40 recibos mais recentes
	local n, oldestK, oldestT = 0, nil, math.huge
	for k, t in pairs(ex.receipts) do
		n += 1
		if t < oldestT then
			oldestK, oldestT = k, t
		end
	end
	if n > 40 and oldestK then
		ex.receipts[oldestK] = nil
	end
	api.saveData(player)
	push(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

------------------------------------------------------------------
-- Inicialização
------------------------------------------------------------------
function Extras.Init(a)
	api = a
	sessions = a.sessions
	runtime = a.runtime

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	Ev = remotes:FindFirstChild("ExtrasEvent")
	if not Ev then
		Ev = Instance.new("RemoteEvent")
		Ev.Name = "ExtrasEvent"
		Ev.Parent = remotes
	end

	Ev.OnServerEvent:Connect(function(player, action, ...)
		if type(action) ~= "string" or not handlers[action] or not sessions[player] then
			return
		end
		if throttle(player, "any_" .. action, action == "tradeSet" and 0.05 or 0.25) then
			return
		end
		local ok, err = pcall(handlers[action], player, ...)
		if not ok then
			warn("[Extras] erro em", action, err)
		end
	end)

	MarketplaceService.ProcessReceipt = processReceipt

	-- quando o jogador compra o VIP/Passe dentro do jogo
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			task.wait(0.5)
			updateHeadTag(player)
			push(player)
		end
	end)

	local function onPlayer(player)
		task.spawn(function()
			-- espera o GameServer carregar os dados
			for _ = 1, 60 do
				if sessions[player] or not player.Parent then
					break
				end
				task.wait(0.5)
			end
			local d = sessions[player]
			if not d then
				return
			end
			local ex = ensure(d)
			-- confere se ainda é membro do clã
			if ex.clan then
				local c = getClan(ex.clan, true)
				if not c or not c.members or not c.members[tostring(player.UserId)] then
					ex.clan = nil
				end
			end
			scanDiscovered(player)
			push(player)
			player.CharacterAdded:Connect(function(char)
				char:WaitForChild("Head", 10)
				task.wait(1)
				updateHeadTag(player)
			end)
			if player.Character then
				updateHeadTag(player)
			end
			task.wait(6)
			if player.Parent and ex.dailyClaimed ~= (d.lastDaily or 0) then
				Ev:FireClient(player, {type = "dailyPopup"})
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end

	Players.PlayerRemoving:Connect(function(player)
		closeTrade(player, "O outro jogador saiu.")
		tradeRequests[player] = nil
		clanInvites[player] = nil
		cooldown[player] = nil
		pushRanks(player)
	end)

	-- eventos
	task.spawn(function()
		while true do
			local ok, err = pcall(eventTick)
			if not ok then
				warn("[Extras] eventos:", err)
			end
			task.wait(2)
		end
	end)

	-- álbum + amigos/clã
	task.spawn(function()
		while true do
			task.wait(5)
			for _, p in ipairs(Players:GetPlayers()) do
				pcall(scanDiscovered, p)
			end
			pcall(socialTick)
			-- atualiza o cache dos clãs de quem está online (a cada ~60s cada)
			for _, p in ipairs(Players:GetPlayers()) do
				local name = myClan(p)
				if name then
					local before = cachedClan(name)
					pcall(getClan, name)
					if cachedClan(name) ~= before then
						pcall(updateHeadTag, p)
						pcall(push, p)
					end
				end
			end
		end
	end)

	-- clãs e rankings
	task.spawn(function()
		task.wait(20)
		while true do
			pcall(flushClans)
			for _, p in ipairs(Players:GetPlayers()) do
				pcall(pushRanks, p)
				task.wait(1)
			end
			pcall(fetchRanks)
			task.wait(150)
		end
	end)

	game:BindToClose(function()
		pcall(flushClans)
	end)
end

return Extras
