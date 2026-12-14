-- Novidades (ServerScriptService, ModuleScript)
--   • Tutorial dos novatos (salvo em d.ex.tutorial)
--   • Aviso de criatura rara nova (banner na tela de quem ganhou)
--   • 🔮 Caldeirão de Fusão: 3 iguais -> 1 da próxima raridade (o jogador escolhe qual)
--   • 🌀 Portais para as ilhas de cada bioma
-- Chamado pelo GameServer: require(script.Parent.Novidades).Init({...})
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Data = require(ReplicatedStorage:WaitForChild("Data"))

local Novidades = {}

local PANTANAL = "PantanalZone"
local TUTORIAL_REWARD = 300
local BANNER_ATIVO = true -- Item 2 (aviso de criatura rara): ligar depois
local HUB_PORTAL_POS = Vector3.new(math.cos(math.rad(30)) * 205, 0, math.sin(math.rad(30)) * 205)
local CAULDRON_POS = Vector3.new(math.cos(math.rad(210)) * 205, 0, math.sin(math.rad(210)) * 205)

local api
local Ev, Fn
local lastCall = {}
local known = {}      -- [player] = {[uid] = true}
local portalCool = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function remotes()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	Ev = folder:FindFirstChild("NovidadesEvent") or Instance.new("RemoteEvent")
	Ev.Name = "NovidadesEvent"
	Ev.Parent = folder
	Fn = folder:FindFirstChild("NovidadesFn") or Instance.new("RemoteFunction")
	Fn.Name = "NovidadesFn"
	Fn.Parent = folder
end

local function part(parent, size, cf, color, material, opts)
	opts = opts or {}
	local p = Instance.new(opts.class or "Part")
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

local function sparkles(p, color, rate)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.6, 0)
	e.Lifetime = NumberRange.new(1, 2)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = rate or 15
	e.Parent = p
	return e
end

------------------------------------------------------------------
-- Portais
------------------------------------------------------------------
local function groundAt(pos)
	return Vector3.new(pos.X, Data.GroundY(pos.X, pos.Z), pos.Z)
end

local function buildRing(folder, center, facing, color, labelText)
	-- arco em pé, de frente para "facing"
	local cf = CFrame.lookAt(center, center + facing)
	local R = 7
	for i = 0, 17 do
		local a = math.rad(i * 20)
		local p = part(folder, Vector3.new(1.6, 1.6, 2.4), cf * CFrame.new(math.cos(a) * R, math.sin(a) * R, 0) * CFrame.Angles(0, 0, a), color, Enum.Material.Neon, {collide = false})
		p.CanQuery = false
	end
	local gate = part(folder, Vector3.new(R * 2 - 2, R * 2 - 2, 1), cf, color:Lerp(Color3.new(1, 1, 1), 0.3), Enum.Material.ForceField, {collide = false, transp = 0.15})
	gate.Name = "Gate"
	sparkles(gate, color, 25)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 22
	light.Brightness = 2
	light.Parent = gate
	-- base de pedra
	part(folder, Vector3.new(R * 2 + 4, 1.2, 6), CFrame.new(center.X, center.Y - R - 0.6, center.Z) * (cf - cf.Position), rgb(120, 110, 100), Enum.Material.Slate)
	if api.makeLabel then
		api.makeLabel(gate, labelText, UDim2.fromOffset(280, 60), R + 3, 140)
	end
	return gate
end

local function teleport(player, target, lookTo)
	if portalCool[player] and os.clock() - portalCool[player] < 4 then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return
	end
	portalCool[player] = os.clock()
	Ev:FireClient(player, "teleporte")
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
end

local function onTouch(gate, fn)
	gate.Touched:Connect(function(hit)
		local char = hit.Parent
		local player = char and Players:GetPlayerFromCharacter(char)
		if not player and char and char.Parent then
			player = Players:GetPlayerFromCharacter(char.Parent) -- montaria/acessório
		end
		if player then
			fn(player)
		end
	end)
end

