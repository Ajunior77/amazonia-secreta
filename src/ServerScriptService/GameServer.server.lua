-- GameServer v2: captura, bases, pets, eventos, roubo, gamepasses
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local Data = require(ReplicatedStorage:WaitForChild("Data"))
local Visuals = require(ReplicatedStorage:WaitForChild("Visuals"))
require(ReplicatedStorage:WaitForChild("ExtrasData"))
local Extras = require(script.Parent:WaitForChild("Extras"))
local S = Data.Settings

local FLEE_CHANCE = 0.35

local store = nil
pcall(function()
	store = DataStoreService:GetDataStore("CatchGameData_v1")
end)

------------------------------------------------------------------
-- Remotes
------------------------------------------------------------------
local remotes = ReplicatedStorage:FindFirstChild("Remotes")
if not remotes then
	remotes = Instance.new("Folder")
	remotes.Name = "Remotes"
	remotes.Parent = ReplicatedStorage
end

local function getRemote(name)
	local r = remotes:FindFirstChild(name)
	if not r then
		r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = remotes
	end
	return r
end

local BuyBox = getRemote("BuyBox")
local Notify = getRemote("Notify")
local StateUpdate = getRemote("StateUpdate")
local RequestState = getRemote("RequestState")
local UnlockZone = getRemote("UnlockZone")
local SellItem = getRemote("SellItem")
local GiftItem = getRemote("GiftItem")
local LockBase = getRemote("LockBase")
local Rebirth = getRemote("Rebirth")
local RedeemCode = getRemote("RedeemCode")
local UnlockPhase = getRemote("UnlockPhase")
local SpinResult = getRemote("SpinResult")
local MountRemote = getRemote("Mount")
local MountState = getRemote("MountState")
local CaptureFX = getRemote("CaptureFX")

------------------------------------------------------------------
-- Pastas
------------------------------------------------------------------
local function getFolder(name)
	local f = workspace:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = workspace
	end
	return f
end

local zonesFolder = getFolder("Zones")
local creaturesFolder = getFolder("Creatures")
local plotsFolder = getFolder("Plots")
local followersFolder = getFolder("Followers")

------------------------------------------------------------------
-- Visual
------------------------------------------------------------------
local function makeLabel(parent, text, size, offsetY, maxDistance)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = maxDistance
	gui.Parent = parent

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.RichText = true
	label.Font = Enum.Font.GothamBold
	label.Parent = gui
	return gui
end

-- aparência de cada criatura vem do módulo Visuals
local function buildCreature(id, mutationName, scale)
	return Visuals.Build(id, mutationName, scale)
end

local function displayName(id, mutationName)
	local prefix = (mutationName and mutationName ~= "Normal") and (mutationName .. " ") or ""
	return prefix .. Data.Creatures[id].name
end

------------------------------------------------------------------
-- Mapa: zonas, biomas e decoração (módulo World)
------------------------------------------------------------------
local World = require(script.Parent:WaitForChild("World"))
local roulettes = World.Build(Data, makeLabel)
local M = Data.Map

------------------------------------------------------------------
-- Mapa: bases (plots)
------------------------------------------------------------------
-- 6 bases no centro, entre os caminhos dos biomas
local PLOT_POSITIONS = {}
for _, ang in ipairs({90, 270, 30, 150, 210, 330}) do
	local a = math.rad(ang)
	table.insert(PLOT_POSITIONS, Vector3.new(math.cos(a) * 78, 0, math.sin(a) * 78))
end
local PLOT_SIZE = 36

local plots = {}
for i, pos in ipairs(PLOT_POSITIONS) do
	local plot = plotsFolder:FindFirstChild("Plot" .. i)
	if not plot then
		plot = Instance.new("Part")
		plot.Name = "Plot" .. i
		plot.Anchored = true
		plot.Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE)
		plot.Position = pos + Vector3.new(0, 0.5, 0)
		plot.Color = Color3.fromRGB(70, 70, 85)
		plot.Material = Enum.Material.WoodPlanks
		plot.Parent = plotsFolder

		local sign = Instance.new("Part")
		sign.Name = "Sign"
		sign.Anchored = true
		sign.CanCollide = false
		sign.Transparency = 1
		sign.Size = Vector3.new(1, 1, 1)
		sign.Position = pos + Vector3.new(0, 12, 0)
		sign.Parent = plot
		makeLabel(sign, "Base livre", UDim2.fromOffset(200, 44), 0, 110).Name = "OwnerLabel"

		local display = Instance.new("Folder")
		display.Name = "Display"
		display.Parent = plot
	end
	plots[i] = {part = plot, owner = nil}
end

local function setPlotLabel(plotInfo, text)
	local gui = plotInfo.part.Sign:FindFirstChild("OwnerLabel")
	if gui then
		gui.TextLabel.Text = text
	end
end

------------------------------------------------------------------
-- Sessões
------------------------------------------------------------------
local sessions = {}   -- [player] = dados salvos
local runtime = {}    -- [player] = estado temporário
local loadFailed = {}

local currentEvent = nil -- "rainbow" | "legendary" | nil
local mountsOwned -- forward

local function defaultData()
	return {
		coins = 0, captures = 0, inventory = {}, owned = {Basica = true}, equipped = "Basica",
		zones = {GrassZone = true}, phases = {GrassZone = 1}, rebirths = 0, lastOnline = 0, lastDaily = 0, streak = 0, codes = {},
		xp = 0, quests = {day = 0, progress = {}, claimed = {}},
	}
end

local function slotsFor(player)
	local rt = runtime[player]
	local bonus = (rt and rt.passes.BaseMaior) and S.BaseMaiorBonus or 0
	return S.BaseSlots + bonus
end

local function incomeMultiplier(player)
	local d = sessions[player]
	local rt = runtime[player]
	local mult = 1 + (d and d.rebirths or 0) * S.RebirthBonus
	if rt and rt.passes.VIP then
		mult *= 2
	end
	if d and d.boosts and (d.boosts.Moedas or 0) > os.time() then
		mult *= 2 -- Poção de Moedas
	end
	mult *= Extras.IncomeMult(player)
	return mult
end

local function calcIncome(player)
	local d = sessions[player]
	if not d then
		return 0
	end
	local total = 0
	for _, item in ipairs(d.inventory) do
		total += Data.ItemIncome(item)
	end
	return math.floor(total * incomeMultiplier(player))
end

local function notifyAll(text, kind)
	Notify:FireAllClients(text, kind)
end

------------------------------------------------------------------
-- Base: exibir criaturas + pets seguindo
------------------------------------------------------------------
local refreshBase -- forward
local tryStealHandler -- forward

local function sortedInventory(d)
	local list = table.clone(d.inventory)
	table.sort(list, function(a, b)
		return Data.ItemIncome(a) > Data.ItemIncome(b)
	end)
	return list
end

