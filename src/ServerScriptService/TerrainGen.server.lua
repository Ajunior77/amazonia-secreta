-- TerrainGen: gera um mapa realista com Terreno do Roblox (montanhas, neve, lava, dunas, lagos)
-- Fica no ServerScriptService. Roda UMA VEZ pela Barra de Comandos do Studio:
--   require(game.ServerScriptService.TerrainGen).Run()
-- Depois é só salvar (Ctrl+S): o terreno fica gravado no jogo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Data = require(ReplicatedStorage:WaitForChild("Data"))

local TerrainGen = {}
local Terrain = workspace.Terrain
local M = Data.Map
local MAT = Enum.Material

local RES = 4                       -- tamanho do voxel
local CHUNK = 64                    -- colunas por bloco (64 * 4 = 256 studs)
local Y_MIN = -16                   -- fundo do terreno
local GROUND = 1                    -- altura do chão jogável (igual ao chão antigo)
local HALF = M.Width / 2 - 6        -- metade da faixa plana de cada bioma
local LENGTH = M.Phases * M.PhaseLength
local RADIUS = M.Start + LENGTH + 140

-- personalidade de cada bioma
local BIOME = {
	GrassZone   = {amp = 85,  seed = 11, ridge = 0.6},
	IceZone     = {amp = 160, seed = 22, ridge = 0.8},
	FireZone    = {amp = 130, seed = 33, ridge = 0.9},
	DesertZone  = {amp = 55,  seed = 44, ridge = 0.3, terrace = 16},
	SwampZone   = {amp = 30,  seed = 55, ridge = 0.2},
	CrystalZone = {amp = 115, seed = 66, ridge = 1.0, spiky = true},
}

------------------------------------------------------------------
-- Ruído
------------------------------------------------------------------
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
-- Zonas ordenadas por ângulo
------------------------------------------------------------------
local zones = {}
for id, z in pairs(Data.Zones) do
	if z.far then
		continue -- o Pantanal tem gerador próprio (PantanalGen)
	end
	local d, right = Data.ZoneDir(id)
	table.insert(zones, {id = id, angle = z.angle, d = d, right = right, b = BIOME[id]})
end

local function angDiff(a, b)
	local d = math.abs(a - b) % 360
	return d > 180 and 360 - d or d
end

local function nearestZones(x, z)
	local ang = math.deg(math.atan2(z, x)) % 360
	local z1, z2, d1, d2 = nil, nil, math.huge, math.huge
	for _, zone in ipairs(zones) do
		local d = angDiff(ang, zone.angle)
		if d < d1 then
			z2, d2 = z1, d1
			z1, d1 = zone, d
		elseif d < d2 then
			z2, d2 = zone, d
		end
	end
	return z1, z2, d1, d2
end

------------------------------------------------------------------
-- Altura de cada ponto do mapa
-- retorna: altura, zona, está na área jogável?, nível da água (ou nil)
------------------------------------------------------------------
local function sample(x, z)
	local r = math.sqrt(x * x + z * z)
	if r > RADIUS then
		return nil
	end
	local z1, z2, d1, d2 = nearestZones(x, z)
	local p = Vector3.new(x, 0, z)
	local along = p:Dot(z1.d) - M.Start
	local across = p:Dot(z1.right)

	-- centro (bases, pedestais, ranking): plano
	if along < -8 then
		local onPath = math.abs(across) < 7 and r > 45
		return GROUND, z1, true, nil, onPath and "path" or true
	end

	-- distância até a borda da faixa jogável
	local e = math.max(math.abs(across) - HALF, along - LENGTH - 6)
	local hubMask = smooth(-8, 40, along)

	-- mistura a altura das montanhas entre biomas vizinhos
	local w = 0.5 + 0.5 * smooth(0, 18, d2 - d1)
	local amp = z1.b.amp * w + z2.b.amp * (1 - w)
	local ridgeK = z1.b.ridge * w + z2.b.ridge * (1 - w)

	if e <= 0 then
		-- dentro do bioma: plano, com rio/lagos em alguns biomas
		local water = nil
		-- relevo suave dentro do bioma (some perto da entrada e das bordas)
		local hillMask = smooth(20, 60, along) * (1 - smooth(HALF - 30, HALF, math.abs(across)))
		local hillAmp = (z1.id == "SwampZone") and 1.5 or (z1.id == "DesertZone" and 6 or 4)
		local h = GROUND + hillMask * hillAmp * (fbm(x / 90, z / 90, z1.b.seed + 7, 3) + 0.25)
		if z1.id == "GrassZone" then
			local riverCenter = 225 + math.sin(across / 28) * 10
			if math.abs(along - riverCenter) < 7 then
				h, water = -3, GROUND - 0.4
			end
		elseif z1.id == "SwampZone" and math.abs(across) > HALF - 34 then
			if fbm(x / 60, z / 60, 55, 2) > 0.12 then
				h, water = -2.5, GROUND - 0.4
			end
		elseif z1.id == "IceZone" and math.abs(across) > HALF - 30 then
			if fbm(x / 70, z / 70, 22, 2) > 0.2 then
				h = GROUND -- lago congelado (material gelo)
				return h, z1, true, nil, false, true
			end
		end
		return h, z1, true, water
	end

	-- montanhas fora da faixa
	local ramp = smooth(0, 80, e) * (1 + e / 450)
	local base = fbm(x / 260, z / 260, z1.b.seed, 3) * 0.5 + 0.5
	local ridge = 1 - math.abs(fbm(x / 140, z / 140, z1.b.seed + 3, 4) * 2)
	if z1.b.spiky then
		ridge = ridge ^ 2.2
	end
	local shape = (base * (1 - ridgeK) + ridge * ridgeK) * 0.8 + 0.2
	local bumps = fbm(x / 30, z / 30, 99, 2) * 4
	local h = GROUND + hubMask * ramp * amp * shape + bumps * smooth(0, 20, e)
	if z1.b.terrace and h > 8 then
		local t = z1.b.terrace
		local stepH = math.floor(h / t) * t
		h = stepH + (h - stepH) ^ 3 / (t * t) -- mesas com degraus
	end
	return math.min(h, 230), z1, false, nil