local PORTAL_R = 240 -- portais em volta do centro (ilha do lobby)
local ZONE_LOOK = {
	GrassZone = {rgb(90, 210, 90), "🌳", "Folhitos, Brotossauros e o Rei Ipê!"},
	IceZone = {rgb(140, 220, 255), "❄️", "Pinguins, Nevascos e muito gelo!"},
	FireZone = {rgb(255, 110, 40), "🔥", "Vulcões, lava e criaturas de fogo!"},
	DesertZone = {rgb(255, 200, 70), "🏜️", "Areia dourada e tesouros!"},
	SwampZone = {rgb(60, 200, 170), "🌊", "Rios encantados e o Boto!"},
	CrystalZone = {rgb(190, 120, 255), "💎", "Cristais mágicos e a Matinta!"},
	PantanalZone = {rgb(170, 230, 80), "🌾", "Capivaras, tuiuiús, onças... e a lenda do MINHOCÃO!"},
	SkyZone = {rgb(200, 230, 255), "☁️", "Pipas, raios, arco-íris... e a lenda da MÃE-DO-OURO!"},
}

local function wall(folder, cf, size)
	local w = part(folder, size, cf, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, {transp = 1})
	w.Name = "ParedeInvisivel"
	w.CanQuery = false
	return w
end

local function buildIsland(folder, zoneId)
	local zone = Data.Zones[zoneId]
	local look = ZONE_LOOK[zoneId] or {rgb(200, 200, 200), "🌀", ""}
	local d, right = Data.ZoneDir(zoneId)
	local a = math.rad(zone.angle)
	local hubPos = Vector3.new(math.cos(a) * PORTAL_R, 0, math.sin(a) * PORTAL_R)
	if zoneId == PANTANAL then
		HUB_PORTAL_POS = hubPos
	end

	-- portal na ilha do centro (virado para o meio)
	local hubGround = groundAt(hubPos)
	local toCenter = (-hubPos * Vector3.new(1, 0, 1)).Unit
	local lockText = zone.price > 0 and string.format("🔒 %s moedas na Loja", Data.Format(zone.price)) or "✅ Liberado!"
	local hubGate = buildRing(folder, hubGround + Vector3.new(0, 8.2, 0), toCenter, look[1],
		string.format('%s %s\n<font size="14">%s</font>', look[2], string.upper(zone.name), lockText))
	local hubBack = hubGround + toCenter * 16 + Vector3.new(0, 4, 0)

	-- praça de chegada na ilha (deque de madeira)
	local plazaY = 1
	local plaza = Data.ZonePoint(zoneId, -32, 0)
	local deckCF = CFrame.lookAt(Vector3.new(plaza.X, plazaY + 0.1, plaza.Z), Vector3.new(plaza.X, plazaY + 0.1, plaza.Z) + d)
	local deck = part(folder, Vector3.new(100, 1, 66), deckCF, rgb(150, 110, 70), Enum.Material.WoodPlanks)
	deck.Name = "Praca_" .. zoneId
	local arrive = Data.ZonePoint(zoneId, -40, 0) + Vector3.new(0, plazaY + 4, 0)
	local backPos = Data.ZonePoint(zoneId, -58, 0) + Vector3.new(0, plazaY + 7.8, 0)
	local backGate = buildRing(folder, backPos, d, rgb(255, 200, 80), '🏠 VOLTAR PARA O CENTRO\n<font size="14">Portal de volta</font>')

	-- placa de boas-vindas
	local signPos = Data.ZonePoint(zoneId, -20, -30)
	local post = part(folder, Vector3.new(1, 8, 1), CFrame.new(signPos + Vector3.new(0, plazaY + 4, 0)), rgb(90, 70, 50), Enum.Material.Wood)
	if api.makeLabel then
		api.makeLabel(post, string.format('%s %s\n<font size="14">%s</font>', look[2], string.upper(zone.name), look[3]), UDim2.fromOffset(300, 60), 6, 120)
	end

	-- paredes invisíveis em volta da ilha (ninguém cai)
	local M = Data.Map
	local half = M.Width / 2 + 45
	local back, front = -125, M.Phases * M.PhaseLength + 50
	local midAlong = (back + front) / 2
	local len = front - back
	local H = 400
	for _, side in ipairs({-1, 1}) do
		local c = Data.ZonePoint(zoneId, midAlong, side * half)
		wall(folder, CFrame.lookAt(Vector3.new(c.X, H / 2 - 50, c.Z), Vector3.new(c.X, H / 2 - 50, c.Z) + d), Vector3.new(4, H, len))
	end
	for _, al in ipairs({back, front}) do
		local c = Data.ZonePoint(zoneId, al, 0)
		wall(folder, CFrame.lookAt(Vector3.new(c.X, H / 2 - 50, c.Z), Vector3.new(c.X, H / 2 - 50, c.Z) + d), Vector3.new(half * 2 + 8, H, 4))
	end

	-- mar de nuvens em volta da ilha do céu
	if zoneId == "SkyZone" then
		local rng = Random.new(88)
		for i = 1, 70 do
			local al = rng:NextNumber(-150, M.Phases * M.PhaseLength + 100)
			local side = rng:NextNumber() < 0.5 and -1 or 1
			local ac = side * rng:NextNumber(half - 20, half + 160)
			local c = Data.ZonePoint(zoneId, al, ac)
			local sz = rng:NextNumber(30, 70)
			local cloud = part(folder, Vector3.new(sz, sz * 0.45, sz * 0.8), CFrame.new(c.X, rng:NextNumber(-45, -15), c.Z), Color3.fromRGB(250, 250, 255), Enum.Material.SmoothPlastic, {collide = false})
			Instance.new("SpecialMesh", cloud).MeshType = Enum.MeshType.Sphere
			cloud.CastShadow = false
			cloud.CanQuery = false
		end
	end

	onTouch(hubGate, function(player)
		teleport(player, arrive, arrive + d * 10)
	end)
	onTouch(backGate, function(player)
		teleport(player, hubBack, Vector3.zero)
	end)