local function refreshFollowers(player)
	local d = sessions[player]
	local rt = runtime[player]
	if not d or not rt then
		return
	end
	local top = Data.PickTeam(d)
	local key = ""
	for i = 1, math.min(3, #top) do
		key ..= top[i].uid .. ";"
	end
	if key == rt.followerKey then
		return
	end
	rt.followerKey = key
	for _, m in ipairs(rt.followers) do
		m:Destroy()
	end
	rt.followers = {}
	for i = 1, math.min(3, #top) do
		local item = top[i]
		local body = buildCreature(item.id, item.mutation, 0.55)
		body.Name = "Follower"
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			body.CFrame = root.CFrame
		end
		body.Parent = followersFolder
		table.insert(rt.followers, body)
	end
end

refreshBase = function(player)
	local d = sessions[player]
	local rt = runtime[player]
	if not d or not rt or not rt.plot then
		return
	end
	local plotPart = rt.plot.part
	local display = plotPart.Display
	display:ClearAllChildren()

	local list = sortedInventory(d)
	local cols = 6
	local spacing = 5.5
	local origin = plotPart.Position + Vector3.new(-spacing * (cols - 1) / 2, 0.5, -spacing * (cols - 1) / 2)
	for i, item in ipairs(list) do
		if i > 36 then
			break
		end
		local col = (i - 1) % cols
		local row = math.floor((i - 1) / cols)
		local body, size = buildCreature(item.id, item.mutation, 0.6)
		body.CFrame = CFrame.new(origin + Vector3.new(col * spacing, size / 2, row * spacing))
		body:SetAttribute("OwnerId", player.UserId)
		body:SetAttribute("Uid", item.uid)
		makeLabel(body, string.format("%s\n<font color=\"#7CFF8C\">+%s/s</font>", displayName(item.id, item.mutation), Data.Format(Data.ItemIncome(item))), UDim2.fromOffset(130, 36), size / 2 + 1.2, 35)

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "StealPrompt"
		prompt.ActionText = "Roubar"
		prompt.ObjectText = displayName(item.id, item.mutation)
		prompt.HoldDuration = S.StealHold
		prompt.MaxActivationDistance = 8
		prompt.RequiresLineOfSight = false
		prompt.Parent = body
		local uid = item.uid
		prompt.Triggered:Connect(function(thief)
			tryStealHandler(thief, player, uid)
		end)

		body.Parent = display
	end
	refreshFollowers(player)
end

------------------------------------------------------------------
-- Montarias
------------------------------------------------------------------
local function hasMount(player, mountId)
	local m = Data.Mounts[mountId]
	local rt = runtime[player]
	if not m or not rt then
		return false
	end
	if S.TestMountsInStudio and RunService:IsStudio() then
		return true
	end
	return rt.passes[m.pass] == true
end

mountsOwned = function(player)
	local t = {}
	for id in pairs(Data.Mounts) do
		t[id] = hasMount(player, id)
	end
	return t
end

------------------------------------------------------------------
-- Nível, título e missões
------------------------------------------------------------------
local function bestZoneMult(d)
	local best = 1
	for zoneId in pairs(d.zones) do
		best = math.max(best, Data.Zones[zoneId] and Data.Zones[zoneId].mult or 1)
	end
	return best
end

local function updateTag(player)
	local d = sessions[player]
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not d or not head then
		return
	end
	local tag = head:FindFirstChild("LevelTag")
	if not tag then
		tag = makeLabel(head, "", UDim2.fromOffset(200, 34), 2.6, 60)
		tag.Name = "LevelTag"
		tag.AlwaysOnTop = false
	end
	local level = Data.LevelFromXP(d.xp)
	tag.TextLabel.Text = string.format('<font color="#FFD700">Nv %d</font> • %s', level, Data.TitleFor(level))
end

local sendState -- forward

local function addXP(player, amount)
	local d = sessions[player]
	if not d then
		return
	end
	local before = Data.LevelFromXP(d.xp)
	d.xp = (d.xp or 0) + amount
	local after = Data.LevelFromXP(d.xp)
	if after > before then
		local reward = 50 * after * bestZoneMult(d)
		d.coins += reward
		Notify:FireClient(player, string.format("⭐ SUBIU PARA O NÍVEL %d (%s)! +%s moedas", after, Data.TitleFor(after), Data.Format(reward)), "success")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			CaptureFX:FireAllClients(root.Position, "Legendary", true)
		end
		updateTag(player)
	end
end

local function ensureQuestDay(d)
	local today = math.floor(os.time() / 86400)
	if not d.quests or d.quests.day ~= today then
		d.quests = {day = today, progress = {}, claimed = {}}
	end
end

local function questProgress(player, qid, amount)
	Extras.Progress(player, qid, amount or 1)
	local d = sessions[player]
	if not d then
		return
	end
	ensureQuestDay(d)
	for _, q in ipairs(Data.Quests) do
		if q.id == qid and not d.quests.claimed[qid] then
			d.quests.progress[qid] = math.min(q.goal, (d.quests.progress[qid] or 0) + (amount or 1))
			if d.quests.progress[qid] >= q.goal then
				d.quests.claimed[qid] = true
				local reward = q.reward * bestZoneMult(d)
				d.coins += reward
				Notify:FireClient(player, string.format("📜 Missão completa: %s! +%s moedas", string.format(q.text, q.goal), Data.Format(reward)), "success")
				addXP(player, 60)
			end
		end
	end
end

local function questList(d)
	ensureQuestDay(d)
	local list = {}
	for _, q in ipairs(Data.Quests) do
		table.insert(list, {
			text = string.format(q.text, q.goal),
			progress = d.quests.progress[q.id] or 0,
			goal = q.goal,
			done = d.quests.claimed[q.id] == true,
			reward = q.reward * bestZoneMult(d),
		})
	end
	return list
end

------------------------------------------------------------------
-- Estado para o cliente
------------------------------------------------------------------
sendState = function(player)
	local d = sessions[player]
	local rt = runtime[player]
	if not d or not rt then
		return
	end
	local counts = {}
	local stacksByKey = {}
	local stacks = {}
	for _, item in ipairs(d.inventory) do
		counts[item.id] = (counts[item.id] or 0) + 1
		local key = item.id .. "|" .. item.mutation .. "|" .. (item.evo or 0)
		local st = stacksByKey[key]
		if not st then
			st = {id = item.id, mutation = item.mutation, evo = item.evo or 0, count = 0, income = Data.ItemIncome(item), sell = Data.SellPrice(item)}
			stacksByKey[key] = st
			table.insert(stacks, st)
		end
		st.count += 1
	end
	table.sort(stacks, function(a, b)
		return a.income > b.income
	end)

	local now = os.time()
	StateUpdate:FireClient(player, {
		coins = d.coins,
		income = calcIncome(player),
		captures = d.captures,
		owned = d.owned,
		equipped = d.equipped,
		counts = counts,
		stacks = stacks,
		zones = d.zones,
		rebirths = d.rebirths,
		rebirthCost = Data.RebirthCost(d.rebirths),
		multiplier = incomeMultiplier(player),
		used = #d.inventory,
		slots = slotsFor(player),
		passes = rt.passes,
		lockLeft = math.max(0, rt.lockedUntil - now),
		lockCooldown = math.max(0, rt.lockCooldownUntil - now),
		streak = d.streak,
		carrying = rt.carrying and displayName(rt.carrying.item.id, rt.carrying.item.mutation) or nil,
		phases = d.phases,
		mounts = mountsOwned(player),
		mounted = rt.mountId,
		level = Data.LevelFromXP(d.xp),
		xp = d.xp or 0,
		xpThis = Data.XPForLevel(Data.LevelFromXP(d.xp)),
		xpNext = Data.XPForLevel(Data.LevelFromXP(d.xp) + 1),
		quests = questList(d),
		items = d.items,
		boosts = {Sorte = math.max(0, (d.boosts.Sorte or 0) - now), Moedas = math.max(0, (d.boosts.Moedas or 0) - now)},
		trophies = d.trophies or 0,
	})
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Moedas.Value = math.min(d.coins, 2 ^ 31 - 1)
		ls.Rebirths.Value = d.rebirths
	end
end

local function inventoryChanged(player)
	refreshBase(player)
	sendState(player)
end

------------------------------------------------------------------
-- Salvar / carregar
------------------------------------------------------------------
local function loadData(player)
	local d = defaultData()
	if store then
		local ok, saved = pcall(function()
			return store:GetAsync("player_" .. player.UserId)
		end)
		if ok then
			if type(saved) == "table" then
				for k, v in pairs(saved) do
					d[k] = v
				end
			end
		else
			loadFailed[player] = true
			warn("[GameServer] Não foi possível carregar dados (ative o acesso às APIs nas configurações do jogo):", saved)
		end
	else
		loadFailed[player] = true
	end
	d.owned.Basica = true
	d.zones.GrassZone = true
	d.xp = d.xp or 0
	d.quests = d.quests or {day = 0, progress = {}, claimed = {}}
	d.items = d.items or {}
	d.boosts = d.boosts or {}
	d.phases = d.phases or {}
	for zoneId in pairs(d.zones) do
		d.phases[zoneId] = math.max(d.phases[zoneId] or 1, 1)
	end
	for _, item in ipairs(d.inventory) do
		item.uid = item.uid or HttpService:GenerateGUID(false)
		item.mutation = item.mutation or "Normal"
		item.phase = item.phase or 1
	end
	return d
end

local function saveData(player)
	local d = sessions[player]
	if not d or not store or loadFailed[player] then
		return
	end
	d.lastOnline = os.time()
	local ok, err = pcall(function()
		store:SetAsync("player_" .. player.UserId, d)
	end)
	if not ok then
		warn("[GameServer] Falha ao salvar:", err)
	end
end

local function checkPasses(player)
	local passes = {}
	for key, gp in pairs(Data.GamePasses) do
		if gp.id and gp.id > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, gp.id)
			end)
			passes[key] = ok and owns or false
		else
			passes[key] = false
		end
	end
	return passes
end

------------------------------------------------------------------
-- Entrada / saída de jogadores
------------------------------------------------------------------
local function assignPlot(player)
	for _, p in ipairs(plots) do
		if not p.owner then
			p.owner = player
			setPlotLabel(p, "🏠 Base de " .. player.DisplayName)
			return p
		end
	end
	return nil
