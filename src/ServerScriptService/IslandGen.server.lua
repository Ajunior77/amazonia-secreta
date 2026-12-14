-- IslandGen: gera o mapa em ILHAS FLUTUANTES (estilo lobby + portais)
--   • Ilha do centro (bases, arena, oficina, caldeirão e os portais)
--   • Uma ilha grande para cada bioma, longe, flutuando no céu
-- Fica no ServerScriptService (ModuleScript). Roda UMA VEZ pela Barra de Comandos:
--   require(game.ServerScriptService.IslandGen:Clone()).Run()
-- ATENÇÃO: apaga o terreno antigo (Terrain:Clear) e gera tudo de novo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
-- cópia do Data: a Barra de Comandos guarda módulos antigos na memória
local Data = require(ReplicatedStorage:WaitForChild("Data"):Clone())

local IslandGen = {}
local Terrain = workspace.Terrain
local M = Data.Map
local MAT = Enum.Material

local RES = 4
local CHUNK = 64
local Y_MIN = -100
local Y_MAX = 240
local GROUND = 1
local HALF = M.Width / 2 - 6
local LENGTH = M.Phases * M.PhaseLength
local PLAZA_BACK = 70
local PLAZA_HALF = 50
local HUB_R = 330 -- raio da ilha do centro

-- personalidade de cada ilha
local BIOME = {
	GrassZone    = {amp = 60,  seed = 11, ridge = 0.6},
	IceZone      = {amp = 95,  seed = 22, ridge = 0.8},
	FireZone     = {amp = 85,  seed = 33, ridge = 0.9},
	DesertZone   = {amp = 45,  seed = 44, ridge = 0.3, terrace = 14},
	SwampZone    = {amp = 30,  seed = 55, ridge = 0.2},
	CrystalZone  = {amp = 80,  seed = 66, ridge = 1.0, spiky = true},
	PantanalZone = {amp = 35,  seed = 77, ridge = 0.3},
	SkyZone      = {amp = 40,  seed = 88, ridge = 0.4},
}

local function fbm(x, z, seed, octaves)
	local total, amp, freq, norm = 0, 1, 1, 0
	for i = 1, octaves do
		total += math.noise(x * freq, z * freq, seed + i * 17.31) * amp
		norm += amp
		amp *= 0.5
		freq *= 2
	end
	return total / norm
end