end

local function buildPortals()
	local folder = Instance.new("Folder")
	folder.Name = "Portais"
	folder.Parent = workspace
	for zoneId, zone in pairs(Data.Zones) do
		if zone.far then
			local ok, err = pcall(buildIsland, folder, zoneId)
			if not ok then
				warn("[Novidades] ilha " .. zoneId .. ": " .. tostring(err))
			end
		end
	end
	-- parede redonda em volta da ilha do centro
	local R, n = 345, 36
	for i = 0, n - 1 do
		local ang = (i + 0.5) / n * math.pi * 2
		local pos = Vector3.new(math.cos(ang) * R, 150, math.sin(ang) * R)
		wall(folder, CFrame.lookAt(pos, Vector3.new(0, 150, 0)), Vector3.new(2 * math.pi * R / n + 6, 400, 4))
	end
end

------------------------------------------------------------------
-- Caldeirão de Fusão
------------------------------------------------------------------
local function buildCauldron()
	local folder = Instance.new("Folder")
	folder.Name = "CaldeiraoFusao"
	folder.Parent = workspace
	local g = groundAt(CAULDRON_POS)
	part(folder, Vector3.new(1, 16, 16), CFrame.new(g + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(70, 60, 80), Enum.Material.Slate, {shape = Enum.PartType.Cylinder})
	local pot = part(folder, Vector3.new(6, 10, 10), CFrame.new(g + Vector3.new(0, 4, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 35, 45), Enum.Material.Metal, {shape = Enum.PartType.Cylinder})
	pot.Name = "Caldeirao"
	local liquid = part(folder, Vector3.new(0.6, 9, 9), CFrame.new(g + Vector3.new(0, 7.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(170, 80, 255), Enum.Material.Neon, {shape = Enum.PartType.Cylinder, collide = false})
	sparkles(liquid, rgb(200, 120, 255), 30)
	local light = Instance.new("PointLight")
	light.Color = rgb(180, 90, 255)
	light.Range = 20
	light.Brightness = 2.5
	light.Parent = liquid
	for i = 0, 3 do
		local a = math.rad(i * 90 + 45)
		part(folder, Vector3.new(1.2, 3, 1.2), CFrame.new(g + Vector3.new(math.cos(a) * 4, 1.5, math.sin(a) * 4)), rgb(40, 35, 45), Enum.Material.Metal)
	end
	if api.makeLabel then
		api.makeLabel(liquid, '🔮 CALDEIRÃO DE FUSÃO\n<font size="14">3 criaturas iguais = 1 mais rara (você escolhe!)</font>', UDim2.fromOffset(300, 60), 6, 120)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Fundir criaturas"
	prompt.ObjectText = "🔮 Caldeirão de Fusão"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = pot
	prompt.Triggered:Connect(function(player)
		Ev:FireClient(player, "abrirFusao")
	end)
	return liquid
end

local cauldronPart

local function fusionGroups(d)
	local groups, order = {}, {}
	for _, item in ipairs(d.inventory) do
		local c = Data.Creatures[item.id]
		if c and (item.evo or 0) == 0 and Data.FuseTargets(item.id) then
			local key = item.id .. "|" .. item.mutation
			if not groups[key] then
				groups[key] = {id = item.id, mutation = item.mutation, count = 0}
				table.insert(order, groups[key])
			end
			groups[key].count += 1
		end
	end
	local list = {}
	for _, g in ipairs(order) do
		local c = Data.Creatures[g.id]
		local targets, nextOrder = Data.FuseTargets(g.id)
		table.insert(list, {
			id = g.id, mutation = g.mutation, count = g.count, need = Data.FuseNeed(g.id),
			name = api.displayName(g.id, g.mutation), rarity = c.rarity, targets = targets, targetOrder = nextOrder,
		})
	end
	table.sort(list, function(a, b)
		local ra, rb = Data.RarityOrder[a.rarity], Data.RarityOrder[b.rarity]
		if (a.count >= a.need) ~= (b.count >= b.need) then
			return a.count >= a.need
		end
		if ra ~= rb then
			return ra > rb
		end
		return a.name < b.name
	end)
	return list
end

local function fuse(player, d, id, mutation, targetId)
	if type(id) ~= "string" or type(mutation) ~= "string" or type(targetId) ~= "string" then
		return false, "Pedido inválido."
	end
	local c = Data.Creatures[id]
	local targets = c and Data.FuseTargets(id)
	if not targets or not table.find(targets, targetId) then
		return false, "Essa fusão não existe."
	end
	local need = Data.FuseNeed(id)
	local same = {}
	for i, item in ipairs(d.inventory) do
		if item.id == id and item.mutation == mutation and (item.evo or 0) == 0 then
			table.insert(same, i)
		end
	end
	if #same < need then
		return false, string.format("Você precisa de %d %s iguais (tem %d).", need, c.name, #same)
	end
	-- usa as de MENOR nível (guarda as melhores)
	table.sort(same, function(a, b)
		return (d.inventory[a].level or 1) < (d.inventory[b].level or 1)
	end)
	local use = {}
	local maxLevel, maxPhase = 1, 1
	for k = 1, need do
		local idx = same[k]
		table.insert(use, idx)
		maxLevel = math.max(maxLevel, d.inventory[idx].level or 1)
		maxPhase = math.max(maxPhase, d.inventory[idx].phase or 1)
	end
	table.sort(use, function(a, b)
		return a > b
	end)
	for _, idx in ipairs(use) do
		table.remove(d.inventory, idx)
	end
	local item = {id = targetId, mutation = mutation, level = maxLevel + 2, phase = maxPhase, uid = HttpService:GenerateGUID(false)}
	table.insert(d.inventory, item)
	d.captures = (d.captures or 0) + 1
	local tc = Data.Creatures[targetId]
	api.Notify:FireClient(player, string.format("🔮 Fusão! %d %s viraram %s (%s)!", need, c.name, api.displayName(targetId, mutation), Data.RarityNames[tc.rarity]), "success")
	if Data.RarityOrder[tc.rarity] >= 5 and api.notifyAll then
		api.notifyAll(string.format("🔮 %s fundiu criaturas e ganhou um %s (%s)!", player.DisplayName, api.displayName(targetId, mutation), Data.RarityNames[tc.rarity]), "info")
	end
	if cauldronPart then
		api.CaptureFX:FireAllClients(cauldronPart.Position + Vector3.new(0, 2, 0), tc.rarity, true)
	end
	api.inventoryChanged(player)
	return true
end

------------------------------------------------------------------
-- Criatura rara nova -> banner na tela
------------------------------------------------------------------
local function watchInventories()
	while true do
		task.wait(0.5)
		for _, player in ipairs(Players:GetPlayers()) do
			local d = api.sessions[player]
			if d and d.inventory then
				local k = known[player]
				local fresh = {}
				local news = {}
				for _, item in ipairs(d.inventory) do
					if item.uid then
						fresh[item.uid] = true
						if k and not k[item.uid] then
							table.insert(news, item)
						end
					end
				end
				known[player] = fresh
				for _, item in ipairs(news) do
					local c = Data.Creatures[item.id]
					if c and Data.RarityOrder[c.rarity] >= 3 then
						local rt = api.runtime and api.runtime[player]
						local wait = (rt and rt.lastSpin and os.clock() - rt.lastSpin < 1.5) and 3.3 or 0
						task.delay(wait, function()
							if player.Parent then
								Ev:FireClient(player, "nova", {id = item.id, mutation = item.mutation, rarity = c.rarity, name = api.displayName(item.id, item.mutation)})
							end
						end)
					end
				end
			end
		end
	end
end

------------------------------------------------------------------
-- Pedidos do cliente
------------------------------------------------------------------
local handlers = {}

handlers.estado = function(player, d)
	d.ex = d.ex or {}
	if not d.ex.tutorial and (d.captures or 0) >= 25 then
		d.ex.tutorial = true -- veterano: não mostra o tutorial
	end
	local rt = api.runtime and api.runtime[player]
	local plot = rt and rt.plot and rt.plot.part
	return {
		tutorial = d.ex.tutorial == true,
		captures = d.captures or 0,
		plot = plot and plot.Position or nil,
		cauldron = cauldronPart and cauldronPart.Position or nil,
		portal = HUB_PORTAL_POS,
	}
end

handlers.tutorialFeito = function(player, d)
	d.ex = d.ex or {}
	if d.ex.tutorial then
		return false
	end
	d.ex.tutorial = true
	d.coins = (d.coins or 0) + TUTORIAL_REWARD
	api.Notify:FireClient(player, string.format("🎓 Tutorial completo! +%d moedas de presente!", TUTORIAL_REWARD), "success")
	if api.sendState then
		api.sendState(player)
	end
	return true
end

handlers.funil = function(player, d, step, name)
	-- funil de novatos no Creator Hub (Análises > Funis): mostra onde a criança desiste
	if type(step) ~= "number" or step < 1 or step > 20 or type(name) ~= "string" then
		return false
	end
	pcall(function()
		game:GetService("AnalyticsService"):LogOnboardingFunnelStepEvent(player, math.floor(step), string.sub(name, 1, 40))
	end)
	return true
end

handlers.fusoes = function(player, d)
	return fusionGroups(d)
end

handlers.fundir = function(player, d, id, mutation, targetId)
	local ok, err = fuse(player, d, id, mutation, targetId)
	if not ok and err then
		api.Notify:FireClient(player, "🔮 " .. err, "fail")
	end
	return ok, fusionGroups(d)
end

function Novidades.Init(a)
	api = a
	remotes()
	local okP, errP = pcall(buildPortals)
	if not okP then
		warn("[Novidades] portais: " .. tostring(errP))
	end
	local ok, res = pcall(buildCauldron)
	if ok then
		cauldronPart = res
	else
		warn("[Novidades] caldeirão: " .. tostring(res))
	end

	Fn.OnServerInvoke = function(player, action, ...)
		local d = api.sessions[player]
		local h = type(action) == "string" and handlers[action]
		if not d or not h then
			return nil
		end
		local now = os.clock()
		if lastCall[player] and now - lastCall[player] < 0.1 then
			return nil
		end
		lastCall[player] = now
		local ok, r1, r2 = pcall(h, player, d, ...)
		if not ok then
			warn("[Novidades] " .. tostring(action) .. ": " .. tostring(r1))
			return nil
		end
		return r1, r2
	end

	Players.PlayerRemoving:Connect(function(p)
		known[p] = nil
		lastCall[p] = nil
		portalCool[p] = nil
	end)
	if BANNER_ATIVO then
		task.spawn(watchInventories)
	end
	print("[Novidades] pronto: tutorial, fusão, portais das ilhas")
end

return Novidades