end

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	ls.Parent = player
	local coins = Instance.new("IntValue")
	coins.Name = "Moedas"
	coins.Parent = ls
	local reb = Instance.new("IntValue")
	reb.Name = "Rebirths"
	reb.Parent = ls

	runtime[player] = {
		passes = checkPasses(player),
		plot = assignPlot(player),
		followers = {},
		followerKey = nil,
		lockedUntil = 0,
		lockCooldownUntil = 0,
		carrying = nil,
		lastAttempt = 0,
		lastSpin = 0,
		mount = nil,
		mountId = nil,
	}
	local d = loadData(player)
	sessions[player] = d

	-- ganho offline
	local messages = {}
	if d.lastOnline > 0 then
		local secs = math.clamp(os.time() - d.lastOnline, 0, S.OfflineCap)
		local earned = math.floor(calcIncome(player) * secs * S.OfflineRate)
		if earned > 0 then
			d.coins += earned
			table.insert(messages, string.format("💤 Enquanto você estava fora suas criaturas renderam %s moedas!", Data.Format(earned)))
		end
	end

	-- recompensa diária
	local today = math.floor(os.time() / 86400)
	if d.lastDaily ~= today then
		if d.lastDaily == today - 1 then
			d.streak += 1
		else
			d.streak = 1
		end
		d.lastDaily = today
		local reward = Data.DailyReward(d.streak)
		d.coins += reward
		table.insert(messages, string.format("📅 Recompensa diária (dia %d seguido): +%s moedas! Volte amanhã para ganhar mais.", d.streak, Data.Format(reward)))
	end

	-- teleporta para a base quando o personagem nascer
	player.CharacterAdded:Connect(function(char)
		local rt = runtime[player]
		if rt and rt.plot then
			local root = char:WaitForChild("HumanoidRootPart", 10)
			if root then
				task.wait(0.2)
				root.CFrame = CFrame.new(rt.plot.part.Position + Vector3.new(0, 5, PLOT_SIZE / 2 - 4))
			end
		end
		if rt then
			rt.followerKey = nil
			rt.mount = nil
			rt.mountId = nil
			refreshFollowers(player)
		end
		char:WaitForChild("Head", 10)
		updateTag(player)
	end)

	inventoryChanged(player)

	task.delay(4, function()
		for i, msg in ipairs(messages) do
			if player.Parent then
				Notify:FireClient(player, msg, "success")
				task.wait(3.5)
			end
		end
	end)
end

local returnStolen -- forward

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	local rt = runtime[player]
	-- se esse jogador estava carregando um roubo, devolve
	if rt and rt.carrying then
		returnStolen(player, "O ladrão saiu do jogo")
	end
	-- se alguém está carregando algo desse jogador, devolve antes de salvar
	for thief, trt in pairs(runtime) do
		if trt.carrying and trt.carrying.owner == player then
			returnStolen(thief, "O dono saiu do jogo")
		end
	end
	saveData(player)
	if rt then
		if rt.mount then
			rt.mount:Destroy()
		end
		for _, m in ipairs(rt.followers) do
			m:Destroy()
		end
		if rt.plot then
			rt.plot.owner = nil
			rt.plot.part.Display:ClearAllChildren()
			setPlotLabel(rt.plot, "Base livre")
		end
	end
	sessions[player] = nil
	runtime[player] = nil
	loadFailed[player] = nil
end)

game:BindToClose(function()
	for _, p in ipairs(Players:GetPlayers()) do
		saveData(p)
	end
end)

RequestState.OnServerEvent:Connect(sendState)

------------------------------------------------------------------
-- Criaturas selvagens (por bioma e por fase)
------------------------------------------------------------------
local creaturesByZone = {}
for zoneId in pairs(Data.Zones) do
	creaturesByZone[zoneId] = {}
end
for id, c in pairs(Data.Creatures) do
	if c.zone == "*" then
		for zoneId in pairs(Data.Zones) do
			table.insert(creaturesByZone[zoneId], id)
		end
	elseif creaturesByZone[c.zone] then
		table.insert(creaturesByZone[c.zone], id)
	end
end

local function rarityWeight(rarity, phase)
	local w = Data.Rarities[rarity].weight * Data.PhaseRarityBoost(rarity, phase)
	if currentEvent == "legendary" and Data.RarityOrder[rarity] >= 4 then
		w *= 10
	end
	return w
end

local function pickCreature(zoneId, phase)
	local list = creaturesByZone[zoneId]
	local total = 0
	for _, id in ipairs(list) do
		total += rarityWeight(Data.Creatures[id].rarity, phase) * Extras.CreatureWeight(id)
	end
	local roll = math.random() * total
	for _, id in ipairs(list) do
		roll -= rarityWeight(Data.Creatures[id].rarity, phase) * Extras.CreatureWeight(id)
		if roll <= 0 then
			return id
		end
	end
	return list[#list]
end

local function pickMutation()
	local field = (currentEvent == "rainbow") and "eventChance" or "chance"
	local total = 0
	for _, m in ipairs(Data.Mutations) do
		total += m[field]
	end
	local roll = math.random() * total
	for _, m in ipairs(Data.Mutations) do
		roll -= m[field]
		if roll <= 0 and m[field] > 0 then
			return m
		end
	end
	return Data.Mutations[1]
end

local function phasePoint(zoneId, phase, height)
	local along = (phase - 1) * M.PhaseLength + math.random(6, M.PhaseLength - 6)
	local half = math.floor(M.Width / 2 - 10)
	local p = Data.ZonePoint(zoneId, along, math.random(-half, half))
	return Vector3.new(p.X, Data.GroundY(p.X, p.Z) + height, p.Z)
end

local phaseCount = {}
for zoneId in pairs(Data.Zones) do
	phaseCount[zoneId] = {}
	for phase = 1, M.Phases do
		phaseCount[zoneId][phase] = 0
	end
end

local tryCapture -- forward

local function spawnCreature(zoneId, phase)
	local id = pickCreature(zoneId, phase)
	local info = Data.Creatures[id]
	local mutation = pickMutation()
	local minL, maxL = Data.PhaseLevels(phase)
	local level = math.random(minL, maxL)

	local body, size = buildCreature(id, mutation.name, 1)
	body.CFrame = CFrame.new(phasePoint(zoneId, phase, size / 2)) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
	body:SetAttribute("CreatureId", id)
	body:SetAttribute("Mutation", mutation.name)
	body:SetAttribute("Level", level)
	body:SetAttribute("Zone", zoneId)
	body:SetAttribute("Phase", phase)

	local rarity = Data.Rarities[info.rarity]
	local text = string.format('%s\n<font color="#%s">%s</font> • Nv %d', displayName(id, mutation.name), rarity.color:ToHex(), Data.RarityNames[info.rarity], level)
	makeLabel(body, text, UDim2.fromOffset(150, 42), size / 2 + 1.5, 55)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Capturar"
	prompt.ObjectText = displayName(id, mutation.name)
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		tryCapture(player, body)
	end)

	phaseCount[zoneId][phase] += 1
	body.Destroying:Connect(function()
		phaseCount[zoneId][phase] -= 1
	end)
	body.Parent = creaturesFolder

	if info.rarity == "Secret" then
		notifyAll(string.format("🌟 Um %s SECRETO apareceu na %s (Fase %d)! Corra!", displayName(id, mutation.name), Data.Zones[zoneId].name, phase), "info")
	end

	-- andar: primeiro vira para o destino, depois anda de frente
	task.spawn(function()
		while body.Parent do
			task.wait(math.random(2, 5))
			if not body.Parent then
				break
			end
			local target = phasePoint(zoneId, phase, size / 2)
			local from = body.Position
			local dir = Vector3.new(target.X - from.X, 0, target.Z - from.Z)
			if dir.Magnitude > 2 then
				local turn = TweenService:Create(body, TweenInfo.new(0.35, Enum.EasingStyle.Quad), {CFrame = CFrame.lookAt(from, from + dir)})
				turn:Play()
				turn.Completed:Wait()
				if not body.Parent then
					break
				end
				local move = TweenService:Create(body, TweenInfo.new(dir.Magnitude / 6, Enum.EasingStyle.Linear), {CFrame = CFrame.lookAt(target, target + dir)})
				move:Play()
				move.Completed:Wait()
			end
		end
	end)
end

