-- Aventura (ServerScriptService, ModuleScript)
--   • 🗺️ Menu Mundos: teleporte para o centro, sua base ou qualquer ilha já liberada
--   • 👑 Guardião fixo em cada ilha (volta 4 min depois de derrotado, prêmio garantido)
--   • 🐬 Boto Encantado: aparece no Igarapé a cada 30 min por 4 min
--   • 🎁 Caça aos presentes de Natal (40 escondidos; achou todos = Curupira Noel Arco-Íris)
-- Chamado pelo GameServer: require(script.Parent.Aventura).Init({...})
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local Data = require(ReplicatedStorage:WaitForChild("Data"))

local Aventura = {}

local GUARD_RESPAWN = 240
local GUARD_ALONG, GUARD_ACROSS = 760, 110
local BOTO_EVERY, BOTO_DURATION, BOTO_FIRST = 1800, 240, 360
local BOTO_CREATURE_CHANCE = 0.08
local GIFTS_PER_ISLAND, GIFTS_HUB = 4, 8
local XMAS = {from = {12, 1}, to = {1, 6}}
local TZ = -3 * 3600

local api
local Ev, Fn, ArenaEv
local lastCall = {}
local tpCool = {}
local guardians = {}  -- [zoneId] = estado
local gifts = {}      -- [id] = {part, zone}
local giftCount = 0
local boto = nil

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function remotes()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	Ev = folder:FindFirstChild("AventuraEvent") or Instance.new("RemoteEvent")
	Ev.Name = "AventuraEvent"
	Ev.Parent = folder
	Fn = folder:FindFirstChild("AventuraFn") or Instance.new("RemoteFunction")
	Fn.Name = "AventuraFn"
	Fn.Parent = folder
	ArenaEv = folder:WaitForChild("ArenaEvent", 30)
end

local function ensure(d)
	d.av = d.av or {}
	d.av.gifts = d.av.gifts or {}
	return d.av
end

local function farZones()
	local list = {}
	for id, z in pairs(Data.Zones) do
		if z.far then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		return Data.Zones[a].order < Data.Zones[b].order
	end)
	return list
end

local function isXmas()
	local t = os.date("!*t", os.time() + TZ)
	local md = t.month * 100 + t.day
	local from = XMAS.from[1] * 100 + XMAS.from[2]
	local to = XMAS.to[1] * 100 + XMAS.to[2]
	if from <= to then
		return md >= from and md <= to
	end
	return md >= from or md <= to
end

local function groundY(x, z, fallback)
	local ok, y = pcall(Data.GroundY, x, z)
	if ok and type(y) == "number" and y > -200 then
		return y
	end
	return fallback or 1
end

local function part(parent, size, cf, color, material, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = opts.collide ~= false
	if opts.shape then
		p.Shape = opts.shape
	end
	if opts.transp then
		p.Transparency = opts.transp
	end
	p.Parent = parent
	return p
end

local function bestZone(d)
	local best, order = "GrassZone", 0
	for z in pairs(d.zones or {}) do
		local zone = Data.Zones[z]
		if zone and zone.order > order then
			best, order = z, zone.order
		end
	end
	return best
end

local function giveCreature(player, id, mutation, level)
	local d = api.sessions[player]
	if not d then
		return false
	end
	if #d.inventory >= api.slotsFor(player) then
		api.Notify:FireClient(player, "🎒 Sua base está cheia! Libere espaço para receber criaturas.", "fail")
		return false
	end
	table.insert(d.inventory, {id = id, mutation = mutation or "Normal", level = level or 10, phase = 1, uid = HttpService:GenerateGUID(false)})
	api.inventoryChanged(player)
	return true
end

------------------------------------------------------------------
-- 🗺️ Mundos: destinos
------------------------------------------------------------------
local function zoneArrive(zoneId)
	local d = Data.ZoneDir(zoneId)
	local p = Data.ZonePoint(zoneId, -40, 0) + Vector3.new(0, 5, 0)
	return p, p + d * 10
end

local function teleport(player, target, lookTo)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return false
	end
	if hum.SeatPart then
		hum.Sit = false
	end
	local nov = ReplicatedStorage.Remotes:FindFirstChild("NovidadesEvent")
	if nov then
		nov:FireClient(player, "teleporte")
	end
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(target, 5)
		end)
		task.wait(0.35)
		if char.Parent and root.Parent then
			char:PivotTo(CFrame.lookAt(target, Vector3.new(lookTo.X, target.Y, lookTo.Z)))
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end)
	return true
