-- Arena: batalha PvP de criaturas (3 contra 3, automática, com poderes únicos)
-- Fica no ServerScriptService. Iniciada pelo GameServer.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Data = require(ReplicatedStorage:WaitForChild("Data"))

local Arena = {}

local CENTER_XZ = Vector3.new(0, 0, 200) -- entre os caminhos do Deserto e do Igarapé
local PICK_TIME = 20
local TURN_TIME = 1.1
local MAX_TURNS = 90

local KIND_TEXT = {
	burn = "🔥 queimou", freeze = "❄️ congelou", heal = "💚 se curou", shield = "🛡️ ergueu um escudo",
	dodge = "💨 ficou esquivo", crit = "💥 deu um golpe CRÍTICO", drain = "🩸 sugou vida", stun = "😵 atordoou", multi = "⚡ atacou várias vezes",
}

function Arena.Init(ctx)
	local sessions, runtime, Notify = ctx.sessions, ctx.runtime, ctx.Notify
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
	local ArenaPick = remote("ArenaPick")
	local ArenaEvent = remote("ArenaEvent")

	------------------------------------------------------------------
	-- Construção da arena
	------------------------------------------------------------------
	local groundY = Data.GroundY(CENTER_XZ.X, CENTER_XZ.Z)
	local C = Vector3.new(CENTER_XZ.X, groundY, CENTER_XZ.Z)
	local folder = Instance.new("Folder")
	folder.Name = "Arena"
	folder.Parent = workspace

	local function part(size, cf, color, material, opts)
		opts = opts or {}
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Material = material
		p.CanCollide = opts.collide ~= false
		if opts.shape then
			p.Shape = opts.shape
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.Parent = folder
		return p
	end
	local function cyl(h, d, pos, color, material, opts)
		opts = opts or {}
		opts.shape = Enum.PartType.Cylinder
		return part(Vector3.new(h, d, d), CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), color, material, opts)
	end

	cyl(1.2, 70, C + Vector3.new(0, 0.6, 0), Color3.fromRGB(150, 140, 125), Enum.Material.Cobblestone)
	cyl(1.4, 50, C + Vector3.new(0, 0.75, 0), Color3.fromRGB(205, 195, 175), Enum.Material.Marble)
	cyl(1.5, 6, C + Vector3.new(0, 0.8, 0), Color3.fromRGB(255, 200, 60), Enum.Material.Neon, {collide = false})
	-- pilares com tochas
	for i = 0, 7 do
		local a = math.rad(i * 45 + 22.5)
		local pos = C + Vector3.new(math.cos(a) * 33, 0, math.sin(a) * 33)
		part(Vector3.new(3, 14, 3), CFrame.new(pos + Vector3.new(0, 7, 0)), Color3.fromRGB(190, 180, 160), Enum.Material.Marble)
		local top = part(Vector3.new(4, 1, 4), CFrame.new(pos + Vector3.new(0, 14.5, 0)), Color3.fromRGB(80, 70, 60), Enum.Material.Slate)
		local fire = Instance.new("Fire")
		fire.Size = 6
		fire.Heat = 10
		fire.Parent = top
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 160, 60)
		light.Range = 22
		light.Brightness = 2
		light.Parent = top
	end
	local sign = part(Vector3.new(1, 1, 1), CFrame.new(C + Vector3.new(0, 22, 0)), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, {collide = false})
	sign.Transparency = 1
	local signGui = ctx.makeLabel(sign, "⚔️ ARENA DE CRIATURAS\n<font size=\"18\">Pise numa plataforma para entrar • 3 contra 3</font>", UDim2.fromOffset(380, 80), 0, 250)
	local statusLabel = signGui.TextLabel

	-- plataformas de entrada (azul e vermelha)
	local spots = {
		{pad = C + Vector3.new(-30, 0, 0), stand = C + Vector3.new(-22, 3, 8), fighter = C + Vector3.new(-9, 1.5, 0), color = Color3.fromRGB(60, 140, 255), name = "Azul"},
		{pad = C + Vector3.new(30, 0, 0), stand = C + Vector3.new(22, 3, 8), fighter = C + Vector3.new(9, 1.5, 0), color = Color3.fromRGB(255, 70, 70), name = "Vermelho"},
	}

	------------------------------------------------------------------
	-- Fila
	------------------------------------------------------------------
	local queue = {}
	local busy = false
	local current = nil -- partida em andamento
	local tryStart -- forward

	local function inQueue(p)
		for i, q in ipairs(queue) do
			if q == p then
				return i
			end
		end
	end

	local function updateStatus()
		if busy and current then
			statusLabel.Text = string.format("⚔️ BATALHA: %s vs %s\n<font size=\"18\">Venha assistir!</font>", current.players[1].DisplayName, current.players[2].DisplayName)
		else
			statusLabel.Text = string.format("⚔️ ARENA DE CRIATURAS\n<font size=\"18\">Na fila: %d/2 • Pise numa plataforma • 3 contra 3</font>", #queue)
		end
	end

	for _, s in ipairs(spots) do
		local pad = cyl(1.6, 10, s.pad + Vector3.new(0, 0.9, 0), s.color, Enum.Material.Neon)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Entrar na batalha"
		prompt.ObjectText = "Arena 3 contra 3"
		prompt.HoldDuration = 0.4
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = pad
		prompt.Triggered:Connect(function(player)
			local d = sessions[player]
			if not d then
				return
			end
			if current and (current.players[1] == player or current.players[2] == player) then
				return
			end
			local i = inQueue(player)
			if i then
				table.remove(queue, i)
				Notify:FireClient(player, "Você saiu da fila da Arena.", "info")
			elseif #d.inventory == 0 then
				Notify:FireClient(player, "Você precisa de pelo menos 1 criatura para batalhar!", "fail")
			else
				table.insert(queue, player)
				Notify:FireClient(player, "⚔️ Você entrou na fila da Arena! Esperando um adversário...", "success")
			end
			updateStatus()
			tryStart()
		end)
	end

	------------------------------------------------------------------
	-- Escolha das 3 criaturas
	------------------------------------------------------------------
	local picks = {}

	local function optionsFor(player)
		local d = sessions[player]
		local list = {}
		for _, item in ipairs(d.inventory) do
			local st = Data.BattleStats(item)
			table.insert(list, {
				uid = item.uid, id = item.id, mutation = item.mutation, level = item.level,
				name = ctx.displayName(item.id, item.mutation), rarity = Data.Creatures[item.id].rarity,
				power = math.floor(st.power * 10), hp = st.hp, atk = st.atk, ability = st.ability.name, kind = st.ability.kind,
			})
		end
		table.sort(list, function(a, b)
			return a.power > b.power
		end)
		local top = {}
		for i = 1, math.min(15, #list) do
			top[i] = list[i]
		end
		return top
	end

	ArenaPick.OnServerEvent:Connect(function(player, uids)
		if type(uids) == "table" and picks[player] == false then
			picks[player] = uids
		end
	end)

	local function resolveTeam(player)
		local d = sessions[player]
		if not d then
			return nil
		end
		local chosen, used = {}, {}
		local wanted = (type(picks[player]) == "table") and picks[player] or {}
		for _, uid in ipairs(wanted) do
			for _, item in ipairs(d.inventory) do
				if item.uid == uid and not used[uid] and #chosen < 3 then
					used[uid] = true
					table.insert(chosen, item)
				end
			end
		end
		-- completa com as mais fortes se não escolheu 3
		if #chosen < 3 then
			local sorted = Data.PickTeam(d, #d.inventory)
			for _, item in ipairs(sorted) do
				if #chosen >= 3 then
					break
				end
				if not used[item.uid] then
					used[item.uid] = true
					table.insert(chosen, item)
				end
			end
		end
		return chosen
	end

	------------------------------------------------------------------
	-- Batalha
	------------------------------------------------------------------
	local function hpBar(model, size, name, abilityName, color)
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(200, 62)
		gui.StudsOffset = Vector3.new(0, size / 2 + 2.2, 0)
		gui.AlwaysOnTop = true
		gui.MaxDistance = 120
		gui.Parent = model
		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, 0, 0, 24)
		title.BackgroundTransparency = 1
		title.TextScaled = true
		title.RichText = true
		title.Font = Enum.Font.GothamBold
		title.TextColor3 = Color3.new(1, 1, 1)
		title.TextStrokeTransparency = 0
		title.Text = name
		title.Parent = gui
		local back = Instance.new("Frame")
		back.Size = UDim2.new(1, 0, 0, 14)
		back.Position = UDim2.fromOffset(0, 26)
		back.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
		back.Parent = gui
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(1, 1)
		fill.BackgroundColor3 = color
		fill.BorderSizePixel = 0
		fill.Parent = back
		local ab = title:Clone()
		ab.Size = UDim2.new(1, 0, 0, 18)
		ab.Position = UDim2.fromOffset(0, 42)
		ab.Font = Enum.Font.Gotham
		ab.Text = "✨ " .. abilityName
		ab.Parent = gui
		return fill, title
	end

	local function spawnFighter(f, side)
		local spot = spots[side]
		local other = spots[3 - side]
		local body, size = ctx.buildCreature(f.item.id, f.item.mutation, 1.3)
		local pos = Vector3.new(spot.fighter.X, C.Y + 1.5 + size / 2, spot.fighter.Z)
		body.CFrame = CFrame.lookAt(pos, Vector3.new(other.fighter.X, pos.Y, other.fighter.Z))
		body.Parent = folder
		f.model, f.size, f.home = body, size, body.CFrame
		f.fill, f.title = hpBar(body, size, string.format("%s • Nv %d", ctx.displayName(f.item.id, f.item.mutation), f.item.level), f.stats.ability.name, spot.color)
		ctx.CaptureFX:FireAllClients(pos, Data.Creatures[f.item.id].rarity, false)
	end

	local function refreshBar(f)
		if f.fill then
			local pct = math.clamp(f.hp / f.maxHp, 0, 1)
			TweenService:Create(f.fill, TweenInfo.new(0.3), {Size = UDim2.fromScale(pct, 1)}):Play()
		end
	end

	local function lunge(attacker, target)
		if not attacker.model or not target.model then
			return
		end
		local home = attacker.home
		local dir = (target.model.Position - home.Position) * Vector3.new(1, 0, 1)
		local forward = home + dir.Unit * math.min(6, dir.Magnitude * 0.45)
		local t1 = TweenService:Create(attacker.model, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {CFrame = forward})
		t1:Play()
		t1.Completed:Wait()
		if attacker.model then
			TweenService:Create(attacker.model, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {CFrame = home}):Play()
		end
	end

	local function log(match, text)
		for _, p in ipairs(match.players) do
			if p.Parent then
				ArenaEvent:FireClient(p, {type = "log", text = text})
			end
		end
	end

	local function makeTeam(items)
		local team = {}
		for _, item in ipairs(items) do
			local st = Data.BattleStats(item)
			table.insert(team, {item = item, stats = st, hp = st.hp, maxHp = st.hp, burn = 0, burnDmg = 0, stun = 0, shield = 0, dodge = 0})
		end
		return team
	end

	local function bestZoneMult(d)
		local best = 1
		for zoneId in pairs(d.zones) do
			best = math.max(best, Data.Zones[zoneId] and Data.Zones[zoneId].mult or 1)
		end
		return best
	end

	local function finish(match, winnerIdx, reason)
		local winner = match.players[winnerIdx]
		local loser = match.players[3 - winnerIdx]
		for _, team in ipairs(match.teams or {}) do
			for _, f in ipairs(team) do
				if f.model then
					f.model:Destroy()
				end
			end
		end
		local wd, ld = sessions[winner], sessions[loser]
		if wd then
			local coins = 300 * bestZoneMult(wd)
			wd.coins += coins
			wd.trophies = (wd.trophies or 0) + 1
			wd.arenaStreak = (wd.arenaStreak or 0) + 1
			if wd.arenaStreak >= 3 then
				coins += 200 * bestZoneMult(wd)
				wd.coins += 200 * bestZoneMult(wd)
			end
			ctx.addXP(winner, 80)
			ArenaEvent:FireClient(winner, {type = "end", win = true, text = string.format("🏆 VITÓRIA! +%s moedas • +1 troféu • sequência %d", Data.Format(coins), wd.arenaStreak)})
			ctx.inventoryChanged(winner)
		end
		if ld then
			local coins = 60 * bestZoneMult(ld)
			ld.coins += coins
			ld.arenaStreak = 0
			ctx.addXP(loser, 25)
			ArenaEvent:FireClient(loser, {type = "end", win = false, text = string.format("💀 Derrota... +%s moedas de consolação. Treine suas criaturas!", Data.Format(coins))})
			ctx.inventoryChanged(loser)
		end
		Notify:FireAllClients(string.format("⚔️ %s venceu %s na Arena!%s", winner.DisplayName, loser.DisplayName, reason and (" (" .. reason .. ")") or ""), "info")
		local root = winner.Character and winner.Character:FindFirstChild("HumanoidRootPart")
		if root then
			ctx.CaptureFX:FireAllClients(root.Position, "Legendary", true)
		end
		current = nil
		busy = false
		updateStatus()
		task.delay(2, tryStart)
	end

	local function attack(match, side)
		local atkTeam, defTeam = match.teams[side], match.teams[3 - side]
		local a, d = atkTeam[match.active[side]], defTeam[match.active[3 - side]]
		local aName = ctx.displayName(a.item.id, a.item.mutation)
		local dName = ctx.displayName(d.item.id, d.item.mutation)

		-- queimadura no começo do turno de quem ataca
		if a.burn > 0 then
			a.burn -= 1
			a.hp -= a.burnDmg
			refreshBar(a)
			log(match, string.format("🔥 %s sofre %d de queimadura", aName, a.burnDmg))
			if a.hp <= 0 then
				return "self"
			end
		end
		if a.stun > 0 then
			a.stun -= 1
			log(match, string.format("😵 %s está atordoado e perdeu a vez", aName))
			return nil
		end

		local ab = a.stats.ability
		local dmg = a.stats.atk * (0.85 + math.random() * 0.3)
		local special = math.random() < 0.3
		local text
		if special then
			local k = ab.kind
			if k == "crit" then
				dmg *= 2 + ab.power
			elseif k == "multi" then
				dmg *= 1.5 + ab.power
			elseif k == "burn" then
				d.burn, d.burnDmg = 3, math.floor(a.stats.atk * ab.power + 1)
			elseif k == "freeze" or k == "stun" then
				d.stun = 1
				if k == "freeze" then
					dmg *= 0.6
				end
			elseif k == "heal" then
				a.hp = math.min(a.maxHp, a.hp + math.floor(a.maxHp * ab.power))
				refreshBar(a)
			elseif k == "shield" then
				a.shield = 2
			elseif k == "dodge" then
				a.dodge = 2
			end
			text = string.format("✨ %s usou %s e %s!", aName, ab.name, KIND_TEXT[k] or "atacou")
			if a.model then
				ctx.CaptureFX:FireAllClients(a.model.Position, Data.Creatures[a.item.id].rarity, true)
			end
		end

		task.spawn(lunge, a, d)
		task.wait(0.2)

		-- defesa
		if d.dodge > 0 then
			d.dodge -= 1
			if math.random() < 0.5 then
				log(match, text or string.format("💨 %s desviou do ataque de %s!", dName, aName))
				if text then
					log(match, string.format("💨 %s desviou!", dName))
				end
				return nil
			end
		end
		if d.shield > 0 then
			d.shield -= 1
			dmg *= 0.5
		end
		dmg = math.floor(dmg)
		d.hp -= dmg
		if special and ab.kind == "drain" then
			a.hp = math.min(a.maxHp, a.hp + math.floor(dmg * (0.5 + ab.power)))
			refreshBar(a)
		end
		refreshBar(d)
		if d.model then
			ctx.CaptureFX:FireAllClients(d.model.Position, "Common", false)
		end
		log(match, text and (text .. string.format(" (%d de dano)", dmg)) or string.format("%s atacou %s: %d de dano", aName, dName, dmg))
		if d.hp <= 0 then
			return "other"
		end
		return nil
	end

	local function knockOut(match, side)
		local team = match.teams[side]
		local f = team[match.active[side]]
		log(match, string.format("💀 %s foi derrotado!", ctx.displayName(f.item.id, f.item.mutation)))
		if f.model then
			local m = f.model
			f.model = nil
			TweenService:Create(m, TweenInfo.new(0.4), {CFrame = m.CFrame * CFrame.new(0, -f.size, 0)}):Play()
			task.delay(0.45, function()
				m:Destroy()
			end)
		end
		match.active[side] += 1
		if match.active[side] > #team then
			return true
		end
		task.wait(0.6)
		spawnFighter(team[match.active[side]], side)
		return false
	end

	local function runMatch(match)
		-- escolha
		for _, p in ipairs(match.players) do
			picks[p] = false
			ArenaPick:FireClient(p, optionsFor(p), PICK_TIME)
		end
		local t0 = os.clock()
		while os.clock() - t0 < PICK_TIME do
			if type(picks[match.players[1]]) == "table" and type(picks[match.players[2]]) == "table" then
				break
			end
			if not match.players[1].Parent or not match.players[2].Parent then
				break
			end
			task.wait(0.25)
		end
		for i, p in ipairs(match.players) do
			if not p.Parent or not sessions[p] then
				picks[match.players[1]], picks[match.players[2]] = nil, nil
				if match.players[3 - i].Parent then
					finish(match, 3 - i, "adversário saiu")
				else
					current, busy = nil, false
					updateStatus()
				end
				return
			end
		end
		match.teams = {makeTeam(resolveTeam(match.players[1])), makeTeam(resolveTeam(match.players[2]))}
		picks[match.players[1]], picks[match.players[2]] = nil, nil
		match.active = {1, 1}

		-- posiciona os jogadores nas arquibancadas
		for i, p in ipairs(match.players) do
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if root then
				root.CFrame = CFrame.lookAt(spots[i].stand, C + Vector3.new(0, 3, 0))
			end
			ArenaEvent:FireClient(p, {type = "start", enemy = match.players[3 - i].DisplayName, side = spots[i].name})
		end
		spawnFighter(match.teams[1][1], 1)
		spawnFighter(match.teams[2][1], 2)
		task.wait(1.2)

		local side = math.random(1, 2)
		for turn = 1, MAX_TURNS do
			for i, p in ipairs(match.players) do
				if not p.Parent then
					finish(match, 3 - i, "adversário saiu")
					return
				end
			end
			local result = attack(match, side)
			if result == "other" then
				if knockOut(match, 3 - side) then
					finish(match, side)
					return
				end
			elseif result == "self" then
				if knockOut(match, side) then
					finish(match, 3 - side)
					return
				end
			end
			side = 3 - side
			task.wait(TURN_TIME)
		end
		-- tempo esgotado: vence quem tem mais vida no total
		local function total(team, start)
			local s = 0
			for i = start, #team do
				s += math.max(0, team[i].hp) / team[i].maxHp
			end
			return s
		end
		local a, b = total(match.teams[1], match.active[1]), total(match.teams[2], match.active[2])
		finish(match, (a >= b) and 1 or 2, "tempo esgotado")
	end

	tryStart = function()
		if busy then
			return
		end
		for i = #queue, 1, -1 do
			if not queue[i].Parent or not sessions[queue[i]] then
				table.remove(queue, i)
			end
		end
		if #queue < 2 then
			updateStatus()
			return
		end
		busy = true
		current = {players = {table.remove(queue, 1), table.remove(queue, 1)}}
		updateStatus()
		Notify:FireAllClients(string.format("⚔️ Batalha na Arena: %s vs %s! Venha assistir!", current.players[1].DisplayName, current.players[2].DisplayName), "info")
		task.spawn(runMatch, current)
	end

	Players.PlayerRemoving:Connect(function(p)
		local i = inQueue(p)
		if i then
			table.remove(queue, i)
			updateStatus()
		end
	end)

	-- troféus no placar
	task.spawn(function()
		while true do
			for p, d in pairs(sessions) do
				local ls = p:FindFirstChild("leaderstats")
				if ls then
					local t = ls:FindFirstChild("Troféus")
					if not t then
						t = Instance.new("IntValue")
						t.Name = "Troféus"
						t.Parent = ls
					end
					t.Value = d.trophies or 0
				end
			end
			task.wait(2)
		end
	end)

	updateStatus()
end

return Arena