------------------------------------------------------------------
-- Captura
------------------------------------------------------------------
tryCapture = function(player, body)
	local d = sessions[player]
	local rt = runtime[player]
	if not d or not rt or not body.Parent or body:GetAttribute("Busy") then
		return
	end
	local now = os.clock()
	if now - rt.lastAttempt < 0.8 then
		return
	end
	rt.lastAttempt = now

	local zoneId = body:GetAttribute("Zone")
	local phase = body:GetAttribute("Phase") or 1
	if not d.zones[zoneId] then
		Notify:FireClient(player, string.format("🔒 Desbloqueie a %s na Loja (%s moedas) para capturar aqui!", Data.Zones[zoneId].name, Data.Format(Data.Zones[zoneId].price)), "fail")
		return
	end
	if phase > (d.phases[zoneId] or 1) then
		Notify:FireClient(player, string.format("🔒 Desbloqueie a Fase %d da %s para capturar aqui!", phase, Data.Zones[zoneId].name), "fail")
		return
	end
	if #d.inventory >= slotsFor(player) then
		Notify:FireClient(player, "🎒 Sua base está cheia! Venda criaturas no Inventário ou compre a Base Maior.", "fail")
		return
	end

	local id = body:GetAttribute("CreatureId")
	local info = Data.Creatures[id]
	local level = body:GetAttribute("Level")
	local mutation = body:GetAttribute("Mutation")
	local box = Data.Boxes[d.equipped] or Data.Boxes.Basica
	local power = box.power * (rt.passes.Sorte and 2 or 1)
	if d.boosts and (d.boosts.Sorte or 0) > os.time() then
		power *= 1.5 -- Poção da Sorte
	end
	local chance = Data.CaptureChance(info.rarity, level, power)
	local pct = math.floor(chance * 100 + 0.5)
	local name = displayName(id, mutation)

	if math.random() < chance then
		body:SetAttribute("Busy", true)
		local item = {id = id, mutation = mutation, level = level, phase = phase, uid = HttpService:GenerateGUID(false)}
		table.insert(d.inventory, item)
		d.captures += 1
		CaptureFX:FireAllClients(body.Position, info.rarity, false)
		body:Destroy()
		Notify:FireClient(player, string.format("✅ Você capturou %s (Nv %d)! +%s/s", name, level, Data.Format(Data.ItemIncome(item) * incomeMultiplier(player))), "success")
		addXP(player, 10 * Data.RarityOrder[info.rarity] + math.floor(level / 5))
		questProgress(player, "capture", 1)
		if Data.RarityOrder[info.rarity] >= 3 then
			questProgress(player, "rare", 1)
		end
		if Data.RarityOrder[info.rarity] >= 4 or mutation == "Arco-Íris" then
			notifyAll(string.format("🏆 %s capturou um %s (%s)!", player.DisplayName, name, Data.RarityNames[info.rarity]), "info")
		end
		inventoryChanged(player)
	elseif math.random() < FLEE_CHANCE then
		body:SetAttribute("Busy", true)
		body:Destroy()
		Notify:FireClient(player, "💨 " .. name .. " escapou e fugiu!", "fail")
	else
		Notify:FireClient(player, string.format("❌ %s escapou da %s (chance %d%%). Tente de novo!", name, box.name, pct), "fail")
	end
end

------------------------------------------------------------------
-- Roubo
------------------------------------------------------------------
local function findItem(d, uid)
	for i, item in ipairs(d.inventory) do
		if item.uid == uid then
			return i, item
		end
	end
	return nil
end

local function destroyCarry(rt)
	if rt.carrying and rt.carrying.model then
		rt.carrying.model:Destroy()
	end
	rt.carrying = nil
end

returnStolen = function(thief, reason)
	local rt = runtime[thief]
	if not rt or not rt.carrying then
		return
	end
	local c = rt.carrying
	local ownerData = sessions[c.owner]
	if ownerData then
		table.insert(ownerData.inventory, c.item)
		inventoryChanged(c.owner)
		Notify:FireClient(c.owner, string.format("🛡️ Seu %s voltou para a base! (%s)", displayName(c.item.id, c.item.mutation), reason), "success")
	end
	if thief.Parent then
		Notify:FireClient(thief, string.format("😵 Você perdeu o %s roubado. (%s)", displayName(c.item.id, c.item.mutation), reason), "fail")
	end
	destroyCarry(rt)
	sendState(thief)
end

local function completeSteal(thief)
	local rt = runtime[thief]
	local d = sessions[thief]
	local c = rt.carrying
	table.insert(d.inventory, c.item)
	local name = displayName(c.item.id, c.item.mutation)
	Notify:FireClient(thief, "🦹 Roubo concluído! " .. name .. " agora é seu!", "success")
	if c.owner.Parent then
		Notify:FireClient(c.owner, string.format("😭 %s roubou seu %s!", thief.DisplayName, name), "fail")
	end
	destroyCarry(rt)
	inventoryChanged(thief)
end

tryStealHandler = function(thief, owner, uid)
	if thief == owner then
		return
	end
	local td, trt = sessions[thief], runtime[thief]
	local od, ort = sessions[owner], runtime[owner]
	if not td or not trt or not od or not ort then
		return
	end
	if not trt.plot then
		Notify:FireClient(thief, "Você precisa ter uma base para roubar.", "fail")
		return
	end
	if trt.carrying then
		Notify:FireClient(thief, "Você já está carregando uma criatura! Leve até sua base.", "fail")
		return
	end
	if os.time() < ort.lockedUntil then
		Notify:FireClient(thief, "🔒 Essa base está trancada! Tente daqui a pouco.", "fail")
		return
	end
	if #td.inventory >= slotsFor(thief) then
		Notify:FireClient(thief, "🎒 Sua base está cheia, não dá para roubar.", "fail")
		return
	end
	local index, item = findItem(od, uid)
	if not index then
		return
	end
	table.remove(od.inventory, index)

	local model = buildCreature(item.id, item.mutation, 0.5)
	model.Name = "Carried"
	model.Parent = followersFolder
	trt.carrying = {item = item, owner = owner, expires = os.clock() + S.StealTimeout, model = model}

	local name = displayName(item.id, item.mutation)
	Notify:FireClient(thief, string.format("🏃 Você pegou %s! Leve até SUA base em %ds!", name, S.StealTimeout), "info")
	Notify:FireClient(owner, string.format("🚨 %s está roubando seu %s! Encoste nele para recuperar!", thief.DisplayName, name), "fail")
	inventoryChanged(owner)
	sendState(thief)
end

LockBase.OnServerEvent:Connect(function(player)
	local rt = runtime[player]
	if not rt then
		return
	end
	local now = os.time()
	if now < rt.lockCooldownUntil then
		Notify:FireClient(player, string.format("⏳ Cadeado disponível em %ds.", rt.lockCooldownUntil - now), "fail")
		return
	end
	rt.lockedUntil = now + S.LockDuration
	rt.lockCooldownUntil = now + S.LockCooldown
	Notify:FireClient(player, string.format("🔒 Base trancada por %ds!", S.LockDuration), "success")
	sendState(player)
end)

------------------------------------------------------------------
-- Loja, zonas, vender, doar, rebirth, códigos
------------------------------------------------------------------
BuyBox.OnServerEvent:Connect(function(player, boxId)
	local d = sessions[player]
	if not d or type(boxId) ~= "string" then
		return
	end
	local box = Data.Boxes[boxId]
	if not box then
		return
	end
	if d.owned[boxId] then
		d.equipped = boxId
		Notify:FireClient(player, "🎁 " .. box.name .. " equipada!", "info")
	elseif d.coins >= box.price then
		d.coins -= box.price
		d.owned[boxId] = true
		d.equipped = boxId
		Notify:FireClient(player, "🛒 Você comprou a " .. box.name .. "!", "success")
	else
		Notify:FireClient(player, string.format("💰 Faltam %s moedas para a %s.", Data.Format(box.price - d.coins), box.name), "fail")
	end
	sendState(player)
end)

UnlockZone.OnServerEvent:Connect(function(player, zoneId)
	local d = sessions[player]
	if not d or type(zoneId) ~= "string" then
		return
	end
	local zone = Data.Zones[zoneId]
	if not zone or d.zones[zoneId] then
		return
	end
	if d.coins >= zone.price then
		d.coins -= zone.price
		d.zones[zoneId] = true
		d.phases[zoneId] = math.max(d.phases[zoneId] or 1, 1)
		Notify:FireClient(player, "🗺️ " .. zone.name .. " desbloqueada! Vá capturar!", "success")
	else
		Notify:FireClient(player, string.format("💰 Faltam %s moedas para a %s.", Data.Format(zone.price - d.coins), zone.name), "fail")
	end
	sendState(player)
end)

local function findStack(d, id, mutation, evo)
	-- vende/doa o de menor nível daquele tipo (e daquela evolução)
	evo = tonumber(evo) or 0
	local bestIndex, bestLevel = nil, math.huge
	for i, item in ipairs(d.inventory) do
		if item.id == id and item.mutation == mutation and (item.evo or 0) == evo and item.level < bestLevel then
			bestIndex, bestLevel = i, item.level
		end
	end
	return bestIndex
end

SellItem.OnServerEvent:Connect(function(player, id, mutation, evo)
	local d = sessions[player]
	if not d or type(id) ~= "string" or type(mutation) ~= "string" then
		return
	end
	local index = findStack(d, id, mutation, evo)
	if not index then
		return
	end
	local item = table.remove(d.inventory, index)
	local price = Data.SellPrice(item)
	d.coins += price
	Notify:FireClient(player, string.format("💸 Vendeu %s por %s moedas.", displayName(item.id, item.mutation), Data.Format(price)), "success")
	inventoryChanged(player)
end)