end

------------------------------------------------------------------
-- 👑 Guardiões das ilhas
------------------------------------------------------------------
local function pickGuardian(zoneId)
	local list = {}
	for id, c in pairs(Data.Creatures) do
		if c.zone == zoneId and c.rarity == "Legendary" and not c.event then
			table.insert(list, id)
		end
	end
	table.sort(list)
	return list[1]
end

local function epicOf(zoneId)
	local list = {}
	for id, c in pairs(Data.Creatures) do
		if c.zone == zoneId and c.rarity == "Epic" and not c.event then
			table.insert(list, id)
		end
	end
	if #list == 0 then
		return nil
	end
	return list[math.random(1, #list)]
end

local function guardianStatus()
	local out = {}
	for zoneId, g in pairs(guardians) do
		out[zoneId] = {ready = g.alive == true, at = g.respawnAt or 0, name = g.creatureName}
	end
	return out
end

local function setPedestalText(g)
	if g.pedLabel then
		if g.alive then
			g.pedLabel.Text = string.format('<font color="#FFD54A">👑 GUARDIÃO DA ILHA</font>\n<font size="15">%s • Vença e ganhe prêmio garantido!</font>', g.creatureName)
		else
			local left = math.max(0, (g.respawnAt or 0) - os.time())
			g.pedLabel.Text = string.format('<font color="#AAAAAA">👑 Guardião derrotado</font>\n<font size="15">Volta em %d:%02d</font>', math.floor(left / 60), left % 60)
		end
	end
end

local spawnGuardian -- forward

local function defeatGuardian(g)
	if g.defeated then
		return
	end
	g.defeated = true
	g.alive = false
	local zone = Data.Zones[g.zone]
	local top, topDmg = nil, 0
	for p, dm in pairs(g.damage) do
		if dm > topDmg then
			top, topDmg = p, dm
		end
	end
	if g.body and g.body.Parent then
		api.CaptureFX:FireAllClients(g.body.Position, "Legendary", true)
	end
	for p, dm in pairs(g.damage) do
		local pd = api.sessions[p]
		if pd then
			local coins = math.floor(zone.spinCost * 2 * (0.4 + 0.6 * math.min(1, dm / g.max)))
			pd.coins += coins
			pd.items = pd.items or {}
			pd.items.Estrela = (pd.items.Estrela or 0) + 1
			if api.addXP then
				api.addXP(p, 80)
			end
			if api.questProgress then
				pcall(api.questProgress, p, "boss", 1)
			end
			if p.Parent and ArenaEv then
				ArenaEv:FireClient(p, {type = "end", win = true, text = string.format("👑 GUARDIÃO DERROTADO! +%s moedas e +1 ⭐ Fragmento Estelar", Data.Format(coins))})
			end
			if api.sendState then
				pcall(api.sendState, p)
			end
		end
	end
	if top and api.sessions[top] then
		local gotLegend = math.random() < 0.10
		local id = gotLegend and g.id or epicOf(g.zone)
		if id then
			local mut = gotLegend and "Normal" or "Ouro"
			if giveCreature(top, id, mut, 30) then
				local msg = string.format("👑 %s causou mais dano no Guardião da %s e ganhou %s!", top.DisplayName, zone.name, api.displayName(id, mut))
				if gotLegend then
					api.notifyAll(msg .. " (LENDÁRIA! 10% de chance)", "info")
				else
					api.Notify:FireClient(top, msg, "success")
				end
			end
		end
	end
	if g.body then
		g.body:Destroy()
		g.body = nil
	end
	g.respawnAt = os.time() + GUARD_RESPAWN
	setPedestalText(g)
	task.delay(GUARD_RESPAWN, function()
		spawnGuardian(g)
	end)
end

local function guardianFight(player, g)
	local d = api.sessions[player]
	local sorted = Data.PickTeam(d)
	local team = {}
	for i = 1, math.min(3, #sorted) do
		local st = Data.BattleStats(sorted[i])
		table.insert(team, {item = sorted[i], st = st, hp = st.hp})
	end
	local function fire(t)
		if ArenaEv and player.Parent then
			ArenaEv:FireClient(player, t)
		end
	end
	fire({type = "start", enemy = g.title, side = "Desafiante"})
	local bodyPos = g.body.Position
	local dealt = 0
	local token = g.token
	local function alive()
		return g.alive and g.token == token and g.hp > 0 and player.Parent ~= nil
	end
	for _, f in ipairs(team) do
		if not alive() then
			break
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local from = root and root.Position or (bodyPos + Vector3.new(15, 0, 0))
		local dir = (from - bodyPos) * Vector3.new(1, 0, 1)
		if dir.Magnitude < 1 then
			dir = Vector3.new(1, 0, 0)
		end
		local spot = bodyPos + dir.Unit * (g.size / 2 + 6)
		local model, msize = api.buildCreature(f.item.id, f.item.mutation, 1.1)
		local pos = Vector3.new(spot.X, groundY(spot.X, spot.Z, bodyPos.Y - g.size / 2) + msize / 2, spot.Z)
		local home = CFrame.lookAt(pos, Vector3.new(bodyPos.X, pos.Y, bodyPos.Z))
		model.CFrame = home
		model.Parent = workspace
		local name = api.displayName(f.item.id, f.item.mutation)
		local gui = api.makeLabel(model, "", UDim2.fromOffset(190, 42), msize / 2 + 1.8, 120)
		local function bar()
			gui.TextLabel.Text = string.format('%s\n<font color="#7CFF8C">❤️ %d/%d</font>', name, math.max(0, f.hp), f.st.hp)
		end
		bar()
		while f.hp > 0 and alive() do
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
				fire({type = "log", text = string.format("✨ %s usou %s!", name, ab.name)})
				api.CaptureFX:FireAllClients(model.Position, Data.Creatures[f.item.id].rarity, true)
			end
			dmg = math.floor(dmg)
			g.hp = math.max(0, g.hp - dmg)
			g.damage[player] = (g.damage[player] or 0) + dmg
			dealt += dmg
			g.updateBar()
			TweenService:Create(model, TweenInfo.new(0.15), {CFrame = home * CFrame.new(0, 0, -3)}):Play()
			task.delay(0.18, function()
				if model.Parent then
					TweenService:Create(model, TweenInfo.new(0.2), {CFrame = home}):Play()
				end
			end)
			fire({type = "log", text = string.format("%s causou %d (Guardião: %d%%)", name, dmg, math.floor(g.hp / g.max * 100))})
			if g.hp <= 0 then
				break
			end
			task.wait(0.6)
			local gdmg = math.floor(g.atk * (0.8 + math.random() * 0.4))
			if special and (ab.kind == "freeze" or ab.kind == "stun") then
				gdmg = 0
				fire({type = "log", text = "😵 O Guardião ficou atordoado!"})
			elseif special and ab.kind == "dodge" and math.random() < 0.6 then
				gdmg = 0
				fire({type = "log", text = "💨 " .. name .. " desviou!"})
			elseif special and ab.kind == "shield" then
				gdmg = math.floor(gdmg * 0.5)
			end
			if gdmg > 0 then
				f.hp -= gdmg
				bar()
				fire({type = "log", text = string.format("👑 O Guardião atacou %s: %d", name, gdmg)})
			end
			task.wait(0.7)
		end
		if f.hp <= 0 then
			fire({type = "log", text = "💀 " .. name .. " foi derrotado!"})
		end
		model:Destroy()
	end
	g.fighting[player] = nil
	if g.hp <= 0 and g.token == token then
		defeatGuardian(g)
	elseif g.alive and g.token == token and player.Parent then
		g.cooldown[player] = os.clock() + 12
		fire({type = "end", win = false, text = string.format("😓 Suas criaturas cansaram! Dano: %d. Tente de novo em 12s!", dealt)})
	end
end

spawnGuardian = function(g)
	local id = g.id
	local body, size = api.buildCreature(id, "Normal", 3)
	pcall(function()
		local Visuals = require(ReplicatedStorage:WaitForChild("Visuals"))
		Visuals.AddMutationFX(body, "Ouro")
	end)
	local c0 = g.pos + Vector3.new(0, size / 2 + 1, 0)
	body.CFrame = CFrame.lookAt(c0, c0 - g.dir)
	body.Name = "Guardiao_" .. g.zone
	body.Parent = g.folder
	g.body, g.size = body, size
	g.token = (g.token or 0) + 1
	g.defeated = false
	g.alive = true
	g.damage, g.fighting, g.cooldown = {}, {}, {}

	local minL, maxL = Data.PhaseLevels(5)
	local bst = Data.BattleStats({id = id, mutation = "Normal", level = maxL + 10})
	g.max = math.floor(bst.hp * (3 + 1.2 * math.max(1, #Players:GetPlayers())))
	g.hp = g.max
	g.atk = math.floor(bst.atk * 0.55)

	-- barra de vida
	local hpGui = Instance.new("BillboardGui")
	hpGui.Name = "VidaGuardiao"
	hpGui.Size = UDim2.fromOffset(260, 28)
	hpGui.StudsOffset = Vector3.new(0, size / 2 + 0.5, 0)
	hpGui.AlwaysOnTop = true
	hpGui.MaxDistance = 220
	hpGui.Parent = body
	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = rgb(25, 25, 30)
	bg.BorderSizePixel = 0
	bg.Parent = hpGui
	Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 8)
	local stroke = Instance.new("UIStroke", bg)
	stroke.Color = rgb(255, 213, 74)
	stroke.Thickness = 2
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = rgb(255, 170, 30)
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
	g.updateBar = function()
		fill.Size = UDim2.fromScale(math.clamp(g.hp / g.max, 0, 1), 1)
		txt.Text = string.format("❤️ %s / %s", Data.Format(math.max(0, g.hp)), Data.Format(g.max))
	end
	g.updateBar()
	api.makeLabel(body, string.format('<font color="#FFD54A">👑 %s</font>\n<font size="15">Vença com suas criaturas!</font>', g.title), UDim2.fromOffset(280, 54), size / 2 + 3.4, 200)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Batalhar com suas criaturas"
	prompt.ObjectText = g.title
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 45
	prompt.RequiresLineOfSight = false
	prompt.Parent = body
	prompt.Triggered:Connect(function(player)
		local d = api.sessions[player]
		if not d or not g.alive or g.hp <= 0 or g.fighting[player] then
			return
		end
		if #d.inventory == 0 then
			api.Notify:FireClient(player, "Você precisa de criaturas para enfrentar o Guardião!", "fail")
			return
		end
		local cd = g.cooldown[player]
		if cd and os.clock() < cd then
			api.Notify:FireClient(player, string.format("😓 Suas criaturas estão descansando (%ds).", math.ceil(cd - os.clock())), "fail")
			return
		end
		g.fighting[player] = true
		task.spawn(guardianFight, player, g)
	end)
	setPedestalText(g)
end

local function buildGuardians()
	local folder = Instance.new("Folder")
	folder.Name = "Guardioes"
	folder.Parent = workspace
	for _, zoneId in ipairs(farZones()) do
		local id = pickGuardian(zoneId)
		if id then
			local d = Data.ZoneDir(zoneId)
			local p = Data.ZonePoint(zoneId, GUARD_ALONG, GUARD_ACROSS)
			local y = groundY(p.X, p.Z, 1)
			local pos = Vector3.new(p.X, y, p.Z)
			-- arena de pedra
			local ring = part(folder, Vector3.new(2, 46, 46), CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(120, 115, 110), Enum.Material.Cobblestone, {shape = Enum.PartType.Cylinder})
			ring.Name = "ArenaGuardiao"
			local inner = part(folder, Vector3.new(2.1, 38, 38), CFrame.new(pos + Vector3.new(0, 0.65, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(200, 160, 60), Enum.Material.Slate, {shape = Enum.PartType.Cylinder})
			inner.Name = "ArenaCentro"
			for i = 0, 5 do
				local a = i / 6 * math.pi * 2
				local cp = pos + Vector3.new(math.cos(a) * 21, 4, math.sin(a) * 21)
				part(folder, Vector3.new(2, 8, 2), CFrame.new(cp), rgb(150, 140, 125), Enum.Material.Cobblestone)
				local fire = part(folder, Vector3.new(1.4, 1.4, 1.4), CFrame.new(cp + Vector3.new(0, 4.8, 0)), rgb(255, 200, 60), Enum.Material.Neon, {collide = false, shape = Enum.PartType.Ball})
				local light = Instance.new("PointLight", fire)
				light.Color = rgb(255, 190, 80)
				light.Range = 14
			end
			local signPos = pos + d * -26
			local post = part(folder, Vector3.new(1, 7, 1), CFrame.new(signPos + Vector3.new(0, 3.5, 0)), rgb(90, 70, 50), Enum.Material.Wood)
			local lbl = api.makeLabel(post, "", UDim2.fromOffset(300, 58), 5, 160)
			local c = Data.Creatures[id]
			local g = {zone = zoneId, id = id, pos = pos + Vector3.new(0, 1.2, 0), dir = d, folder = folder,
				creatureName = c.name, title = "Guardião " .. c.name, pedLabel = lbl and lbl:FindFirstChild("TextLabel")}
			guardians[zoneId] = g
			local ok, err = pcall(spawnGuardian, g)
			if not ok then
				warn("[Aventura] guardião " .. zoneId .. ": " .. tostring(err))
			end
		end
	end
	task.spawn(function()
		while true do
			task.wait(1)
			for _, g in pairs(guardians) do
				if not g.alive then
					setPedestalText(g)
				end
			end
		end
	end)
end

------------------------------------------------------------------
-- 🐬 Boto Encantado
------------------------------------------------------------------
local function botoLoop()
	if not Data.Creatures.BotoRosa or not Data.Zones.SwampZone then
		return
	end
	local waited = 0
	while waited < BOTO_FIRST and not ReplicatedStorage:GetAttribute("AvForceBoto") do
		task.wait(1)
		waited += 1
	end
	while true do
		local zoneId = "SwampZone"
		local p = Data.ZonePoint(zoneId, 420, -60)
		local y = groundY(p.X, p.Z, 1)
		local body, size = api.buildCreature("BotoRosa", "Arco-Íris", 1.4)
		local base = CFrame.new(p.X, y + size / 2 + 3, p.Z)
		body.CFrame = base
		body.Name = "BotoEncantado"
		body.Parent = workspace
		local got = {}
		local ends = os.time() + BOTO_DURATION
		boto = {body = body, ends = ends}
		ReplicatedStorage:SetAttribute("AvBotoEnds", ends)
		api.makeLabel(body, '<font color="#FF8CD9">🐬 BOTO ENCANTADO</font>\n<font size="15">Chegue perto e receba o encanto!</font>', UDim2.fromOffset(280, 54), size / 2 + 3, 260)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Receber o encanto"
		prompt.ObjectText = "Boto Encantado"
		prompt.HoldDuration = 0.6
		prompt.MaxActivationDistance = 30
		prompt.RequiresLineOfSight = false
		prompt.Parent = body
		prompt.Triggered:Connect(function(player)
			local d = api.sessions[player]
			if not d or got[player.UserId] then
				if d then
					api.Notify:FireClient(player, "🐬 Você já recebeu o encanto deste Boto. Ele volta em 30 minutos!", "fail")
				end
				return
			end
			got[player.UserId] = true
			local coins = Data.Zones[bestZone(d)].spinCost
			d.coins += coins
			d.boosts = d.boosts or {}
			d.boosts.Sorte = math.max(os.time(), d.boosts.Sorte or 0) + 300
			local extra = ""
			if math.random() < BOTO_CREATURE_CHANCE and giveCreature(player, "BotoRosa", "Normal", 15) then
				extra = " e o BOTO COR-DE-ROSA foi para a sua base!"
				api.notifyAll(string.format("🐬 %s recebeu o encanto e ganhou um Boto Cor-de-Rosa (Secreta)!", player.DisplayName), "info")
			end
			api.CaptureFX:FireAllClients(body.Position, "Secret", true)
			api.Notify:FireClient(player, string.format("🐬 Encanto do Boto: +%s moedas e 🍀 Sorte por 5 min%s", Data.Format(coins), extra), "success")
			if api.sendState then
				pcall(api.sendState, player)
			end
		end)
		api.notifyAll("🐬 O BOTO ENCANTADO apareceu no Igarapé Encantado por 4 minutos! Use o 🗺️ MUNDOS para ir até lá!", "info")
		local t0 = os.clock()
		while os.time() < ends and body.Parent do
			local tt = os.clock() - t0
			body.CFrame = base * CFrame.new(math.sin(tt * 0.5) * 6, math.sin(tt * 2) * 1.5, 0) * CFrame.Angles(0, tt * 0.5, 0)
			task.wait(0.1)
		end
		body:Destroy()
		boto = nil
		ReplicatedStorage:SetAttribute("AvBotoEnds", 0)
		ReplicatedStorage:SetAttribute("AvForceBoto", nil)
		waited = 0
		while waited < BOTO_EVERY - BOTO_DURATION and not ReplicatedStorage:GetAttribute("AvForceBoto") do
			task.wait(1)
			waited += 1
		end
	end
end

------------------------------------------------------------------
-- 🎁 Presentes de Natal
------------------------------------------------------------------
local function giftReward(player, d, g)
	local zone = Data.Zones[g.zone] or Data.Zones.GrassZone
	local coins = math.floor(math.max(500, zone.spinCost * 0.6))
	d.coins += coins
	local av = ensure(d)
	local n = 0
	for _ in pairs(av.gifts) do
		n += 1
	end
	local text = string.format("🎁 Presente encontrado! +%s moedas (%d/%d)", Data.Format(coins), n, giftCount)
	if n >= giftCount and not av.giftsDone then
		av.giftsDone = true
		local id = Data.Creatures.CurupiraNoel and "CurupiraNoel" or "Curupira"
		if giveCreature(player, id, "Arco-Íris", 25) then
			api.notifyAll(string.format("🎄 %s achou TODOS os %d presentes e ganhou o %s!", player.DisplayName, giftCount, api.displayName(id, "Arco-Íris")), "info")
		else
			av.giftsDone = false
		end
	elseif n % 10 == 0 then
		d.boosts = d.boosts or {}
		d.boosts.Moedas = math.max(os.time(), d.boosts.Moedas or 0) + 600
		text ..= " • Bônus: 💸 Moedas x2 por 10 min!"
	end
	api.Notify:FireClient(player, text, "success")
	if api.sendState then
		pcall(api.sendState, player)
	end
end

local function makeGift(folder, id, pos, zoneId)
	local colors = {rgb(220, 40, 50), rgb(40, 160, 80), rgb(50, 110, 230), rgb(240, 190, 40), rgb(180, 70, 200)}
	local c = colors[(id % #colors) + 1]
	local box = part(folder, Vector3.new(3, 3, 3), CFrame.new(pos + Vector3.new(0, 1.6, 0)) * CFrame.Angles(0, math.rad(id * 37), 0), c, Enum.Material.SmoothPlastic, {collide = false})
	box.Name = "Presente_" .. id
	box.CanQuery = false
	box:SetAttribute("GiftId", id)
	local rib = Color3.fromRGB(255, 240, 200)
	local r1 = part(box, Vector3.new(3.1, 3.1, 0.5), box.CFrame, rib, Enum.Material.Neon, {collide = false})
	local r2 = part(box, Vector3.new(0.5, 3.1, 3.1), box.CFrame, rib, Enum.Material.Neon, {collide = false})
	local bow = part(box, Vector3.new(1.2, 1.2, 1.2), box.CFrame * CFrame.new(0, 1.9, 0), rib, Enum.Material.Neon, {collide = false, shape = Enum.PartType.Ball})
	for _, x in ipairs({r1, r2, bow}) do
		x.Anchored = false
		x.CanQuery = false
		x.CanTouch = false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = box, x
		w.Parent = x
	end
	local sp = Instance.new("Sparkles")
	sp.SparkleColor = rgb(255, 230, 120)
	sp.Parent = box
	gifts[id] = {part = box, zone = zoneId}
	box.Touched:Connect(function(hit)
		local char = hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player and char and char.Parent then
			player = Players:GetPlayerFromCharacter(char.Parent)
		end
		local d = player and api.sessions[player]
		if not d then
			return
		end
		local av = ensure(d)
		local key = tostring(id)
		if av.gifts[key] then
			return
		end
		av.gifts[key] = true
		Ev:FireClient(player, "presente", id)
		api.CaptureFX:FireClient(player, box.Position, "Epic", true)
		giftReward(player, d, gifts[id])
	end)
end

local function buildGifts()
	local folder = Instance.new("Folder")
	folder.Name = "PresentesNatal"
	folder.Parent = workspace
	local rng = Random.new(2026)
	local id = 0
	-- ilha do centro
	for i = 1, GIFTS_HUB do
		id += 1
		local a = (i / GIFTS_HUB) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local r = rng:NextNumber(80, 300)
		local x, z = math.cos(a) * r, math.sin(a) * r
		makeGift(folder, id, Vector3.new(x, groundY(x, z, 1), z), "GrassZone")
	end
	-- ilhas
	local M = Data.Map
	for _, zoneId in ipairs(farZones()) do
		for i = 1, GIFTS_PER_ISLAND do
			id += 1
			local along = (i - 0.5) / GIFTS_PER_ISLAND * (M.Phases * M.PhaseLength - 150) + rng:NextNumber(-60, 60) + 60
			local across = rng:NextNumber(-M.Width / 2 + 30, M.Width / 2 - 30)
			local p = Data.ZonePoint(zoneId, along, across)
			makeGift(folder, id, Vector3.new(p.X, groundY(p.X, p.Z, 1), p.Z), zoneId)
		end
	end
	giftCount = id
end

------------------------------------------------------------------
-- Ações do cliente
------------------------------------------------------------------
local handlers = {}

function handlers.estado(player, d)
	local av = ensure(d)
	local zones = {}
	for _, zoneId in ipairs(farZones()) do
		local z = Data.Zones[zoneId]
		table.insert(zones, {id = zoneId, name = z.name, order = z.order, price = z.price, unlocked = d.zones[zoneId] == true})
	end
	local got = {}
	for k in pairs(av.gifts) do
		table.insert(got, tonumber(k))
	end
	return {zones = zones, guardians = guardianStatus(), natal = giftCount > 0, giftTotal = giftCount, gifts = got, botoEnds = boto and boto.ends or 0, now = os.time()}
end

function handlers.ir(player, d, dest)
	if type(dest) ~= "string" then
		return false
	end
	if tpCool[player] and os.clock() - tpCool[player] < 3 then
		return false, "Espere um pouquinho..."
	end
	local rt = api.runtime[player]
	if rt and rt.inArena then
		return false, "Termine a batalha primeiro!"
	end
	local target, look
	if dest == "centro" then
		local y = groundY(0, 60, 1)
		target, look = Vector3.new(0, y + 5, 60), Vector3.zero
	elseif dest == "base" then
		if not (rt and rt.plot and rt.plot.part) then
			return false, "Você ainda não tem base."
		end
		target = rt.plot.part.Position + Vector3.new(0, 5, 0)
		look = target + Vector3.new(0, 0, -10)
	elseif dest == "boto" then
		if not boto then
			return false, "O Boto não está aqui agora."
		end
		if not d.zones.SwampZone then
			return false, "🔒 Libere o Igarapé Encantado na Loja para ir até o Boto!"
		end
		local p = boto.body.Position
		target, look = Vector3.new(p.X + 18, p.Y, p.Z), p
	elseif Data.Zones[dest] and Data.Zones[dest].far then
		if not d.zones[dest] then
			return false, string.format("🔒 Libere %s na Loja (%s moedas)", Data.Zones[dest].name, Data.Format(Data.Zones[dest].price))
		end
		target, look = zoneArrive(dest)
	elseif dest:sub(1, 9) == "guardiao:" then
		local zoneId = dest:sub(10)
		local g = guardians[zoneId]
		if not g or not d.zones[zoneId] then
			return false, "🔒 Libere essa ilha primeiro!"
		end
		local dir = Data.ZoneDir(zoneId)
		target = g.pos - dir * 30 + Vector3.new(0, 5, 0)
		look = g.pos
	else
		return false
	end
	tpCool[player] = os.clock()
	return teleport(player, target, look)
end

function handlers.cartas(player, d)
	local byKey, cards = {}, {}
	for _, it in ipairs(d.inventory) do
		local key = Data.CardKey(it)
		local power = math.floor(Data.BattleStats(it).power * 10)
		local c = byKey[key]
		if not c then
			c = {key = key, id = it.id, mutation = it.mutation or "Normal", evo = it.evo or 0, count = 0, power = power, level = it.level or 1, income = Data.ItemIncome(it), sell = Data.SellPrice(it)}
			byKey[key] = c
			table.insert(cards, c)
		end
		c.count += 1
		if power > c.power then
			c.power = power
			c.level = it.level or 1
		end
	end
	local chosen = {}
	for _, k in ipairs(type(d.team) == "table" and d.team or {}) do
		if byKey[k] and not table.find(chosen, k) then
			table.insert(chosen, k)
		end
	end
	d.team = chosen
	return {cards = cards, chosen = chosen, used = #d.inventory, slots = api.slotsFor(player), maxEvo = Data.MaxEvo or 3}
end

function handlers.equipar(player, d, key)
	if type(key) ~= "string" then
		return false
	end
	d.team = type(d.team) == "table" and d.team or {}
	local idx = table.find(d.team, key)
	if idx then
		table.remove(d.team, idx)
	else
		local exists = false
		for _, it in ipairs(d.inventory) do
			if Data.CardKey(it) == key then
				exists = true
				break
			end
		end
		if not exists then
			return false, "Carta não encontrada."
		end
		if #d.team >= 3 then
			return false, "Você já tem 3 cartas equipadas. Tire uma primeiro!"
		end
		table.insert(d.team, key)
	end
	api.inventoryChanged(player)
	return true
end

------------------------------------------------------------------
-- Inicialização
------------------------------------------------------------------
function Aventura.Init(a)
	api = a
	remotes()
	local ok1, e1 = pcall(buildGuardians)
	if not ok1 then
		warn("[Aventura] guardiões: " .. tostring(e1))
	end
	if isXmas() then
		local ok2, e2 = pcall(buildGifts)
		if not ok2 then
			warn("[Aventura] presentes: " .. tostring(e2))
		end
	end
	task.spawn(function()
		local ok3, e3 = pcall(botoLoop)
		if not ok3 then
			warn("[Aventura] boto: " .. tostring(e3))
		end
	end)

	Fn.OnServerInvoke = function(player, action, ...)
		local d = api.sessions[player]
		local h = type(action) == "string" and handlers[action]
		if not d or not h then
			return nil
		end
		local now = os.clock()
		if lastCall[player] and now - lastCall[player] < 0.15 then
			return nil
		end
		lastCall[player] = now
		local ok, r1, r2 = pcall(h, player, d, ...)
		if not ok then
			warn("[Aventura] " .. tostring(action) .. ": " .. tostring(r1))
			return nil
		end
		return r1, r2
	end

	Players.PlayerRemoving:Connect(function(p)
		lastCall[p] = nil
		tpCool[p] = nil
		for _, g in pairs(guardians) do
			if g.damage then
				g.damage[p] = nil
				g.fighting[p] = nil
				g.cooldown[p] = nil
			end
		end
	end)
	print(string.format("[Aventura] pronto: mundos, %d guardiões, boto, %d presentes", (function()
		local n = 0
		for _ in pairs(guardians) do
			n += 1
		end
		return n
	end)(), giftCount))
end

return Aventura