end

------------------------------------------------------------------
-- Material da superfície
------------------------------------------------------------------
local function surfaceMat(zone, h, slope, x, z, playable, hub, frozen)
	local n = math.noise(x / 45, z / 45, 7.7)
	if hub == "path" then
		return MAT.Cobblestone
	elseif hub then
		return n > 0.3 and MAT.LeafyGrass or MAT.Grass
	end
	local id = zone.id
	if frozen then
		return MAT.Ice
	end
	if id == "GrassZone" then
		if playable then
			return (n > 0.28 and MAT.LeafyGrass) or (n < -0.32 and MAT.Ground) or MAT.Grass
		end
		if h > 100 then return MAT.Snow end
		if slope > 0.9 or (h > 55 and slope > 0.45) then return MAT.Rock end
		return n > 0.2 and MAT.LeafyGrass or MAT.Grass
	elseif id == "IceZone" then
		if playable then
			return n > 0.3 and MAT.Glacier or MAT.Snow
		end
		if slope > 1.1 then return MAT.Slate end
		if h > 90 and n > 0 then return MAT.Glacier end
		return MAT.Snow
	elseif id == "FireZone" then
		if playable then
			return (n > 0.25 and MAT.CrackedLava) or (n < -0.3 and MAT.Rock) or MAT.Basalt
		end
		if h > 95 then return MAT.CrackedLava end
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
		if h > 80 then return MAT.Glacier end
		if slope > 0.8 then return MAT.Basalt end
		return MAT.Slate
	end
	return MAT.Grass
end

------------------------------------------------------------------
-- Gera um bloco de 256 x 256 studs
------------------------------------------------------------------
local function buildChunk(x0, z0)
	local heights, info = {}, {}
	local maxTop = Y_MIN
	-- alturas com 1 coluna de borda (para calcular a inclinação)
	for i = 0, CHUNK + 1 do
		heights[i], info[i] = {}, {}
		for k = 0, CHUNK + 1 do
			local x = x0 + (i - 0.5) * RES
			local z = z0 + (k - 0.5) * RES
			local h, zone, playable, water, hub, frozen = sample(x, z)
			heights[i][k] = h
			if i >= 1 and i <= CHUNK and k >= 1 and k <= CHUNK and h then
				info[i][k] = {zone, playable, water, hub, frozen}
				maxTop = math.max(maxTop, h, water or Y_MIN)
			end
		end
	end
	if maxTop <= Y_MIN then
		return false
	end

	local ny = math.ceil((maxTop - Y_MIN) / RES) + 1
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
			local h = heights[i][k]
			local inf = info[i][k]
			if h and inf then
				local function hh(a, b)
					return heights[a][b] or h
				end
				local slope = math.max(math.abs(hh(i + 1, k) - hh(i - 1, k)), math.abs(hh(i, k + 1) - hh(i, k - 1))) / (2 * RES)
				local x = x0 + (i - 0.5) * RES
				local z = z0 + (k - 0.5) * RES
				local top = surfaceMat(inf[1], h, slope, x, z, inf[2], inf[4], inf[5])
				local water = inf[3]
				for j = 1, ny do
					local bottom = Y_MIN + (j - 1) * RES
					local fill = math.clamp((h - bottom) / RES, 0, 1)
					if fill > 0 then
						occ[i][j][k] = fill
						mats[i][j][k] = (h - bottom <= RES * 2) and top or MAT.Rock
					elseif water and bottom < water then
						occ[i][j][k] = 1
						mats[i][j][k] = MAT.Water
					end
				end
			end
		end
	end

	local region = Region3.new(Vector3.new(x0, Y_MIN, z0), Vector3.new(x0 + CHUNK * RES, Y_MIN + ny * RES, z0 + CHUNK * RES))
	Terrain:WriteVoxels(region, RES, mats, occ)
	return true