GiftItem.OnServerEvent:Connect(function(player, id, mutation, evo)
	local d = sessions[player]
	if not d or type(id) ~= "string" or type(mutation) ~= "string" then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local target, bestDist = nil, 20
	for _, other in ipairs(Players:GetPlayers()) do
		local oroot = other ~= player and other.Character and other.Character:FindFirstChild("HumanoidRootPart")
		if oroot and sessions[other] then
			local dist = (oroot.Position - root.Position).Magnitude
			if dist < bestDist then
				target, bestDist = other, dist
			end
		end
	end
	if not target then
		Notify:FireClient(player, "🎁 Fique perto (até 20 studs) de outro jogador para doar.", "fail")
		return
	end
	if #sessions[target].inventory >= slotsFor(target) then
		Notify:FireClient(player, "A base de " .. target.DisplayName .. " está cheia.", "fail")
		return
	end
	local index = findStack(d, id, mutation, evo)
	if not index then
		return
	end
	local item = table.remove(d.inventory, index)
	table.insert(sessions[target].inventory, item)
	local name = displayName(item.id, item.mutation)
	Notify:FireClient(player, "🎁 Você deu " .. name .. " para " .. target.DisplayName .. "!", "success")
	Notify:FireClient(target, "🎁 " .. player.DisplayName .. " te deu um " .. name .. "!", "success")
	inventoryChanged(player)
	inventoryChanged(target)
end)

Rebirth.OnServerEvent:Connect(function(player)
	local d = sessions[player]
	if not d then
		return
	end
	local cost = Data.RebirthCost(d.rebirths)
	if d.coins < cost then
		Notify:FireClient(player, string.format("♻️ Rebirth custa %s moedas.", Data.Format(cost)), "fail")
		return
	end
	d.rebirths += 1
	d.coins = 0
	d.inventory = {}
	d.owned = {Basica = true}
	d.equipped = "Basica"
	d.zones = {GrassZone = true}
	d.phases = {GrassZone = 1}
	notifyAll(string.format("♻️ %s fez o Rebirth %d! Agora ganha +%d%% de moedas!", player.DisplayName, d.rebirths, math.floor(d.rebirths * S.RebirthBonus * 100)), "info")
	inventoryChanged(player)
end)

RedeemCode.OnServerEvent:Connect(function(player, code)
	local d = sessions[player]
	if not d or type(code) ~= "string" then
		return
	end
	code = string.upper(string.gsub(code, "%s", ""))
	local reward = Data.Codes[code]
	if not reward then
		Notify:FireClient(player, "❌ Código inválido.", "fail")
	elseif d.codes[code] then
		Notify:FireClient(player, "Você já usou esse código.", "fail")
	else
		d.codes[code] = true
		d.coins += reward
		Notify:FireClient(player, string.format("🎟️ Código resgatado: +%s moedas!", Data.Format(reward)), "success")
		sendState(player)
	end
end)

UnlockPhase.OnServerEvent:Connect(function(player, zoneId)
	local d = sessions[player]
	if not d or type(zoneId) ~= "string" or not Data.Zones[zoneId] then
		return
	end
	if not d.zones[zoneId] then
		Notify:FireClient(player, "🔒 Desbloqueie a zona primeiro.", "fail")
		return
	end
	local current = d.phases[zoneId] or 1
	if current >= M.Phases then
		Notify:FireClient(player, "🏆 Você já liberou todas as fases dessa zona!", "info")
		return
	end
	local nextPhase = current + 1
	local cost = Data.PhaseCost(zoneId, nextPhase)
	if d.coins < cost then
		Notify:FireClient(player, string.format("💰 Faltam %s moedas para a Fase %d.", Data.Format(cost - d.coins), nextPhase), "fail")
		return
	end
	d.coins -= cost
	d.phases[zoneId] = nextPhase
	Notify:FireClient(player, string.format("🚪 Fase %d da %s liberada! Criaturas mais raras te esperam!", nextPhase, Data.Zones[zoneId].name), "success")
	sendState(player)
end)

------------------------------------------------------------------
-- Roleta
------------------------------------------------------------------
local function spinWheel(wheel)
	if not wheel or wheel:GetAttribute("Spinning") then
		return
	end
	wheel:SetAttribute("Spinning", true)
	local base = wheel.CFrame
	local total = math.rad(math.random(900, 1440))
	local duration = 2.8
	local start = os.clock()
	task.spawn(function()
		while true do
			local t = math.min(1, (os.clock() - start) / duration)
			local eased = 1 - (1 - t) ^ 3
			wheel.CFrame = base * CFrame.Angles(total * eased, 0, 0)
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		wheel:SetAttribute("Spinning", false)
	end)
end