local function smooth(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

------------------------------------------------------------------
-- Material da superfície (dentro = área jogável)
------------------------------------------------------------------
local function surfaceMat(id, h, slope, x, z, playable, frozen)
	local n = math.noise(x / 45, z / 45, 7.7)
	if frozen then
		return MAT.Ice
	end
	if id == "HubPath" then
		return MAT.Cobblestone
	elseif id == "Hub" then
		return n > 0.3 and MAT.LeafyGrass or MAT.Grass
	elseif id == "GrassZone" then
		if playable then
			return (n > 0.28 and MAT.LeafyGrass) or (n < -0.32 and MAT.Ground) or MAT.Grass
		end
		if slope > 0.9 or h > 45 then return MAT.Rock end
		return n > 0.2 and MAT.LeafyGrass or MAT.Grass
	elseif id == "IceZone" then
		if playable then
			return n > 0.3 and MAT.Glacier or MAT.Snow
		end
		if slope > 1.1 then return MAT.Slate end
		if h > 70 and n > 0 then return MAT.Glacier end
		return MAT.Snow
	elseif id == "FireZone" then
		if playable then
			return (n > 0.25 and MAT.CrackedLava) or (n < -0.3 and MAT.Rock) or MAT.Basalt
		end
		if h > 70 then return MAT.CrackedLava end
		if slope > 0.8 then return MAT.Basalt end
		return n > 0.15 and MAT.Rock or MAT.Basalt
	elseif id == "DesertZone" then
		if playable then
			return n > 0.35 and MAT.Sandstone or MAT.Sand
		end
		if slope > 0.55 then return MAT.Sandstone end
		return MAT.Sand
	elseif id == "SwampZone" then
		if playable then
			return (n > 0.15 and MAT.LeafyGrass) or (n < -0.35 and MAT.Grass) or MAT.Mud
		end
		if slope > 0.8 then return MAT.Rock end
		return n > 0 and MAT.LeafyGrass or MAT.Mud
	elseif id == "CrystalZone" then
		if playable then
			return n > 0.3 and MAT.Salt or MAT.Slate
		end
		if h > 60 then return MAT.Glacier end
		if slope > 0.8 then return MAT.Basalt end
		return MAT.Slate
	elseif id == "SkyZone" then
		-- chão de nuvem branquinha
		if playable then
			return n > 0.35 and MAT.Salt or MAT.Snow
		end
		return n > 0.2 and MAT.Salt or MAT.Snow
	elseif id == "PantanalZone" then
		if playable then
			return (n > 0.25 and MAT.LeafyGrass) or (n < -0.35 and MAT.Mud) or MAT.Grass
		end
		if slope > 0.9 then return MAT.Rock end
		return n > 0.2 and MAT.LeafyGrass or MAT.Grass
	end
	return MAT.Grass
end

------------------------------------------------------------------
-- Ilha de um bioma
-- retorna: topo, fundo (parte de baixo da ilha), material?, água, jogável, congelado
------------------------------------------------------------------
local ISLANDS = {}
for id, z in pairs(Data.Zones) do
	if z.far then
		local d, right = Data.ZoneDir(id)
		table.insert(ISLANDS, {id = id, d = d, right = right, start = Data.ZoneStart(id), b = BIOME[id] or BIOME.GrassZone})
	end
end

local LAND = 95 -- quanto de terra (morros) passa da área jogável

local function sampleIsland(isl, x, z)
	local p = Vector3.new(x, 0, z)
	local along = p:Dot(isl.d) - isl.start
	local across = p:Dot(isl.right)
	if along < -PLAZA_BACK - LAND - 40 or along > LENGTH + LAND + 40 or math.abs(across) > HALF + LAND + 40 then
		return nil
	end
	local b = isl.b
	local e
	if along >= -8 then
		e = math.max(math.abs(across) - HALF, along - LENGTH - 6)
	else
		e = math.max(math.abs(across) - PLAZA_HALF, -PLAZA_BACK - along)
	end
	-- borda irregular da ilha
	local limit = LAND + fbm(x / 70, z / 70, b.seed + 50, 2) * 30
	if e > limit then
		return nil
	end
	local inside = limit - e -- distância até a beirada
	local bottom = GROUND - 8 - math.min(85, inside * 0.55) - fbm(x / 40, z / 40, b.seed + 60, 2) * 10

	if e <= 0 then
		if along < 6 then
			return GROUND, bottom, true, nil, false
		end
		local water, frozen = nil, false
		local hillMask = smooth(20, 60, along) * (1 - smooth(HALF - 30, HALF, math.abs(across)))
		local hillAmp = (isl.id == "SwampZone" or isl.id == "PantanalZone") and 1.5 or (isl.id == "DesertZone" and 6 or 4)
		local h = GROUND + hillMask * hillAmp * (fbm(x / 90, z / 90, b.seed + 7, 3) + 0.25)
		if isl.id == "GrassZone" then
			local riverCenter = 280 + math.sin(across / 28) * 10
			if math.abs(along - riverCenter) < 7 then
				h, water = -3, GROUND - 0.4
			end
		elseif isl.id == "SwampZone" and math.abs(across) > HALF - 40 then
			if fbm(x / 60, z / 60, 55, 2) > 0.12 then
				h, water = -2.5, GROUND - 0.4
			end
		elseif isl.id == "PantanalZone" and along > 25 then
			local w = fbm(x / 65, z / 65, 77, 2)
			if (math.abs(across) > HALF - 40 and w > 0.1) or w > 0.42 then
				h, water = -2.5, GROUND - 0.4
			end
		elseif isl.id == "IceZone" and math.abs(across) > HALF - 34 then
			if fbm(x / 70, z / 70, 22, 2) > 0.2 then
				h, frozen = GROUND, true
			end
		end
		return h, bottom, true, water, frozen
	end

	-- morros em volta (sobem e terminam num penhasco na beirada)
	local base = fbm(x / 220, z / 220, b.seed, 3) * 0.5 + 0.5
	local ridge = 1 - math.abs(fbm(x / 120, z / 120, b.seed + 3, 4) * 2)
	if b.spiky then
		ridge = ridge ^ 2.2
	end
	local shape = (base * (1 - b.ridge) + ridge * b.ridge) * 0.8 + 0.2
	local h = GROUND + smooth(0, 55, e) * b.amp * shape + fbm(x / 30, z / 30, 99, 2) * 3 * smooth(0, 20, e)
	if b.terrace and h > 8 then
		local t = b.terrace
		local stepH = math.floor(h / t) * t
		h = stepH + (h - stepH) ^ 3 / (t * t)
	end
	h = h * (0.55 + 0.45 * smooth(0, 25, inside)) -- abaixa um pouco perto do penhasco
	return math.min(h, Y_MAX - 10), bottom, false, nil, false
end

-- ilha do centro: um disco plano com beirada irregular
local function sampleHub(x, z)
	local r = math.sqrt(x * x + z * z)
	local limit = HUB_R + fbm(x / 60, z / 60, 5, 2) * 18
	if r > limit + 2 then
		return nil
	end
	local inside = limit - r
	local bottom = GROUND - 8 - math.min(110, inside * 0.7) - fbm(x / 40, z / 40, 6, 2) * 10
	return GROUND, bottom, true, nil, false
end

local HUB_PATHS = {}
for id, z in pairs(Data.Zones) do
	local a = math.rad(z.angle)
	table.insert(HUB_PATHS, Vector3.new(math.cos(a), 0, math.sin(a)))
end

local function sample(x, z)
	local h, bottom, playable, water, frozen = sampleHub(x, z)
	if h then
		-- caminhos de pedra do centro até cada portal
		local p = Vector3.new(x, 0, z)
		for _, dir in ipairs(HUB_PATHS) do
			local along = p:Dot(dir)
			if along > 45 and along < 232 and (p - dir * along).Magnitude < 7 then
				return h, bottom, playable, water, frozen, "HubPath"
			end
		end
		return h, bottom, playable, water, frozen, "Hub"
	end
	for _, isl in ipairs(ISLANDS) do
		h, bottom, playable, water, frozen = sampleIsland(isl, x, z)
		if h then
			return h, bottom, playable, water, frozen, isl.id
		end
	end
	return nil
end

------------------------------------------------------------------
-- Gera um bloco de 256 x 256 studs
------------------------------------------------------------------
local function buildChunk(x0, z0)
	local cols, any = {}, false
	for i = 0, CHUNK + 1 do
		cols[i] = {}
		for k = 0, CHUNK + 1 do
			local h, bottom, playable, water, frozen, id = sample(x0 + (i - 0.5) * RES, z0 + (k - 0.5) * RES)
			if h then
				cols[i][k] = {h, bottom, playable, water, frozen, id}
				if i >= 1 and i <= CHUNK and k >= 1 and k <= CHUNK then
					any = true
				end
			end
		end
	end
	if not any then
		return false
	end
	-- só as camadas que têm ilha (mais rápido)
	local lo, hi = math.huge, -math.huge
	for i = 1, CHUNK do
		for k = 1, CHUNK do
			local c = cols[i][k]
			if c then
				lo = math.min(lo, c[2])
				hi = math.max(hi, c[1], c[4] or -math.huge)
			end
		end
	end
	local yBase = math.max(Y_MIN, math.floor(lo / RES) * RES - RES)
	local ny = math.ceil((math.min(Y_MAX, hi + RES) - yBase) / RES)
	local mats, occ = {}, {}
	for i = 1, CHUNK do
		mats[i], occ[i] = {}, {}
		for j = 1, ny do
			mats[i][j], occ[i][j] = {}, {}
			for k = 1, CHUNK do
				mats[i][j][k] = MAT.Air
				occ[i][j][k] = 0
			end
		end
		for k = 1, CHUNK do
			local c = cols[i][k]
			if c then
				local h, bottom, playable, water, frozen, id = c[1], c[2], c[3], c[4], c[5], c[6]
				local function hh(a, b2)
					local o = cols[a] and cols[a][b2]
					return o and o[1] or h
				end
				local slope = math.max(math.abs(hh(i + 1, k) - hh(i - 1, k)), math.abs(hh(i, k + 1) - hh(i, k - 1))) / (2 * RES)
				local x, z = x0 + (i - 0.5) * RES, z0 + (k - 0.5) * RES
				local top = surfaceMat(id, h, slope, x, z, playable, frozen)
				-- ilha da beirada? (vizinho vazio) -> pedra
				local edge = not (cols[i - 1][k] and cols[i + 1][k] and cols[i][k - 1] and cols[i][k + 1])
				for j = 1, ny do
					local y0 = yBase + (j - 1) * RES
					local y1 = y0 + RES
					local fill = math.clamp((h - y0) / RES, 0, 1) - math.clamp((bottom - y0) / RES, 0, 1)
					if fill > 0 then
						occ[i][j][k] = fill
						if h - y0 <= RES * 2 and not edge then
							mats[i][j][k] = top
						elseif id == "SkyZone" then
							mats[i][j][k] = MAT.Snow -- a ilha das nuvens é nuvem até embaixo
						elseif y1 > GROUND - 10 then
							mats[i][j][k] = (id == "DesertZone") and MAT.Sandstone or MAT.Ground
						else
							mats[i][j][k] = MAT.Rock
						end
					elseif water and y0 < water and y0 >= h - RES then
						occ[i][j][k] = 1
						mats[i][j][k] = MAT.Water
					end
				end
			end
		end
	end
	local region = Region3.new(Vector3.new(x0, yBase, z0), Vector3.new(x0 + CHUNK * RES, yBase + ny * RES, z0 + CHUNK * RES))
	Terrain:WriteVoxels(region, RES, mats, occ)
	return true
end

local function boxOf(points, minX, maxX, minZ, maxZ)
	for _, c in ipairs(points) do
		minX, maxX = math.min(minX, c.X), math.max(maxX, c.X)
		minZ, maxZ = math.min(minZ, c.Z), math.max(maxZ, c.Z)
	end
	return minX, maxX, minZ, maxZ
end

function IslandGen.Run()
	local t0 = os.clock()
	-- lista dos blocos que encostam em alguma ilha
	local span = CHUNK * RES
	local todo, seen = {}, {}
	local function addBox(minX, maxX, minZ, maxZ)
		for x0 = math.floor(minX / span) * span, maxX, span do
			for z0 = math.floor(minZ / span) * span, maxZ, span do
				local key = x0 .. "," .. z0
				if not seen[key] then
					seen[key] = true
					table.insert(todo, {x0, z0})
				end
			end
		end
	end
	local R = HUB_R + 30
	addBox(-R, R, -R, R)
	for _, isl in ipairs(ISLANDS) do
		local pts = {}
		for _, a in ipairs({-PLAZA_BACK - LAND - 40, LENGTH + LAND + 40}) do
			for _, c in ipairs({-(HALF + LAND + 40), HALF + LAND + 40}) do
				table.insert(pts, isl.d * (isl.start + a) + isl.right * c)
			end
		end
		addBox(boxOf(pts, math.huge, -math.huge, math.huge, -math.huge))
	end

	print(string.format("[IslandGen] Apagando o terreno antigo e gerando %d blocos (%d ilhas + centro)...", #todo, #ISLANDS))
	Terrain:Clear()
	for n, c in ipairs(todo) do
		buildChunk(c[1], c[2])
		if n % 10 == 0 then
			print(string.format("[IslandGen] %d/%d (%d%%)", n, #todo, math.floor(n / #todo * 100)))
		end
		task.wait()
	end
	Terrain:SetAttribute("Gerado", true)
	Terrain:SetAttribute("PantanalGerado", true)
	Terrain:SetAttribute("Ilhas", true)
	print(string.format("[IslandGen] PRONTO em %.0fs! Dê Play para testar e depois publique.", os.clock() - t0))
end

return IslandGen