end

------------------------------------------------------------------
-- Iluminação realista
------------------------------------------------------------------
function TerrainGen.Lighting()
	pcall(function()
		Lighting.Technology = Enum.Technology.Future
	end)
	Lighting.Brightness = 2.6
	Lighting.ClockTime = 14.5
	Lighting.GeographicLatitude = 30
	Lighting.Ambient = Color3.fromRGB(70, 70, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(135, 135, 145)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 1
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.2

	local function get(class, name, parent)
		local o = parent:FindFirstChild(name) or Instance.new(class)
		o.Name = name
		o.Parent = parent
		return o
	end
	local atm = get("Atmosphere", "Atmosphere", Lighting)
	atm.Density = 0.32
	atm.Offset = 0.25
	atm.Color = Color3.fromRGB(199, 210, 225)
	atm.Decay = Color3.fromRGB(106, 112, 125)
	atm.Glare = 0.4
	atm.Haze = 1.6

	get("Sky", "Sky", Lighting).SunAngularSize = 14

	local bloom = get("BloomEffect", "Bloom", Lighting)
	bloom.Intensity = 0.6
	bloom.Size = 28
	bloom.Threshold = 1.4

	local rays = get("SunRaysEffect", "SunRays", Lighting)
	rays.Intensity = 0.06
	rays.Spread = 0.8

	local cc = get("ColorCorrectionEffect", "ColorCorrection", Lighting)
	cc.Brightness = 0.02
	cc.Contrast = 0.12
	cc.Saturation = 0.18

	local clouds = get("Clouds", "Clouds", Terrain)
	clouds.Cover = 0.55
	clouds.Density = 0.6

	Terrain.WaterColor = Color3.fromRGB(40, 120, 150)
	Terrain.WaterTransparency = 0.6
	Terrain.WaterReflectance = 0.6
	Terrain.WaterWaveSize = 0.12
	pcall(function()
		Terrain.Decoration = true -- grama 3D animada
	end)
	-- cores dos materiais mais naturais
	Terrain:SetMaterialColor(MAT.Grass, Color3.fromRGB(96, 140, 62))
	Terrain:SetMaterialColor(MAT.LeafyGrass, Color3.fromRGB(80, 120, 50))
	Terrain:SetMaterialColor(MAT.Rock, Color3.fromRGB(110, 110, 115))
	Terrain:SetMaterialColor(MAT.Snow, Color3.fromRGB(240, 245, 250))
	Terrain:SetMaterialColor(MAT.Sand, Color3.fromRGB(220, 195, 140))
	Terrain:SetMaterialColor(MAT.Mud, Color3.fromRGB(70, 60, 45))
	Terrain:SetMaterialColor(MAT.Slate, Color3.fromRGB(70, 60, 95))
end

------------------------------------------------------------------
-- Rodar tudo
------------------------------------------------------------------
function TerrainGen.Run()
	local t0 = os.clock()
	print("[TerrainGen] Limpando terreno antigo...")
	Terrain:Clear()
	local span = CHUNK * RES
	local startC = -math.ceil(RADIUS / span) * span
	local total, done = 0, 0
	for x0 = startC, -startC - 1, span do
		for z0 = startC, -startC - 1, span do
			total += 1
		end
	end
	for x0 = startC, -startC - 1, span do
		for z0 = startC, -startC - 1, span do
			buildChunk(x0, z0)
			done += 1
			if done % 5 == 0 then
				print(string.format("[TerrainGen] %d/%d blocos (%d%%)", done, total, math.floor(done / total * 100)))
			end
			task.wait()
		end
	end
	TerrainGen.Lighting()
	Terrain:SetAttribute("Gerado", true)
	print(string.format("[TerrainGen] PRONTO em %.0fs! Salve o jogo (Ctrl+S).", os.clock() - t0))
end

return TerrainGen