local function spinRoulette(player, zoneId)
	local d = sessions[player]
	local rt = runtime[player]
	if not d or not rt then
		return
	end
	local zone = Data.Zones[zoneId]
	if os.clock() - rt.lastSpin < S.SpinCooldown then
		return
	end
	if not d.zones[zoneId] then
		Notify:FireClient(player, string.format("🔒 Desbloqueie a %s para usar essa roleta.", zone.name), "fail")
		return
	end
	if #d.inventory >= slotsFor(player) then
		Notify:FireClient(player, "🎒 Sua base está cheia! Venda criaturas antes de girar.", "fail")
		return
	end
	if d.coins < zone.spinCost then
		Notify:FireClient(player, string.format("💰 Faltam %s moedas para girar a roleta.", Data.Format(zone.spinCost - d.coins)), "fail")
		return
	end
	rt.lastSpin = os.clock()
	d.coins -= zone.spinCost

	-- sorteio: quanto mais rara, menor a chance
	local pool = creaturesByZone[zoneId]
	local byRarity = {}
	for _, id in ipairs(pool) do
		local r = Data.Creatures[id].rarity
		byRarity[r] = byRarity[r] or {}
		table.insert(byRarity[r], id)
	end
	local total = 0
	for r in pairs(byRarity) do
		total += Data.Roulette[r] or 0
	end
	local roll = math.random() * total
	local chosenRarity
	for r, list in pairs(byRarity) do
		roll -= Data.Roulette[r] or 0
		if roll <= 0 then
			chosenRarity = r
			break
		end
	end
	chosenRarity = chosenRarity or "Common"
	local list = byRarity[chosenRarity] or pool
	local id = list[math.random(1, #list)]
	local mutation = pickMutation().name
	local phase = d.phases[zoneId] or 1
	local minL, maxL = Data.PhaseLevels(phase)
	local item = {id = id, mutation = mutation, level = math.random(minL, maxL), phase = phase, uid = HttpService:GenerateGUID(false)}
	table.insert(d.inventory, item)
	d.captures += 1

	spinWheel(roulettes[zoneId] and roulettes[zoneId].wheel)
	addXP(player, 5 * Data.RarityOrder[chosenRarity])
	questProgress(player, "spin", 1)
	if Data.RarityOrder[chosenRarity] >= 3 then
		questProgress(player, "rare", 1)
	end
	SpinResult:FireClient(player, {
		zone = zoneId, id = id, mutation = mutation, rarity = chosenRarity, level = item.level,
		income = Data.ItemIncome(item) * incomeMultiplier(player),
	})
	inventoryChanged(player)
	if Data.RarityOrder[chosenRarity] >= 4 then
		task.delay(3.2, function()
			notifyAll(string.format("🎰 %s tirou um %s (%s) na roleta da %s!", player.DisplayName, displayName(id, mutation), Data.RarityNames[chosenRarity], zone.name), "info")
		end)
	end
end

for zoneId, r in pairs(roulettes) do
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Girar Roleta"
	prompt.ObjectText = string.format("%s • 💰 %s", Data.Zones[zoneId].name, Data.Format(Data.Zones[zoneId].spinCost))
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = r.base
	prompt.Triggered:Connect(function(player)
		spinRoulette(player, zoneId)
	end)
end

------------------------------------------------------------------
-- Montar / desmontar
------------------------------------------------------------------
local function dismount(player)
	local rt = runtime[player]
	if rt and rt.mount then
		rt.mount:Destroy()
	end
	if rt then
		rt.mount = nil
		rt.mountId = nil
	end
	MountState:FireClient(player, nil)
end

local function toggleMount(player, mountId)
	local rt = runtime[player]
	if not rt then
		return
	end
	if mountId == nil or rt.mountId == mountId then
		dismount(player)
		sendState(player)
		return
	end
	if type(mountId) ~= "string" or not Data.Mounts[mountId] then
		return
	end
	if not hasMount(player, mountId) then
		Notify:FireClient(player, "⭐ Compre essa montaria na aba Montarias para voar!", "fail")
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	if rt.mount then
		rt.mount:Destroy()
	end
	local model = Visuals.BuildMount(mountId)
	model.CFrame = hrp.CFrame * CFrame.new(0, -3.6, 0)
	local weld = Instance.new("Weld")
	weld.Part0 = hrp
	weld.Part1 = model
	weld.C0 = CFrame.new(0, -3.6, 0)
	weld.Parent = model
	model.Parent = char
	rt.mount = model
	rt.mountId = mountId
	local mode = Data.Mounts[mountId].mode or "fly"
	model:SetAttribute("Mode", mode)
	MountState:FireClient(player, mountId, Data.Mounts[mountId].speed, mode)
	if mode == "fly" then
		Notify:FireClient(player, "🪽 Você montou no " .. Data.Mounts[mountId].name .. "! Espaço sobe, Ctrl/Q desce, Shift acelera.", "success")
	else
		Notify:FireClient(player, "🐆 Você montou na " .. Data.Mounts[mountId].name .. "! Ela corre muito rápido e pula alto.", "success")
	end
	sendState(player)
end

MountRemote.OnServerEvent:Connect(toggleMount)

-- Pedestais no centro do mapa: chegue perto da montaria e interaja
local pedestalFolder = getFolder("MountPedestals")
local pedestalX = {OncaSombria = -16, Uirapuru = 16}
for mountId, m in pairs(Data.Mounts) do
	local pos = Vector3.new(pedestalX[mountId] or 0, 0, 0)
	local base = Instance.new("Part")
	base.Name = mountId .. "Pedestal"
	base.Anchored = true
	base.Shape = Enum.PartType.Cylinder
	base.Size = Vector3.new(3, 12, 12)
	base.CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	base.Color = (mountId == "Uirapuru") and Color3.fromRGB(60, 120, 220) or Color3.fromRGB(80, 45, 130)
	base.Material = Enum.Material.Marble
	base.Parent = pedestalFolder

	local ring = Instance.new("Part")
	ring.Anchored = true
	ring.CanCollide = false
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.4, 13, 13)
	ring.CFrame = CFrame.new(pos + Vector3.new(0, 3.1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Color = (mountId == "Uirapuru") and Color3.fromRGB(80, 230, 255) or Color3.fromRGB(200, 120, 255)
	ring.Material = Enum.Material.Neon
	ring.Parent = pedestalFolder

	-- estátua da montaria girando devagar
	local statue = Visuals.BuildMount(mountId)
	statue.Anchored = true
	statue.CFrame = CFrame.new(pos + Vector3.new(0, 8, 0))
	statue.Parent = pedestalFolder
	task.spawn(function()
		local a = 0
		while statue.Parent do
			a += 0.01
			statue.CFrame = CFrame.new(pos + Vector3.new(0, 8 + math.sin(a * 3) * 0.6, 0)) * CFrame.Angles(0, a, 0)
			task.wait(0.03)
		end
	end)

	local kindText = (m.mode == "fly") and "🪽 Montaria VOADORA" or "🐆 Montaria corredora (super velocidade e pulo)"
	makeLabel(base, string.format("%s\n<font size=\"16\">%s • %d Robux</font>", m.name, kindText, m.robux), UDim2.fromOffset(300, 60), 14, 90)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Montar / Comprar"
	prompt.ObjectText = m.name
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = base
	prompt.Triggered:Connect(function(player)
		if hasMount(player, mountId) then
			toggleMount(player, mountId)
		else
			local gp = Data.GamePasses[m.pass]
			if gp and gp.id > 0 then
				MarketplaceService:PromptGamePassPurchase(player, gp.id)
			else
				Notify:FireClient(player, "⚙️ Gamepass da montaria ainda não configurado (coloque o ID no módulo Data).", "info")
			end
		end
	end)
end

------------------------------------------------------------------
-- Gamepasses
------------------------------------------------------------------
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	if not purchased then
		return
	end
	local rt = runtime[player]
	if not rt then
		return
	end
	for key, gp in pairs(Data.GamePasses) do
		if gp.id == passId then
			rt.passes[key] = true
			Notify:FireClient(player, "⭐ Obrigado! " .. gp.name .. " ativado!", "success")
		end
	end
	inventoryChanged(player)
end)

------------------------------------------------------------------
-- Eventos
------------------------------------------------------------------
local function setEvent(kind)
	currentEvent = kind
	ReplicatedStorage:SetAttribute("Event", kind or "")
	ReplicatedStorage:SetAttribute("EventEnds", kind and (os.time() + S.EventDuration) or 0)
end

setEvent(nil)

task.spawn(function()
	while true do
		task.wait(S.EventEvery)
		local kind = (math.random() < 0.5) and "rainbow" or "legendary"
		setEvent(kind)
		if kind == "rainbow" then
			notifyAll("🌈 EVENTO ARCO-ÍRIS começou! Mutações muito mais comuns e a rara Arco-Íris (x15) por 3 minutos!", "info")
		else
			notifyAll("⭐ CHUVA DE LENDÁRIOS começou! Lendários, Míticos e Secretos 10x mais comuns por 3 minutos!", "info")
		end
		task.wait(S.EventDuration)
		setEvent(nil)
		notifyAll("O evento terminou. O próximo começa em 10 minutos!", "info")
	end
end)

------------------------------------------------------------------
-- Chefão: criatura gigante que todos atacam juntos
------------------------------------------------------------------
local currentBoss = nil

local function clearBossAttrs()
	ReplicatedStorage:SetAttribute("BossName", "")
	ReplicatedStorage:SetAttribute("BossZone", "")
	ReplicatedStorage:SetAttribute("BossHP", 0)
	ReplicatedStorage:SetAttribute("BossMax", 0)
	ReplicatedStorage:SetAttribute("BossEnds", 0)
end
clearBossAttrs()

local ArenaEventB = getRemote("ArenaEvent")

local function defeatBoss(boss)
	if boss.defeated then
		return
	end
	boss.defeated = true
	currentBoss = nil
	local top, topDmg = nil, 0
	for p, dm in pairs(boss.damage) do
		if dm > topDmg then
			top, topDmg = p, dm
		end
	end
	CaptureFX:FireAllClients(boss.body.Position, "Mythic", true)
	for p, dm in pairs(boss.damage) do
		local pd = sessions[p]
		if pd then
			local reward = math.floor(Data.Zones[boss.zone].spinCost * 3 * (0.4 + 0.6 * dm / boss.max))
			pd.coins += reward
			addXP(p, 100)
			questProgress(p, "boss", 1)
			if p.Parent then
				ArenaEventB:FireClient(p, {type = "end", win = true, text = string.format("👑 CHEFÃO DERROTADO! +%s moedas", Data.Format(reward))})
			end
		end
	end
	if top and sessions[top] then
		if #sessions[top].inventory < slotsFor(top) then
			table.insert(sessions[top].inventory, {id = boss.id, mutation = "Chefão", level = boss.maxL + 10, phase = boss.phase, uid = HttpService:GenerateGUID(false)})
			notifyAll(string.format("👑 %s derrotou o Chefão com suas criaturas e ganhou o %s CHEFÃO para usar, passear e batalhar!", top.DisplayName, Data.Creatures[boss.id].name), "info")
			inventoryChanged(top)
		else
			Notify:FireClient(top, "🎒 Sua base estava cheia e você perdeu o Chefão! Libere espaço na próxima.", "fail")
		end
	end
	boss.body:Destroy()
	clearBossAttrs()
end

-- batalha das 3 criaturas mais fortes do jogador contra o Chefão
local function bossFight(player, boss)
	local d = sessions[player]
	local sorted = Data.PickTeam(d)
	local team = {}
	for i = 1, math.min(3, #sorted) do
		local st = Data.BattleStats(sorted[i])
		table.insert(team, {item = sorted[i], st = st, hp = st.hp})
	end
	ArenaEventB:FireClient(player, {type = "start", enemy = boss.name, side = "Desafiante"})
	local bodyPos = boss.body.Position
	local dealt = 0
	for _, f in ipairs(team) do
		if currentBoss ~= boss or boss.hp <= 0 or not player.Parent then
			break
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local from = root and root.Position or (bodyPos + Vector3.new(15, 0, 0))
		local dir = (from - bodyPos) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 1 then
			dir = Vector3.new(1, 0, 0)
		end
		local spot = bodyPos + dir.Unit * (boss.size / 2 + 6)
		local model, msize = buildCreature(f.item.id, f.item.mutation, 1.1)
		local pos = Vector3.new(spot.X, Data.GroundY(spot.X, spot.Z) + msize / 2, spot.Z)
		local home = CFrame.lookAt(pos, Vector3.new(bodyPos.X, pos.Y, bodyPos.Z))
		model.CFrame = home
		model.Parent = workspace
		local name = displayName(f.item.id, f.item.mutation)
		local gui = makeLabel(model, "", UDim2.fromOffset(190, 42), msize / 2 + 1.8, 120)
		local function bar()
			gui.TextLabel.Text = string.format('%s\n<font color="#7CFF8C">❤️ %d/%d</font>', name, math.max(0, f.hp), f.st.hp)
		end
		bar()
		CaptureFX:FireAllClients(pos, Data.Creatures[f.item.id].rarity, false)
		while f.hp > 0 and currentBoss == boss and boss.hp > 0 and player.Parent do
			local ab = f.st.ability
			local dmg = f.st.atk * (0.85 + math.random() * 0.3)
			local special = math.random() < 0.3
			if special then
				if ab.kind == "crit" then
					dmg *= 2 + ab.power
				elseif ab.kind == "multi" or ab.kind == "burn" then
					dmg *= 1.5 + ab.power
				elseif ab.kind == "heal" or ab.kind == "drain" then
					f.hp = math.min(f.st.hp, f.hp + math.floor(f.st.hp * ab.power))
					bar()
				end
				ArenaEventB:FireClient(player, {type = "log", text = string.format("✨ %s usou %s!", name, ab.name)})
				CaptureFX:FireAllClients(model.Position, Data.Creatures[f.item.id].rarity, true)
			end
			dmg = math.floor(dmg)
			boss.hp = math.max(0, boss.hp - dmg)
			boss.damage[player] = (boss.damage[player] or 0) + dmg
			dealt += dmg
			ReplicatedStorage:SetAttribute("BossHP", boss.hp)
			TweenService:Create(model, TweenInfo.new(0.15), {CFrame = home * CFrame.new(0, 0, -3)}):Play()
			task.delay(0.18, function()
				if model.Parent then
					TweenService:Create(model, TweenInfo.new(0.2), {CFrame = home}):Play()
				end
			end)
			CaptureFX:FireAllClients(bodyPos + Vector3.new(0, boss.size / 3, 0), "Common", false)
			ArenaEventB:FireClient(player, {type = "log", text = string.format("%s causou %d (Chefão: %d%%)", name, dmg, math.floor(boss.hp / boss.max * 100))})
			if boss.hp <= 0 then
				break
			end
			task.wait(0.6)
			local bdmg = math.floor(boss.atk * (0.8 + math.random() * 0.4))
			if special and (ab.kind == "freeze" or ab.kind == "stun") then
				bdmg = 0
				ArenaEventB:FireClient(player, {type = "log", text = "😵 O Chefão ficou atordoado!"})
			elseif special and ab.kind == "dodge" and math.random() < 0.6 then
				bdmg = 0
				ArenaEventB:FireClient(player, {type = "log", text = "💨 " .. name .. " desviou!"})
			elseif special and ab.kind == "shield" then
				bdmg = math.floor(bdmg * 0.5)
			end
			if bdmg > 0 then
				f.hp -= bdmg
				bar()
				CaptureFX:FireAllClients(model.Position, "Common", false)
				ArenaEventB:FireClient(player, {type = "log", text = string.format("👑 O Chefão atacou %s: %d", name, bdmg)})
			end
			task.wait(0.7)
		end
		if f.hp <= 0 then
			ArenaEventB:FireClient(player, {type = "log", text = "💀 " .. name .. " foi derrotado!"})
		end
		model:Destroy()
	end
	boss.fighting[player] = nil
	if boss.hp <= 0 then
		defeatBoss(boss)
	elseif currentBoss == boss and player.Parent then
		boss.cooldown[player] = os.clock() + 15
		ArenaEventB:FireClient(player, {type = "end", win = false, text = string.format("😓 Suas criaturas cansaram! Dano: %d. Desafie de novo em 15s!", dealt)})
	end
end

local function spawnBoss(forceZone, forceId, opts)
	local zoneIds = {}
	for zoneId in pairs(Data.Zones) do
		table.insert(zoneIds, zoneId)
	end
	local unlocked = {}
	for _, pd in pairs(sessions) do
		for z in pairs(pd.zones) do
			if Data.Zones[z] and not table.find(unlocked, z) then
				table.insert(unlocked, z)
			end
		end
	end
	if #unlocked == 0 then
		unlocked = zoneIds
	end
	local zoneId = forceZone or unlocked[math.random(1, #unlocked)] -- o Chefão aparece numa zona que alguém já liberou
	local candidates = {}
	for _, id in ipairs(creaturesByZone[zoneId]) do
		if Data.RarityOrder[Data.Creatures[id].rarity] >= 4 then
			table.insert(candidates, id)
		end
	end
	if #candidates == 0 then
		return
	end
	local id = forceId or candidates[math.random(1, #candidates)]
	local phase = math.random(2, 6)
	local body, size = buildCreature(id, (opts and opts.mutation) or "Normal", (opts and opts.scale) or (forceId and 4 or 2.6))
	if opts and opts.fx then
		for _, m in ipairs(opts.fx) do
			pcall(Visuals.AddMutationFX, body, m)
		end
	end
	body.CFrame = CFrame.new(phasePoint(zoneId, phase, size / 2))
	body.Parent = workspace
	if forceId then
		-- sobe da terra devagar
		local final = body.CFrame
		body.CFrame = final - Vector3.new(0, size, 0)
		TweenService:Create(body, TweenInfo.new(3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = final}):Play()
		CaptureFX:FireAllClients(final.Position, "Secret", true)
	end

	local minL, maxL = Data.PhaseLevels(phase)
	local bst = Data.BattleStats({id = id, mutation = "Normal", level = maxL + 10})
	local maxHP = math.floor(bst.hp * (2.5 + 1.5 * #Players:GetPlayers()) * ((opts and opts.hpMult) or 1))
	local name = (opts and opts.title) or ("Chefão " .. Data.Creatures[id].name .. (forceId and " GIGANTE" or ""))
	local boss = {body = body, size = size, zone = zoneId, phase = phase, id = id, name = name, maxL = maxL,
		hp = maxHP, max = maxHP, moon = opts and opts.moon, atk = math.floor(bst.atk * 0.6), damage = {}, fighting = {}, cooldown = {}, ends = os.time() + S.BossDuration}
	currentBoss = boss
	makeLabel(body, string.format('<font color="#FF5050">👑 %s</font>\n<font size="16">Vença com suas criaturas e ele é SEU!</font>', name), UDim2.fromOffset(300, 60), size / 2 + 3, 250)
	-- barra de VIDA em cima do chefão
	do
		local hpGui = Instance.new("BillboardGui")
		hpGui.Name = "VidaChefao"
		hpGui.Size = UDim2.fromOffset(280, 30)
		hpGui.StudsOffset = Vector3.new(0, size / 2 + 0.5, 0)
		hpGui.AlwaysOnTop = true
		hpGui.MaxDistance = 300
		hpGui.Parent = body
		local bg = Instance.new("Frame")
		bg.Size = UDim2.fromScale(1, 1)
		bg.BackgroundColor3 = Color3.fromRGB(25, 25, 30)
		bg.BorderSizePixel = 0
		bg.Parent = hpGui
		Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", bg)
		stroke.Color = Color3.new(1, 1, 1)
		stroke.Thickness = 2
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
		fill.BorderSizePixel = 0
		fill.Parent = bg
		Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 8)
		local txt = Instance.new("TextLabel")
		txt.Size = UDim2.fromScale(1, 1)
		txt.BackgroundTransparency = 1
		txt.Font = Enum.Font.GothamBlack
		txt.TextScaled = true
		txt.TextColor3 = Color3.new(1, 1, 1)
		txt.TextStrokeTransparency = 0
		txt.ZIndex = 2
		txt.Parent = bg
		local function upd()
			local hp = math.max(0, boss.hp)
			fill.Size = UDim2.fromScale(math.clamp(hp / boss.max, 0, 1), 1)
			txt.Text = string.format("❤️ %s / %s", Data.Format(hp), Data.Format(boss.max))
		end
		upd()
		local conn = ReplicatedStorage:GetAttributeChangedSignal("BossHP"):Connect(function()
			if currentBoss == boss then
				upd()
			end
		end)
		body.Destroying:Connect(function()
			conn:Disconnect()
		end)
	end
	ReplicatedStorage:SetAttribute("BossName", name)
	ReplicatedStorage:SetAttribute("BossZone", Data.Zones[zoneId].name .. " • Fase " .. phase)
	ReplicatedStorage:SetAttribute("BossHP", maxHP)
	ReplicatedStorage:SetAttribute("BossMax", maxHP)
	ReplicatedStorage:SetAttribute("BossEnds", boss.ends)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Batalhar com suas criaturas"
	prompt.ObjectText = name
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = 50
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		local d = sessions[player]
		if not d or currentBoss ~= boss or boss.hp <= 0 or boss.fighting[player] then
			return
		end
		if #d.inventory == 0 then
			Notify:FireClient(player, "Você precisa de criaturas para enfrentar o Chefão!", "fail")
			return
		end
		local cd = boss.cooldown[player]
		if cd and os.clock() < cd then
			Notify:FireClient(player, string.format("😓 Suas criaturas estão descansando (%ds).", math.ceil(cd - os.clock())), "fail")
			return
		end
		boss.fighting[player] = true
		task.spawn(bossFight, player, boss)
	end)

	notifyAll(string.format("👑 UM CHEFÃO APARECEU: %s na %s (Fase %d)! Quem der mais dano com suas criaturas GANHA o Chefão!%s", name, Data.Zones[zoneId].name, phase, zoneId == "PantanalZone" and " Entre pelo 🌾 Portal do Pantanal no centro do mapa!" or ""), "info")

	task.delay(S.BossDuration, function()
		if currentBoss == boss then
			currentBoss = nil
			body:Destroy()
			clearBossAttrs()
			notifyAll("👑 O Chefão fugiu! O próximo aparece em alguns minutos.", "info")
		end
	end)
end

task.spawn(function()
	task.wait(90)
	local bossCount = 0
	while true do
		if not currentBoss then
			bossCount += 1
			-- a cada 3 chefões, o MINHOCÃO GIGANTE sobe da lama no Pantanal
			if bossCount % 3 == 0 and Data.Creatures.Minhocao and Data.Zones.PantanalZone then
				spawnBoss("PantanalZone", "Minhocao")
			else
				spawnBoss()
			end
		end
		task.wait(S.BossEvery)
	end
end)

-- 🌕 Lua Cheia: o LOBISOMEM GIGANTE aparece, cheio de mutações
ReplicatedStorage:GetAttributeChangedSignal("ExLua"):Connect(function()
	if not ReplicatedStorage:GetAttribute("ExLua") or not Data.Creatures.Lobisomem then
		return
	end
	if currentBoss and not currentBoss.moon then
		local old = currentBoss
		currentBoss = nil
		if old.body then
			old.body:Destroy()
		end
		clearBossAttrs()
		notifyAll("🌕 O chefão fugiu com medo da Lua Cheia...", "info")
	end
	if not currentBoss then
		task.wait(2)
		spawnBoss(nil, "Lobisomem", {scale = 5, mutation = "Arco-Íris", fx = {"Ouro", "Lava", "Gelo"}, title = "🐺 LOBISOMEM DA LUA CHEIA", hpMult = 2, moon = true})
	end
end)

------------------------------------------------------------------
-- Ranking no centro do mapa
------------------------------------------------------------------
local board = Instance.new("Part")
board.Name = "Ranking"
board.Anchored = true
board.Size = Vector3.new(18, 12, 1)
board.CFrame = CFrame.lookAt(Vector3.new(0, 9, -40), Vector3.new(0, 9, 0))
board.Color = Color3.fromRGB(25, 25, 35)
board.Material = Enum.Material.SmoothPlastic
board.Parent = workspace
local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Front
sg.CanvasSize = Vector2.new(540, 360)
sg.Parent = board
local boardText = Instance.new("TextLabel")
boardText.Size = UDim2.fromScale(1, 1)
boardText.BackgroundTransparency = 1
boardText.TextColor3 = Color3.new(1, 1, 1)
boardText.RichText = true
boardText.TextScaled = true
boardText.Font = Enum.Font.GothamBold
boardText.Parent = sg

task.spawn(function()
	while true do
		local rows = {}
		for p, d in pairs(sessions) do
			table.insert(rows, {name = p.DisplayName, income = calcIncome(p), level = Data.LevelFromXP(d.xp)})
		end
		table.sort(rows, function(a, b) return a.income > b.income end)
		local lines = {'<font color="#FFD700">🏆 RANKING DO SERVIDOR</font>'}
		local medals = {"🥇", "🥈", "🥉", "4º", "5º", "6º"}
		for i = 1, math.min(6, #rows) do
			table.insert(lines, string.format("%s %s  •  Nv %d  •  +%s/s", medals[i], rows[i].name, rows[i].level, Data.Format(rows[i].income)))
		end
		boardText.Text = table.concat(lines, "\n")
		task.wait(5)
	end
end)

------------------------------------------------------------------
-- Arena PvP de criaturas
------------------------------------------------------------------
require(script.Parent:WaitForChild("Arena")).Init({
	sessions = sessions,
	runtime = runtime,
	Notify = Notify,
	CaptureFX = CaptureFX,
	makeLabel = makeLabel,
	buildCreature = buildCreature,
	displayName = displayName,
	inventoryChanged = inventoryChanged,
	addXP = addXP,
})

------------------------------------------------------------------
-- Farm: coleta, Oficina e evolução
------------------------------------------------------------------
Extras.Init({sessions = sessions, runtime = runtime, Notify = Notify, CaptureFX = CaptureFX, notifyAll = notifyAll, makeLabel = makeLabel, buildCreature = buildCreature, displayName = displayName, inventoryChanged = inventoryChanged, sendState = sendState, saveData = saveData, slotsFor = slotsFor, calcIncome = calcIncome, tryCapture = tryCapture, creaturesFolder = creaturesFolder})

do
	local ok, err = pcall(function()
		require(script.Parent:WaitForChild("Novidades")).Init({sessions = sessions, runtime = runtime, Notify = Notify, CaptureFX = CaptureFX, notifyAll = notifyAll, makeLabel = makeLabel, displayName = displayName, inventoryChanged = inventoryChanged, sendState = sendState, slotsFor = slotsFor})
	end)
	if not ok then
		warn("[Novidades] " .. tostring(err))
	end
end
do
	local okA, errA = pcall(function()
		require(script.Parent:WaitForChild("Aventura")).Init({sessions = sessions, runtime = runtime, Notify = Notify, CaptureFX = CaptureFX, notifyAll = notifyAll, makeLabel = makeLabel, buildCreature = buildCreature, displayName = displayName, inventoryChanged = inventoryChanged, sendState = sendState, slotsFor = slotsFor, addXP = addXP, questProgress = questProgress})
	end)
	if not okA then
		warn("[Aventura] " .. tostring(errA))
	end
end

require(script.Parent:WaitForChild("Farm")).Init({
	sessions = sessions,
	Notify = Notify,
	CaptureFX = CaptureFX,
	makeLabel = makeLabel,
	displayName = displayName,
	inventoryChanged = inventoryChanged,
	sendState = sendState,
	addXP = addXP,
	slotsFor = slotsFor,
})

------------------------------------------------------------------
-- Loops
------------------------------------------------------------------
for zoneId in pairs(Data.Zones) do
	for phase = 1, M.Phases do
		for _ = 1, S.SpawnPerPhase do
			spawnCreature(zoneId, phase)
		end
	end
	task.wait()
end

task.spawn(function()
	while true do
		task.wait(currentEvent and 1 or 2)
		local maxPer = currentEvent and S.SpawnPerPhaseEvent or S.SpawnPerPhase
		for zoneId in pairs(Data.Zones) do
			for phase = 1, M.Phases do
				if phaseCount[zoneId][phase] < maxPer then
					spawnCreature(zoneId, phase)
				end
			end
		end
	end
end)

-- renda por segundo
task.spawn(function()
	while true do
		task.wait(1)
		for player, d in pairs(sessions) do
			d.coins += calcIncome(player)
			sendState(player)
		end
	end
end)

-- autosave
task.spawn(function()
	while true do
		task.wait(60)
		for _, p in ipairs(Players:GetPlayers()) do
			saveData(p)
		end
	end
end)

-- pets seguindo + criatura carregada + checagem do roubo
local stealCheck = 0
RunService.Heartbeat:Connect(function(dt)
	stealCheck += dt
	local doCheck = stealCheck >= 0.2
	if doCheck then
		stealCheck = 0
	end

	for player, rt in pairs(runtime) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			for i, model in ipairs(rt.followers) do
				local offset = CFrame.new((i - 2) * 3.5, 0.5, 5 + (i == 2 and 1.5 or 0))
				local targetPos = (root.CFrame * offset).Position
				local goal = CFrame.lookAt(targetPos, targetPos + root.CFrame.LookVector)
				model.CFrame = model.CFrame:Lerp(goal, math.min(1, dt * 8))
			end
			if rt.carrying and rt.carrying.model then
				rt.carrying.model.CFrame = root.CFrame * CFrame.new(0, 4.5, 0)
			end
		end

		if doCheck and rt.carrying then
			local c = rt.carrying
			local humanoid = char and char:FindFirstChildOfClass("Humanoid")
			if not root or not humanoid or humanoid.Health <= 0 then
				returnStolen(player, "O ladrão caiu")
			elseif os.clock() > c.expires then
				returnStolen(player, "O tempo acabou")
			else
				local plotPos = rt.plot.part.Position
				if math.abs(root.Position.X - plotPos.X) < PLOT_SIZE / 2 and math.abs(root.Position.Z - plotPos.Z) < PLOT_SIZE / 2 then
					completeSteal(player)
				else
					local ownerChar = c.owner.Character
					local ownerRoot = ownerChar and ownerChar:FindFirstChild("HumanoidRootPart")
					if ownerRoot and (ownerRoot.Position - root.Position).Magnitude < 7 then
						returnStolen(player, "O dono pegou de volta")
					end
				end
			end
		end
	end
end)
