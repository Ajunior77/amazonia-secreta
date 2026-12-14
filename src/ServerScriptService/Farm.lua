-- Farm: pontos de coleta nos biomas, Oficina (trocar recursos por itens) e evolução de criaturas
-- Fica no ServerScriptService. Iniciado pelo GameServer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Data = require(ReplicatedStorage:WaitForChild("Data"))

local Farm = {}

local SHOP_POS = Vector3.new(0, 0, -210)
local rgb = Color3.fromRGB

function Farm.Init(ctx)
	local sessions, Notify = ctx.sessions, ctx.Notify
	local M = Data.Map
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local function remote(name)
		local r = remotes:FindFirstChild(name)
		if not r then
			r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = remotes
		end
		return r
	end
	local Craft = remote("Craft")
	local Evolve = remote("Evolve")
	local FarmEvent = remote("FarmEvent")

	local folder = Instance.new("Folder")
	folder.Name = "Farm"
	folder.Parent = workspace

	local function part(parent, size, cf, color, material, opts)
		opts = opts or {}
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = opts.collide == true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if opts.ball then
			p.Shape = Enum.PartType.Ball
		end
		p.Parent = parent
		return p
	end

	------------------------------------------------------------------
	-- Visual de cada ponto de coleta
	------------------------------------------------------------------
	local NODE_LOOK = {}
	NODE_LOOK.Fruta = function(m, pos, rng)
		part(m, Vector3.new(5, 3.4, 5), CFrame.new(pos + Vector3.new(0, 1.6, 0)), rgb(55, 135, 50), Enum.Material.Grass, {ball = true})
		for i = 1, 6 do
			part(m, Vector3.new(0.9, 0.9, 0.9), CFrame.new(pos + Vector3.new(rng:NextNumber(-1.8, 1.8), rng:NextNumber(1.6, 3.2), rng:NextNumber(-1.8, 1.8))), rgb(235, 60, 50), Enum.Material.SmoothPlastic, {ball = true})
		end
	end
	NODE_LOOK.Gelo = function(m, pos, rng)
		for i = 1, 4 do
			local h = rng:NextNumber(3, 6)
			part(m, Vector3.new(1.2, h, 1.2), CFrame.new(pos + Vector3.new(rng:NextNumber(-1, 1), h / 2, rng:NextNumber(-1, 1))) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)), rgb(150, 225, 255), Enum.Material.Glass).Transparency = 0.2
		end
	end
	NODE_LOOK.Lava = function(m, pos, rng)
		part(m, Vector3.new(4.5, 3, 4), CFrame.new(pos + Vector3.new(0, 1.3, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0.2), rgb(45, 35, 32), Enum.Material.Basalt)
		for i = 1, 3 do
			part(m, Vector3.new(0.4, 2.4, 0.4), CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 1.6, rng:NextNumber(-1.5, 1.5))) * CFrame.Angles(0, 0, rng:NextNumber(-1, 1)), rgb(255, 110, 30), Enum.Material.Neon)
		end
	end
	NODE_LOOK.Pepita = function(m, pos, rng)
		part(m, Vector3.new(4, 2.4, 3.6), CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), rgb(190, 150, 100), Enum.Material.Sandstone)
		for i = 1, 4 do
			part(m, Vector3.new(0.9, 0.7, 0.9), CFrame.new(pos + Vector3.new(rng:NextNumber(-1.4, 1.4), 2.3, rng:NextNumber(-1.2, 1.2))), rgb(255, 205, 60), Enum.Material.Foil, {ball = true})
		end
	end
	NODE_LOOK.Acai = function(m, pos, rng)
		local trunk = part(m, Vector3.new(0.7, 7, 0.7), CFrame.new(pos + Vector3.new(0, 3.5, 0)), rgb(120, 95, 70), Enum.Material.Wood)
		for i = 1, 5 do
			local a = i * 1.25
			part(m, Vector3.new(0.3, 0.3, 3.5), CFrame.new(pos + Vector3.new(math.cos(a) * 1.5, 7, math.sin(a) * 1.5)) * CFrame.Angles(0, -a + math.pi / 2, 0.25), rgb(60, 140, 60), Enum.Material.Grass)
		end
		for i = 1, 7 do
			part(m, Vector3.new(0.5, 0.5, 0.5), CFrame.new(pos + Vector3.new(rng:NextNumber(-0.7, 0.7), rng:NextNumber(5.6, 6.6), rng:NextNumber(-0.7, 0.7))), rgb(80, 30, 110), Enum.Material.SmoothPlastic, {ball = true})
		end
		return trunk
	end
	NODE_LOOK.Gema = function(m, pos, rng)
		local colors = {rgb(190, 100, 255), rgb(100, 210, 255), rgb(255, 120, 220)}
		for i = 1, 4 do
			local h = rng:NextNumber(2.5, 5.5)
			part(m, Vector3.new(1.3, h, 1.3), CFrame.new(pos + Vector3.new(rng:NextNumber(-1.2, 1.2), h / 2, rng:NextNumber(-1.2, 1.2))) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)), colors[rng:NextInteger(1, 3)], Enum.Material.Neon)
		end
	end

	NODE_LOOK.Pena = function(m, pos, rng)
		part(m, Vector3.new(4.5, 1.2, 4.5), CFrame.new(pos + Vector3.new(0, 0.6, 0)), rgb(120, 90, 55), Enum.Material.Wood, {ball = true})
		part(m, Vector3.new(3.2, 0.6, 3.2), CFrame.new(pos + Vector3.new(0, 1.1, 0)), rgb(80, 60, 40), Enum.Material.Grass, {ball = true})
		local colors = {rgb(250, 250, 250), rgb(40, 90, 210), rgb(255, 210, 40), rgb(215, 40, 40)}
		for i = 1, 5 do
			local a = i * 1.25
			part(m, Vector3.new(0.3, 2.6, 0.8), CFrame.new(pos + Vector3.new(math.cos(a) * 0.9, 2.2, math.sin(a) * 0.9)) * CFrame.Angles(0, -a, 0.35), colors[rng:NextInteger(1, #colors)], Enum.Material.SmoothPlastic, {ball = true})
		end
	end

	NODE_LOOK.Nuvem = function(m, pos, rng)
		for i = 1, 4 do
			part(m, Vector3.new(2.6, 2, 2.4) * rng:NextNumber(0.8, 1.2), CFrame.new(pos + Vector3.new(rng:NextNumber(-1.2, 1.2), 1.2 + rng:NextNumber(0, 1), rng:NextNumber(-1, 1))), rgb(250, 250, 255), Enum.Material.SmoothPlastic, {ball = true})
		end
	end

	local resByZone = {}
	for resId, r in pairs(Data.Resources) do
		if r.zone then
			resByZone[r.zone] = resId
		end
	end

	------------------------------------------------------------------
	-- Criar os pontos de coleta em todas as fases
	------------------------------------------------------------------
	local function collect(player, node)
		local d = sessions[player]
		if not d or not node.ready then
			return
		end
		if not d.zones[node.zone] then
			Notify:FireClient(player, "🔒 Desbloqueie essa zona para coletar aqui.", "fail")
			return
		end
		if node.phase > (d.phases[node.zone] or 1) then
			Notify:FireClient(player, string.format("🔒 Desbloqueie a Fase %d para coletar aqui.", node.phase), "fail")
			return
		end
		node.ready = false
		local amount = math.random(1, 2) + math.floor(node.phase * 0.8)
		d.items[node.res] = (d.items[node.res] or 0) + amount
		local star = math.random() < Data.Farm.StarChance * (1 + node.phase * 0.15)
		if star then
			d.items.Estrela = (d.items.Estrela or 0) + 1
		end
		FarmEvent:FireClient(player, {type = "collect", res = node.res, amount = amount, star = star})
		ctx.CaptureFX:FireClient(player, node.base.Position, star and "Legendary" or "Rare", star)
		ctx.addXP(player, 3)
		ctx.sendState(player)
		for _, p in ipairs(node.model:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Transparency = 1
			end
		end
		node.prompt.Enabled = false
		node.label.Enabled = false
		task.delay(Data.Farm.Respawn, function()
			for p, t in pairs(node.transp) do
				p.Transparency = t
			end
			node.prompt.Enabled = true
			node.label.Enabled = true
			node.ready = true
		end)
	end

	local rng = Random.new(777)
	for zoneId in pairs(Data.Zones) do
		local resId = resByZone[zoneId]
		local res = Data.Resources[resId]
		for phase = 1, M.Phases do
			for n = 1, Data.Farm.NodesPerPhase do
				local along = (phase - 1) * M.PhaseLength + rng:NextNumber(10, M.PhaseLength - 10)
				local across = rng:NextNumber(-M.Width / 2 + 20, M.Width / 2 - 20)
				local p = Data.ZonePoint(zoneId, along, across)
				local pos = Vector3.new(p.X, Data.GroundY(p.X, p.Z) - 0.2, p.Z)
				local model = Instance.new("Model")
				model.Name = resId .. "_F" .. phase
				model.Parent = folder
				NODE_LOOK[resId](model, pos, rng)
				local base = part(model, Vector3.new(3, 3, 3), CFrame.new(pos + Vector3.new(0, 2, 0)), rgb(255, 255, 255))
				base.Transparency = 1
				base.Name = "Base"
				local transp = {}
				for _, d in ipairs(model:GetDescendants()) do
					if d:IsA("BasePart") then
						transp[d] = d.Transparency
					end
				end
				local label = ctx.makeLabel(base, string.format("%s %s\n<font size=\"14\">Fase %d</font>", res.icon, res.name, phase), UDim2.fromOffset(160, 40), 4, 60)
				local prompt = Instance.new("ProximityPrompt")
				prompt.ActionText = "Coletar"
				prompt.ObjectText = res.icon .. " " .. res.name
				prompt.HoldDuration = 1.2
				prompt.MaxActivationDistance = 12
				prompt.RequiresLineOfSight = false
				prompt.Parent = base
				local node = {model = model, base = base, prompt = prompt, label = label, transp = transp, zone = zoneId, phase = phase, res = resId, ready = true}
				prompt.Triggered:Connect(function(player)
					collect(player, node)
				end)
			end
		end
		task.wait()
	end

	------------------------------------------------------------------
	-- Oficina
	------------------------------------------------------------------
	local shop = Instance.new("Folder")
	shop.Name = "Oficina"
	shop.Parent = workspace
	local gy = Data.GroundY(SHOP_POS.X, SHOP_POS.Z)
	local S = Vector3.new(SHOP_POS.X, gy, SHOP_POS.Z)
	part(shop, Vector3.new(26, 1, 18), CFrame.new(S + Vector3.new(0, 0.5, 0)), rgb(120, 90, 60), Enum.Material.WoodPlanks, {collide = true})
	for _, x in ipairs({-12, 12}) do
		for _, z in ipairs({-8, 8}) do
			part(shop, Vector3.new(1.5, 12, 1.5), CFrame.new(S + Vector3.new(x, 6.5, z)), rgb(90, 65, 45), Enum.Material.Wood, {collide = true})
		end
	end
	for _, side in ipairs({-1, 1}) do
		part(shop, Vector3.new(28, 1, 11), CFrame.new(S + Vector3.new(0, 14, side * 4.6)) * CFrame.Angles(side * math.rad(25), 0, 0), rgb(170, 60, 45), Enum.Material.Wood, {collide = true})
	end
	local counter = part(shop, Vector3.new(14, 3.5, 3), CFrame.new(S + Vector3.new(0, 2.75, 3)), rgb(100, 75, 50), Enum.Material.Wood, {collide = true})
	part(shop, Vector3.new(3, 1.6, 1.6), CFrame.new(S + Vector3.new(-3, 5.3, 3)), rgb(60, 60, 65), Enum.Material.Metal, {collide = true}) -- bigorna
	local cauldron = part(shop, Vector3.new(3, 3, 3), CFrame.new(S + Vector3.new(4, 5.5, 3)), rgb(40, 40, 45), Enum.Material.Metal, {ball = true})
	local brew = part(shop, Vector3.new(2.4, 0.6, 2.4), CFrame.new(S + Vector3.new(4, 6.9, 3)), rgb(120, 255, 140), Enum.Material.Neon)
	local bubbles = Instance.new("ParticleEmitter")
	bubbles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	bubbles.Color = ColorSequence.new(rgb(140, 255, 160))
	bubbles.Size = NumberSequence.new(0.4, 0)
	bubbles.Speed = NumberRange.new(1, 3)
	bubbles.Rate = 10
	bubbles.LightEmission = 1
	bubbles.Parent = brew
	local lamp = Instance.new("PointLight")
	lamp.Color = rgb(140, 255, 160)
	lamp.Range = 16
	lamp.Parent = brew
	ctx.makeLabel(counter, "🛠️ OFICINA\n<font size=\"16\">Troque recursos por poções, baús e ovos</font>", UDim2.fromOffset(320, 64), 13, 150)
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.ActionText = "Abrir Oficina"
	shopPrompt.ObjectText = "🛠️ Oficina"
	shopPrompt.HoldDuration = 0.2
	shopPrompt.MaxActivationDistance = 14
	shopPrompt.RequiresLineOfSight = false
	shopPrompt.Parent = counter
	shopPrompt.Triggered:Connect(function(player)
		FarmEvent:FireClient(player, {type = "shop"})
	end)

	------------------------------------------------------------------
	-- Criar itens
	------------------------------------------------------------------
	local recipesById = {}
	for _, r in ipairs(Data.Recipes) do
		recipesById[r.id] = r
	end

	local function bestZone(d)
		local best, bestOrder = "GrassZone", 0
		for zoneId in pairs(d.zones) do
			local z = Data.Zones[zoneId]
			if z and z.order > bestOrder then
				best, bestOrder = zoneId, z.order
			end
		end
		return best
	end

	local function randomCreature(d, minOrder, allowSecret)
		local pool = {}
		for id, c in pairs(Data.Creatures) do
			local ord = Data.RarityOrder[c.rarity]
			local zoneOk = (c.zone == "*") or d.zones[c.zone]
			if zoneOk and ord >= minOrder and (allowSecret or c.rarity ~= "Secret") then
				table.insert(pool, {id = id, w = Data.Rarities[c.rarity].weight})
			end
		end
		if #pool == 0 then
			return nil
		end
		local total = 0
		for _, e in ipairs(pool) do
			total += e.w
		end
		local roll = math.random() * total
		for _, e in ipairs(pool) do
			roll -= e.w
			if roll <= 0 then
				return e.id
			end
		end
		return pool[#pool].id
	end

	local function giveCreature(player, d, id)
		local c = Data.Creatures[id]
		local zone = (c.zone ~= "*") and c.zone or bestZone(d)
		local phase = d.phases[zone] or 1
		local minL, maxL = Data.PhaseLevels(phase)
		local item = {id = id, mutation = (math.random() < 0.12) and "Ouro" or "Normal", level = math.random(minL, maxL), phase = phase, uid = HttpService:GenerateGUID(false)}
		table.insert(d.inventory, item)
		d.captures += 1
		local name = ctx.displayName(item.id, item.mutation)
		FarmEvent:FireClient(player, {type = "reward", text = string.format("🥚 Nasceu: %s (%s) Nv %d!", name, Data.RarityNames[c.rarity], item.level), rarity = c.rarity})
		if Data.RarityOrder[c.rarity] >= 4 then
			Notify:FireAllClients(string.format("🥚 %s chocou um %s (%s) na Oficina!", player.DisplayName, name, Data.RarityNames[c.rarity]), "info")
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			ctx.CaptureFX:FireAllClients(root.Position, c.rarity, Data.RarityOrder[c.rarity] >= 4)
		end
	end

	Craft.OnServerEvent:Connect(function(player, recipeId)
		local d = sessions[player]
		local r = type(recipeId) == "string" and recipesById[recipeId]
		if not d or not r then
			return
		end
		for res, n in pairs(r.cost) do
			if (d.items[res] or 0) < n then
				Notify:FireClient(player, string.format("Faltam %d %s %s.", n - (d.items[res] or 0), Data.Resources[res].icon, Data.Resources[res].name), "fail")
				return
			end
		end
		local needsSlot = (r.id == "Ovo" or r.id == "OvoReal" or r.id == "OvoPantanal" or r.id == "OvoCeu")
		if needsSlot and #d.inventory >= ctx.slotsFor(player) then
			Notify:FireClient(player, "🎒 Base cheia! Venda criaturas antes de chocar um ovo.", "fail")
			return
		end
		for res, n in pairs(r.cost) do
			d.items[res] -= n
		end
		local now = os.time()
		if r.id == "Sorte" or r.id == "Moedas" then
			d.boosts[r.id] = math.max(now, d.boosts[r.id] or 0) + 600
			Notify:FireClient(player, string.format("🧪 %s ativada por 10 minutos!", r.name), "success")
		elseif r.id == "Bau" then
			if math.random() < 0.7 or #d.inventory >= ctx.slotsFor(player) then
				local coins = math.floor(Data.Zones[bestZone(d)].spinCost * 2.5 * (0.6 + math.random()))
				d.coins += coins
				FarmEvent:FireClient(player, {type = "reward", text = string.format("🎁 Baú Surpresa: +%s moedas!", Data.Format(coins)), rarity = "Rare"})
			else
				giveCreature(player, d, randomCreature(d, 2, false))
			end
		elseif r.id == "Ovo" then
			giveCreature(player, d, randomCreature(d, 3, false))
		elseif r.id == "OvoPantanal" or r.id == "OvoCeu" then
			local eggZone = r.id == "OvoCeu" and "SkyZone" or "PantanalZone"
			local pool, total = {}, 0
			for id, c in pairs(Data.Creatures) do
				local ord = Data.RarityOrder[c.rarity]
				if c.zone == eggZone and ord >= 3 and ord <= 5 then
					table.insert(pool, {id = id, w = Data.Rarities[c.rarity].weight})
					total += Data.Rarities[c.rarity].weight
				end
			end
			local roll, pick = math.random() * total, pool[1] and pool[1].id
			for _, e in ipairs(pool) do
				roll -= e.w
				if roll <= 0 then
					pick = e.id
					break
				end
			end
			if pick then
				giveCreature(player, d, pick)
			end
		elseif r.id == "OvoReal" then
			local secret = math.random() < 0.25
			giveCreature(player, d, randomCreature(d, secret and 6 or 4, secret) or randomCreature(d, 4, false))
		end
		ctx.inventoryChanged(player)
	end)

	------------------------------------------------------------------
	-- Evolução: 3 criaturas iguais + Fragmentos Estelares = 1 evoluída
	------------------------------------------------------------------
	Evolve.OnServerEvent:Connect(function(player, id, mutation, evo)
		local d = sessions[player]
		evo = tonumber(evo) or 0
		if not d or type(id) ~= "string" or type(mutation) ~= "string" or evo >= Data.MaxEvo then
			return
		end
		local same = {}
		for i, item in ipairs(d.inventory) do
			if item.id == id and item.mutation == mutation and (item.evo or 0) == evo then
				table.insert(same, i)
			end
		end
		if #same < 3 then
			Notify:FireClient(player, "Você precisa de 3 criaturas iguais para evoluir.", "fail")
			return
		end
		local starCost = (Data.EvolveCost.Estrela or 1) * (evo + 1)
		if (d.items.Estrela or 0) < starCost then
			Notify:FireClient(player, string.format("Evoluir para %s precisa de %d ⭐ Fragmento Estelar (colete nos biomas).", string.rep("★", evo + 1), starCost), "fail")
			return
		end
		d.items.Estrela -= starCost
		-- usa as 3 de maior nível
		table.sort(same, function(a, b)
			return d.inventory[a].level > d.inventory[b].level
		end)
		local use = {same[1], same[2], same[3]}
		local best = d.inventory[use[1]]
		local maxPhase = 1
		for _, idx in ipairs(use) do
			maxPhase = math.max(maxPhase, d.inventory[idx].phase or 1)
		end
		table.sort(use, function(a, b)
			return a > b
		end)
		for _, idx in ipairs(use) do
			table.remove(d.inventory, idx)
		end
		local item = {id = id, mutation = mutation, level = best.level + 5, phase = maxPhase, evo = evo + 1, uid = HttpService:GenerateGUID(false)}
		table.insert(d.inventory, item)
		local name = ctx.displayName(id, mutation)
		Notify:FireClient(player, string.format("🌟 %s evoluiu para %s! Renda x2 e muito mais forte na Arena!", name, string.rep("★", item.evo)), "success")
		if item.evo >= 2 then
			Notify:FireAllClients(string.format("🌟 %s evoluiu um %s %s!", player.DisplayName, name, string.rep("★", item.evo)), "info")
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			ctx.CaptureFX:FireAllClients(root.Position, "Mythic", true)
		end
		ctx.addXP(player, 50)
		ctx.inventoryChanged(player)
	end)
end

return Farm
