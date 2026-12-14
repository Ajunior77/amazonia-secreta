-- World: zonas (biomas), caminhos e decoração do mapa
-- Fica no ServerScriptService. Usado pelo GameServer.
local World = {}

-- aparência de cada bioma (a posição vem de Data.Zones / Data.Map)
World.Layout = {
	GrassZone   = {color = Color3.fromRGB(90, 170, 70),   deep = Color3.fromRGB(40, 100, 40),  material = Enum.Material.Grass,  icon = "🌿", decor = "forest",  seed = 11},
	IceZone     = {color = Color3.fromRGB(225, 242, 255), deep = Color3.fromRGB(150, 195, 235), material = Enum.Material.Snow,  icon = "❄️", decor = "ice",     seed = 22},
	FireZone    = {color = Color3.fromRGB(95, 40, 28),    deep = Color3.fromRGB(45, 15, 12),   material = Enum.Material.Basalt, icon = "🔥", decor = "volcano", seed = 33},
	DesertZone  = {color = Color3.fromRGB(235, 205, 140), deep = Color3.fromRGB(200, 140, 80), material = Enum.Material.Sand,   icon = "🏜️", decor = "desert",  seed = 44},
	SwampZone   = {color = Color3.fromRGB(70, 115, 60),   deep = Color3.fromRGB(30, 60, 40),   material = Enum.Material.Mud,    icon = "🌊", decor = "igarape", seed = 55},
	CrystalZone = {color = Color3.fromRGB(55, 40, 90),    deep = Color3.fromRGB(20, 10, 40),   material = Enum.Material.Slate,  icon = "💎", decor = "crystal", seed = 66},
	PantanalZone = {color = Color3.fromRGB(125, 170, 70), deep = Color3.fromRGB(75, 115, 45),  material = Enum.Material.Grass,  icon = "🌾", decor = "pantanal", seed = 77},
	SkyZone = {color = Color3.fromRGB(235, 240, 255), deep = Color3.fromRGB(200, 215, 245), material = Enum.Material.Snow, icon = "☁️", decor = "ceu", seed = 88},
}

------------------------------------------------------------------
-- Peças
------------------------------------------------------------------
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
	p.CastShadow = opts.shadow ~= false
	if opts.shape then
		p.Shape = opts.shape
	end
	if opts.transp then
		p.Transparency = opts.transp
	end
	if opts.oval then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	end
	p.Parent = parent
	return p
end

-- cilindro em pé
local function cyl(parent, height, dia, pos, color, material, opts)
	opts = opts or {}
	opts.shape = Enum.PartType.Cylinder
	local rot = opts.rot or CFrame.new()
	return part(parent, Vector3.new(height, dia, dia), CFrame.new(pos) * rot * CFrame.Angles(0, 0, math.rad(90)), color, material, opts)
end

local function oval(parent, size, pos, color, material, opts)
	opts = opts or {}
	opts.oval = true
	return part(parent, size, CFrame.new(pos) * (opts.rot or CFrame.new()), color, material, opts)
end

local function light(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness or 1
	l.Parent = p
end

local function emitter(p, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = p
	return e
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local GROUND = 1 -- altura do chão das zonas

------------------------------------------------------------------
-- Objetos de cada bioma (pos = ponto no chão)
------------------------------------------------------------------
local Deco = {}

function Deco.tree(f, pos, s, rng)
	local h = 8 * s
	cyl(f, h, 1.6 * s, pos + Vector3.new(0, h / 2, 0), rgb(110, 75, 45), Enum.Material.Wood)
	local leaf = (rng:NextNumber() < 0.5) and rgb(60, 150, 50) or rgb(80, 175, 60)
	oval(f, Vector3.new(7, 6, 7) * s, pos + Vector3.new(0, h + 1.5 * s, 0), leaf, Enum.Material.Grass)
	oval(f, Vector3.new(5, 4.5, 5) * s, pos + Vector3.new(2.2 * s, h, 0.5 * s), leaf, Enum.Material.Grass)
	oval(f, Vector3.new(5, 4.5, 5) * s, pos + Vector3.new(-2 * s, h + 0.3 * s, -0.8 * s), leaf, Enum.Material.Grass)
	if rng:NextNumber() < 0.4 then
		for i = 1, 3 do
			oval(f, Vector3.new(0.7, 0.7, 0.7) * s, pos + Vector3.new(rng:NextNumber(-2.5, 2.5) * s, h + rng:NextNumber(-1, 1.5) * s, -3 * s), rgb(230, 50, 50), nil, {collide = false})
		end
	end
end

function Deco.bush(f, pos, s)
	oval(f, Vector3.new(4, 2.5, 3.5) * s, pos + Vector3.new(0, 1 * s, 0), rgb(50, 130, 45), Enum.Material.Grass, {collide = false})
	oval(f, Vector3.new(3, 2.2, 3) * s, pos + Vector3.new(1.5 * s, 1 * s, 0.8 * s), rgb(65, 150, 55), Enum.Material.Grass, {collide = false})
end

function Deco.flowers(f, pos, s, rng)
	local colors = {rgb(255, 90, 120), rgb(255, 220, 60), rgb(180, 100, 255), rgb(255, 255, 255)}
	for i = 1, 4 do
		local p = pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))
		cyl(f, 0.8, 0.12, p + Vector3.new(0, 0.4, 0), rgb(60, 140, 50), nil, {collide = false, shadow = false})
		oval(f, Vector3.new(0.6, 0.4, 0.6), p + Vector3.new(0, 0.9, 0), colors[rng:NextInteger(1, #colors)], Enum.Material.Neon, {collide = false, shadow = false})
	end
end

function Deco.rock(f, pos, s, rng, color)
	oval(f, Vector3.new(rng:NextNumber(2.5, 4), rng:NextNumber(1.5, 2.5), rng:NextNumber(2.5, 4)) * s, pos + Vector3.new(0, 0.6 * s, 0),
		color or rgb(130, 130, 135), Enum.Material.Slate)
end

-- montanha de gelo (camadas)
function Deco.iceMountain(f, pos, s)
	local tiers = 6
	local y = 0
	for i = 1, tiers do
		local dia = (34 - i * 5) * s
		local h = 5 * s
		cyl(f, h, dia, pos + Vector3.new(0, y + h / 2, 0), (i % 2 == 0) and rgb(170, 215, 245) or rgb(150, 200, 240), Enum.Material.Glacier)
		y += h
	end
	oval(f, Vector3.new(7, 4, 7) * s, pos + Vector3.new(0, y + 1 * s, 0), rgb(255, 255, 255), Enum.Material.Snow)
end

function Deco.pine(f, pos, s)
	cyl(f, 3 * s, 1 * s, pos + Vector3.new(0, 1.5 * s, 0), rgb(90, 60, 40), Enum.Material.Wood)
	local y = 3 * s
	for i, dia in ipairs({7, 5.2, 3.4}) do
		cyl(f, 2.6 * s, dia * s, pos + Vector3.new(0, y + 1.3 * s, 0), rgb(35, 95, 60), Enum.Material.Grass)
		cyl(f, 0.5 * s, dia * 0.9 * s, pos + Vector3.new(0, y + 2.75 * s, 0), rgb(250, 250, 255), Enum.Material.Snow, {collide = false})
		y += 2.4 * s
	end
end

function Deco.iceCrystal(f, pos, s, rng)
	for i = 1, 3 do
		local h = rng:NextNumber(4, 9) * s
		part(f, Vector3.new(1.4 * s, h, 1.4 * s),
			CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5) * s, h / 2 - 0.5, rng:NextNumber(-1.5, 1.5) * s))
				* CFrame.Angles(math.rad(rng:NextNumber(-20, 20)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-20, 20))),
			rgb(130, 220, 255), Enum.Material.Neon, {transp = 0.2})
	end
end

function Deco.snowman(f, pos, s)
	oval(f, Vector3.new(4, 4, 4) * s, pos + Vector3.new(0, 2 * s, 0), rgb(250, 250, 255), Enum.Material.Snow)
	oval(f, Vector3.new(3, 3, 3) * s, pos + Vector3.new(0, 5 * s, 0), rgb(250, 250, 255), Enum.Material.Snow)
	oval(f, Vector3.new(2.2, 2.2, 2.2) * s, pos + Vector3.new(0, 7.3 * s, 0), rgb(250, 250, 255), Enum.Material.Snow)
	part(f, Vector3.new(0.3, 0.3, 1.2) * s, CFrame.new(pos + Vector3.new(0, 7.3 * s, -1.3 * s)), rgb(255, 140, 30), nil, {collide = false})
	cyl(f, 1.4 * s, 1.6 * s, pos + Vector3.new(0, 8.8 * s, 0), rgb(30, 30, 35))
end

-- vulcão com lava, fogo e fumaça
function Deco.volcano(f, pos, s)
	local y = 0
	for i = 1, 5 do
		local dia = (40 - i * 6) * s
		local h = 5 * s
		cyl(f, h, dia, pos + Vector3.new(0, y + h / 2, 0), (i % 2 == 0) and rgb(70, 55, 50) or rgb(55, 45, 40), Enum.Material.Basalt)
		y += h
	end
	local lava = cyl(f, 1, 9 * s, pos + Vector3.new(0, y + 0.3, 0), rgb(255, 90, 20), Enum.Material.Neon, {collide = false})
	light(lava, rgb(255, 120, 40), 40 * s, 3)
	local fire = Instance.new("Fire")
	fire.Size = 12 * s
	fire.Heat = 20
	fire.Color = rgb(255, 100, 20)
	fire.SecondaryColor = rgb(255, 220, 60)
	fire.Parent = lava
	emitter(lava, {Color = ColorSequence.new(rgb(60, 55, 55)), Size = NumberSequence.new(6 * s, 18 * s), Rate = 6,
		Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(6, 10), SpreadAngle = Vector2.new(15, 15),
		Transparency = NumberSequence.new(0.3, 1), EmissionDirection = Enum.NormalId.Right})
	-- rios de lava descendo
	for i = 1, 3 do
		local a = math.rad(i * 120)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		part(f, Vector3.new(2.5 * s, 0.4, 18 * s), CFrame.lookAt(pos + dir * 12 * s + Vector3.new(0, y * 0.45, 0), pos + dir * 22 * s) * CFrame.Angles(math.rad(-40), 0, 0),
			rgb(255, 100, 20), Enum.Material.Neon, {collide = false})
	end
end

function Deco.lavaPool(f, pos, s, rng)
	local d = rng:NextNumber(8, 16) * s
	local p = cyl(f, 0.4, d, pos + Vector3.new(0, 0.2, 0), rgb(255, 100, 20), Enum.Material.Neon, {collide = false})
	light(p, rgb(255, 110, 30), d, 2)
	cyl(f, 0.5, d + 2, pos + Vector3.new(0, 0.1, 0), rgb(40, 30, 28), Enum.Material.Basalt, {collide = false})
end

function Deco.deadTree(f, pos, s)
	cyl(f, 7 * s, 1.2 * s, pos + Vector3.new(0, 3.5 * s, 0), rgb(45, 35, 30), Enum.Material.Wood)
	cyl(f, 3 * s, 0.6 * s, pos + Vector3.new(1 * s, 6 * s, 0), rgb(45, 35, 30), Enum.Material.Wood, {rot = CFrame.Angles(0, 0, math.rad(-45))})
	cyl(f, 2.5 * s, 0.5 * s, pos + Vector3.new(-0.9 * s, 5 * s, 0.3 * s), rgb(45, 35, 30), Enum.Material.Wood, {rot = CFrame.Angles(0, 0, math.rad(50))})
end

function Deco.cactus(f, pos, s, rng)
	local h = rng:NextNumber(5, 9) * s
	local green = rgb(70, 150, 70)
	cyl(f, h, 1.6 * s, pos + Vector3.new(0, h / 2, 0), green, Enum.Material.Grass)
	oval(f, Vector3.new(1.6, 1.2, 1.6) * s, pos + Vector3.new(0, h, 0), green, Enum.Material.Grass)
	for _, side in ipairs({-1, 1}) do
		if rng:NextNumber() < 0.75 then
			local ay = h * rng:NextNumber(0.35, 0.6)
			part(f, Vector3.new(1.6 * s, 1 * s, 1 * s), CFrame.new(pos + Vector3.new(side * 1.2 * s, ay, 0)), green, Enum.Material.Grass)
			cyl(f, 2.5 * s, 1 * s, pos + Vector3.new(side * 2 * s, ay + 1.2 * s, 0), green, Enum.Material.Grass)
		end
	end
	if rng:NextNumber() < 0.5 then
		oval(f, Vector3.new(0.8, 0.6, 0.8) * s, pos + Vector3.new(0, h + 0.7 * s, 0), rgb(255, 110, 170), Enum.Material.Neon, {collide = false})
	end
end

function Deco.dune(f, pos, s, rng)
	oval(f, Vector3.new(rng:NextNumber(25, 40), rng:NextNumber(5, 9), rng:NextNumber(15, 25)) * s, pos,
		rgb(225, 190, 125), Enum.Material.Sand, {rot = CFrame.Angles(0, math.rad(rng:NextNumber(0, 180)), 0)})
end

function Deco.pyramid(f, pos, s)
	local y = 0
	for i = 1, 6 do
		local w = (36 - i * 5.5) * s
		local h = 4 * s
		part(f, Vector3.new(w, h, w), CFrame.new(pos + Vector3.new(0, y + h / 2, 0)), (i % 2 == 0) and rgb(215, 180, 110) or rgb(200, 165, 100), Enum.Material.Sandstone)
		y += h
	end
	local top = part(f, Vector3.new(2, 2, 2) * s, CFrame.new(pos + Vector3.new(0, y + 1 * s, 0)) * CFrame.Angles(0, math.rad(45), 0), rgb(255, 200, 60), Enum.Material.Neon)
	light(top, rgb(255, 210, 80), 25 * s, 2)
end

function Deco.palm(f, pos, s, rng)
	local trunk = rgb(140, 100, 60)
	local p = pos
	local lean = rng:NextNumber(-15, 15)
	for i = 1, 4 do
		cyl(f, 2.6 * s, (1.2 - i * 0.12) * s, p + Vector3.new(0, 1.3 * s, 0), trunk, Enum.Material.Wood, {rot = CFrame.Angles(math.rad(lean * 0.3 * i), 0, 0)})
		p += Vector3.new(0, 2.4 * s, -math.sin(math.rad(lean * 0.3 * i)) * 2.4 * s)
	end
	for i = 1, 6 do
		local a = math.rad(i * 60)
		oval(f, Vector3.new(1.2, 0.3, 6) * s, p + Vector3.new(math.cos(a) * 2.5 * s, 0.2 * s, math.sin(a) * 2.5 * s), rgb(60, 160, 60), Enum.Material.Grass,
			{collide = false, rot = CFrame.Angles(0, -a + math.rad(90), 0) * CFrame.Angles(math.rad(20), 0, 0)})
	end
	oval(f, Vector3.new(0.8, 0.8, 0.8) * s, p + Vector3.new(0.5 * s, -0.5 * s, 0), rgb(120, 80, 40), nil, {collide = false})
end

function Deco.oasis(f, pos, s, rng)
	local d = 22 * s
	part(f, Vector3.new(0.3, d, d), CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 170, 220), Enum.Material.Glass,
		{shape = Enum.PartType.Cylinder, collide = false, transp = 0.25})
	for i = 1, 5 do
		local a = math.rad(i * 72)
		Deco.palm(f, pos + Vector3.new(math.cos(a), 0, math.sin(a)) * (d / 2 + 2), s, rng)
	end
end

function Deco.water(f, pos, s, rng)
	local w, l = rng:NextNumber(20, 35) * s, rng:NextNumber(40, 70) * s
	part(f, Vector3.new(w, 0.3, l), CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 180)), 0),
		rgb(50, 120, 110), Enum.Material.Glass, {collide = false, transp = 0.3})
end

function Deco.lily(f, pos, s, rng)
	local d = rng:NextNumber(3, 6) * s
	cyl(f, 0.2, d, pos + Vector3.new(0, 0.45, 0), rgb(60, 150, 60), Enum.Material.Grass, {collide = false, shadow = false})
	if rng:NextNumber() < 0.5 then
		oval(f, Vector3.new(1, 0.8, 1) * s, pos + Vector3.new(d * 0.2, 0.9, 0), rgb(255, 150, 200), Enum.Material.Neon, {collide = false})
	end
end

-- sumaúma: a árvore gigante da Amazônia
function Deco.sumauma(f, pos, s)
	local h = 32 * s
	cyl(f, h, 5 * s, pos + Vector3.new(0, h / 2, 0), rgb(150, 130, 105), Enum.Material.Wood)
	for i = 1, 6 do
		local a = math.rad(i * 60)
		part(f, Vector3.new(1 * s, 7 * s, 6 * s), CFrame.new(pos + Vector3.new(math.cos(a) * 3.5 * s, 3.5 * s, math.sin(a) * 3.5 * s)) * CFrame.Angles(0, -a, 0),
			rgb(140, 120, 95), Enum.Material.Wood, {class = "WedgePart"})
	end
	for _, p in ipairs({{0, 4, 0, 22}, {9, 1, 3, 14}, {-8, 2, -4, 15}, {2, 0, -9, 13}, {-3, 1, 9, 13}}) do
		oval(f, Vector3.new(p[4], p[4] * 0.55, p[4]) * s, pos + Vector3.new(p[1] * s, h + p[2] * s, p[3] * s), rgb(45, 120, 50), Enum.Material.Grass)
	end
end

function Deco.reeds(f, pos, s, rng)
	for i = 1, 5 do
		local h = rng:NextNumber(3, 5) * s
		cyl(f, h, 0.25 * s, pos + Vector3.new(rng:NextNumber(-1.5, 1.5), h / 2, rng:NextNumber(-1.5, 1.5)), rgb(110, 150, 60), Enum.Material.Grass, {collide = false, shadow = false})
	end
end

function Deco.fireflies(f, pos, s, rng)
	for i = 1, 4 do
		local p = oval(f, Vector3.new(0.4, 0.4, 0.4), pos + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(2, 7), rng:NextNumber(-4, 4)), rgb(255, 240, 120), Enum.Material.Neon, {collide = false, shadow = false})
		if i == 1 then
			light(p, rgb(255, 240, 120), 8, 1)
		end
	end
end

function Deco.crystalCluster(f, pos, s, rng)
	local colors = {rgb(180, 90, 255), rgb(90, 200, 255), rgb(255, 110, 220)}
	local color = colors[rng:NextInteger(1, #colors)]
	local first
	for i = 1, rng:NextInteger(3, 5) do
		local h = rng:NextNumber(6, 16) * s
		local w = rng:NextNumber(1.8, 3.5) * s
		local p = part(f, Vector3.new(w, h, w),
			CFrame.new(pos + Vector3.new(rng:NextNumber(-3, 3) * s, h / 2 - 1, rng:NextNumber(-3, 3) * s))
				* CFrame.Angles(math.rad(rng:NextNumber(-25, 25)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-25, 25))),
			color, Enum.Material.Neon, {transp = 0.15})
		first = first or p
	end
	light(first, color, 20 * s, 2)
end

function Deco.floatingRock(f, pos, s, rng)
	local y = rng:NextNumber(14, 30)
	oval(f, Vector3.new(rng:NextNumber(8, 14), rng:NextNumber(4, 6), rng:NextNumber(8, 14)) * s, pos + Vector3.new(0, y, 0), rgb(60, 50, 80), Enum.Material.Slate)
	for i = 1, 3 do
		part(f, Vector3.new(1, rng:NextNumber(3, 6), 1) * s, CFrame.new(pos + Vector3.new(rng:NextNumber(-3, 3) * s, y + 3 * s, rng:NextNumber(-3, 3) * s))
			* CFrame.Angles(0, 0, math.rad(rng:NextNumber(-20, 20))), rgb(150, 110, 255), Enum.Material.Neon, {collide = false})
	end
end

function Deco.glowMushroom(f, pos, s, rng)
	local h = rng:NextNumber(2, 5) * s
	cyl(f, h, 0.8 * s, pos + Vector3.new(0, h / 2, 0), rgb(230, 220, 240), nil, {collide = false})
	local cap = oval(f, Vector3.new(3.5, 1.6, 3.5) * s, pos + Vector3.new(0, h + 0.4 * s, 0), (rng:NextNumber() < 0.5) and rgb(80, 220, 255) or rgb(200, 100, 255), Enum.Material.Neon, {collide = false})
	light(cap, cap.Color, 10 * s, 1)
end

------------------------------------------------------------------
-- O que cada FASE de cada bioma tem: {função, quantidade média, escala mín, escala máx, na borda?}
------------------------------------------------------------------
-- Pantanal: ipê rosa e cupinzeiro
function Deco.ipe(f, pos, s, rng)
	local h = 9 * s
	cyl(f, h, 1.4 * s, pos + Vector3.new(0, h / 2, 0), rgb(95, 70, 50), Enum.Material.Wood)
	cyl(f, 3.5 * s, 0.6 * s, pos + Vector3.new(1.2 * s, h - 0.5 * s, 0), rgb(95, 70, 50), Enum.Material.Wood, {rot = CFrame.Angles(0, 0, math.rad(-35))})
	local colors = {rgb(255, 120, 190), rgb(255, 150, 210), rgb(240, 90, 170)}
	if rng:NextNumber() < 0.3 then
		colors = {rgb(255, 215, 50), rgb(255, 230, 90), rgb(245, 195, 40)} -- ipê amarelo
	end
	for i = 1, 4 do
		local off = Vector3.new(rng:NextNumber(-2.5, 2.5), rng:NextNumber(-0.5, 1.5), rng:NextNumber(-2.5, 2.5)) * s
		oval(f, Vector3.new(5.5, 3.5, 5.5) * s, pos + Vector3.new(0, h + 1 * s, 0) + off, colors[rng:NextInteger(1, #colors)], Enum.Material.Grass, {collide = false})
	end
	for i = 1, 5 do
		oval(f, Vector3.new(0.6, 0.15, 0.6) * s, pos + Vector3.new(rng:NextNumber(-4, 4), 0.1, rng:NextNumber(-4, 4)) * Vector3.new(s, 1, s), colors[1], nil, {collide = false, shadow = false})
	end
end

function Deco.cupinzeiro(f, pos, s, rng)
	local c = rgb(165, 105, 65)
	oval(f, Vector3.new(4, 5, 4) * s, pos + Vector3.new(0, 1.8 * s, 0), c, Enum.Material.Ground)
	oval(f, Vector3.new(2.4, 4, 2.4) * s, pos + Vector3.new(0.5 * s, 4.2 * s, 0.3 * s), c:Lerp(rgb(0, 0, 0), 0.1), Enum.Material.Ground)
	oval(f, Vector3.new(1.4, 2.6, 1.4) * s, pos + Vector3.new(0.7 * s, 6.3 * s, 0.4 * s), c, Enum.Material.Ground)
end

-- Reino das Nuvens: nuvens, balões, pipas e arco-íris
function Deco.nuvem(f, pos, s, rng)
	local base = pos + Vector3.new(0, rng:NextNumber(1, 4) * s, 0)
	for i = 1, 5 do
		local off = Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(0, 2), rng:NextNumber(-3, 3)) * s
		oval(f, Vector3.new(6, 4, 5) * s * rng:NextNumber(0.7, 1.2), base + off, rgb(250, 250, 255), Enum.Material.SmoothPlastic, {collide = false, shadow = false})
	end
end

function Deco.balao(f, pos, s, rng)
	local colors = {rgb(255, 90, 90), rgb(255, 200, 60), rgb(90, 170, 255), rgb(180, 110, 255), rgb(90, 220, 140)}
	local c = colors[rng:NextInteger(1, #colors)]
	local top = pos + Vector3.new(0, rng:NextNumber(18, 30) * s, 0)
	oval(f, Vector3.new(9, 11, 9) * s, top, c, Enum.Material.SmoothPlastic, {collide = false})
	oval(f, Vector3.new(9.2, 3, 9.2) * s, top + Vector3.new(0, -1 * s, 0), rgb(255, 255, 255), Enum.Material.SmoothPlastic, {collide = false})
	part(f, Vector3.new(3, 2.2, 3) * s, CFrame.new(top + Vector3.new(0, -8.5 * s, 0)), rgb(150, 105, 60), Enum.Material.WoodPlanks, {collide = false})
	for _, x in ipairs({-1, 1}) do
		for _, z in ipairs({-1, 1}) do
			part(f, Vector3.new(0.15, 4, 0.15) * s, CFrame.new(top + Vector3.new(x * 1.3 * s, -5.8 * s, z * 1.3 * s)), rgb(80, 60, 40), nil, {collide = false, shadow = false})
		end
	end
end

function Deco.pipa(f, pos, s, rng)
	local colors = {rgb(235, 60, 70), rgb(60, 140, 235), rgb(255, 215, 50), rgb(90, 210, 110)}
	local h = rng:NextNumber(14, 26) * s
	local kitePos = pos + Vector3.new(rng:NextNumber(-3, 3) * s, h, 0)
	part(f, Vector3.new(3, 3, 0.2) * s, CFrame.new(kitePos) * CFrame.Angles(0, rng:NextNumber(0, 6), math.rad(45)), colors[rng:NextInteger(1, #colors)], nil, {collide = false})
	local mid = (pos + kitePos) / 2
	part(f, Vector3.new(0.08, (kitePos - pos).Magnitude, 0.08), CFrame.lookAt(mid, kitePos) * CFrame.Angles(math.rad(90), 0, 0), rgb(240, 240, 240), nil, {collide = false, shadow = false})
end

function Deco.arcoiris(f, pos, s, rng)
	local colors = {rgb(255, 80, 80), rgb(255, 160, 50), rgb(255, 230, 60), rgb(90, 220, 100), rgb(70, 160, 255), rgb(150, 90, 230)}
	local yaw = rng:NextNumber(0, math.pi)
	local R = 14 * s
	for band, c in ipairs(colors) do
		local r = R - (band - 1) * 1.1 * s
		for i = 0, 12 do
			local a = math.rad(i * 15)
			local p = pos + (CFrame.Angles(0, yaw, 0) * Vector3.new(math.cos(a) * r, math.sin(a) * r, 0))
			part(f, Vector3.new(1.1, 1.1, 1.6) * s, CFrame.new(p) * CFrame.Angles(0, yaw, a), c, Enum.Material.Neon, {collide = false, shadow = false, transp = 0.15})
		end
	end
end

local RECIPES = {
	forest = {
		{"tree", 3.5, 0.9, 1.5}, {"bush", 2.5, 0.8, 1.3}, {"flowers", 2, 1, 1}, {"rock", 1.5, 0.8, 1.6},
	},
	ice = {
		{"iceMountain", 0.6, 0.8, 1.2, true}, {"pine", 3, 0.9, 1.4}, {"iceCrystal", 2, 0.8, 1.3}, {"snowman", 0.3, 1, 1}, {"rock", 1, 0.8, 1.4},
	},
	volcano = {
		{"volcano", 0.45, 0.8, 1.1, true}, {"lavaPool", 1.2, 0.8, 1}, {"deadTree", 1.5, 0.9, 1.3}, {"rock", 2.5, 0.8, 1.8},
	},
	desert = {
		{"pyramid", 0.35, 0.7, 1, true}, {"dune", 1, 0.6, 1}, {"cactus", 3, 0.9, 1.3}, {"oasis", 0.15, 0.8, 0.8}, {"rock", 1, 0.8, 1.4},
	},
	igarape = {
		{"water", 0.6, 0.7, 0.9}, {"sumauma", 0.4, 0.8, 1.1, true}, {"tree", 1.5, 1, 1.4}, {"lily", 4, 1, 1}, {"reeds", 2.5, 1, 1}, {"fireflies", 1.5, 1, 1},
	},
	crystal = {
		{"crystalCluster", 3, 0.9, 1.5}, {"floatingRock", 1, 0.8, 1.2}, {"glowMushroom", 2.5, 0.9, 1.4}, {"rock", 1, 0.8, 1.4},
	},
	ceu = {
		{"nuvem", 2.2, 0.8, 1.4}, {"balao", 0.5, 0.8, 1.1}, {"pipa", 1, 0.9, 1.2}, {"arcoiris", 0.2, 0.9, 1.2}, {"flowers", 1.2, 1, 1},
	},
	pantanal = {
		{"water", 0.7, 0.8, 1}, {"ipe", 1.6, 0.9, 1.4}, {"palm", 1.8, 0.9, 1.3}, {"cupinzeiro", 1.4, 0.8, 1.3}, {"lily", 3, 1, 1}, {"reeds", 3, 1, 1}, {"flowers", 1.5, 1, 1},
	},
}

local ROCK_COLOR = {
	forest = rgb(130, 130, 135), ice = rgb(180, 200, 215), volcano = rgb(45, 35, 32),
	desert = rgb(190, 150, 100), igarape = rgb(90, 95, 85), crystal = rgb(70, 55, 95), pantanal = rgb(115, 100, 80), ceu = rgb(230, 235, 250),
}

local function decoratePhase(folder, zoneId, layout, phase, Data)
	local M = Data.Map
	local rng = Random.new(layout.seed * 100 + phase)
	local half = M.Width / 2
	for _, item in ipairs(RECIPES[layout.decor] or {}) do
		local area = math.min(2.6, (M.Width * M.PhaseLength) / (220 * 90))
		local name, avg, smin, smax, edge = item[1], item[2] * 2 * area, item[3], item[4], item[5]
		local count = math.floor(avg)
		if rng:NextNumber() < avg - count then
			count += 1
		end
		for _ = 1, count do
			local along = (phase - 1) * M.PhaseLength + rng:NextNumber(5, M.PhaseLength - 5)
			local across
			if edge then
				across = (rng:NextNumber() < 0.5 and -1 or 1) * (half - 16)
			else
				across = rng:NextNumber(-half + 6, half - 6)
			end
			local p = Data.ZonePoint(zoneId, along, across)
			local pos = Vector3.new(p.X, Data.GroundY(p.X, p.Z) - 0.3, p.Z)
			local s = rng:NextNumber(smin, smax)
			if name == "rock" then
				Deco.rock(folder, pos, s, rng, ROCK_COLOR[layout.decor])
			else
				Deco[name](folder, pos, s, rng)
			end
		end
	end
end

------------------------------------------------------------------
-- Roleta (máquina com roda que gira)
------------------------------------------------------------------
local RARITY_COLORS = {rgb(210, 210, 210), rgb(60, 140, 255), rgb(170, 60, 255), rgb(255, 180, 0), rgb(0, 220, 180), rgb(255, 90, 200)}

local function buildRoulette(parent, zoneId, layout, Data, makeLabel)
	local d, right = Data.ZoneDir(zoneId)
	local basePos = d * (Data.ZoneStart(zoneId) - 22) + right * 30
	local model = Instance.new("Folder")
	model.Name = zoneId .. "Roulette"
	model.Parent = parent

	local base = part(model, Vector3.new(10, 4, 10), CFrame.fromMatrix(basePos + Vector3.new(0, 2, 0), d, Vector3.yAxis), layout.color:Lerp(rgb(30, 30, 30), 0.4), Enum.Material.Marble)
	base.Name = "Base"
	part(model, Vector3.new(1.5, 8, 1.5), CFrame.new(basePos + Vector3.new(0, 8, 0)), rgb(60, 60, 70), Enum.Material.Metal)

	-- roda: eixo apontando para o centro do mapa
	local wheelPos = basePos + Vector3.new(0, 14, 0)
	local axisCF = CFrame.fromMatrix(wheelPos, -d, Vector3.yAxis)
	local hub = part(model, Vector3.new(0.8, 14, 14), axisCF, rgb(30, 30, 40), Enum.Material.SmoothPlastic, {shape = Enum.PartType.Cylinder})
	hub.Name = "Wheel"
	for i = 0, 11 do
		local offset = CFrame.Angles(math.rad(i * 30), 0, 0) * CFrame.new(0.5, 3.4, 0)
		local seg = part(model, Vector3.new(0.3, 6.2, 1.6), hub.CFrame * offset, RARITY_COLORS[(i % 6) + 1], Enum.Material.Neon, {collide = false})
		seg.Anchored = false
		local w = Instance.new("Weld")
		w.Part0 = hub
		w.Part1 = seg
		w.C0 = offset
		w.Parent = seg
	end
	local center = part(model, Vector3.new(1.2, 3, 3), hub.CFrame * CFrame.new(0.5, 0, 0), rgb(255, 210, 60), Enum.Material.Neon, {shape = Enum.PartType.Cylinder, collide = false})
	center.Anchored = false
	local cw = Instance.new("Weld")
	cw.Part0 = hub
	cw.Part1 = center
	cw.C0 = CFrame.new(0.5, 0, 0)
	cw.Parent = center
	-- ponteiro fixo
	part(model, Vector3.new(1.5, 2, 1.5), CFrame.new(wheelPos + Vector3.new(0, 8, 0) - d * 0.6) * CFrame.Angles(0, 0, math.rad(180)), rgb(255, 255, 255), Enum.Material.Neon, {class = "WedgePart", collide = false})

	-- placa com as chances
	local pool = {}
	for _, c in pairs(Data.Creatures) do
		if c.zone == zoneId or c.zone == "*" then
			pool[c.rarity] = true
		end
	end
	local total = 0
	for r in pairs(pool) do
		total += Data.Roulette[r] or 0
	end
	local order = {"Common", "Rare", "Epic", "Legendary", "Mythic", "Secret"}
	local lines = {}
	for _, r in ipairs(order) do
		if pool[r] then
			local pct = (Data.Roulette[r] or 0) / total * 100
			table.insert(lines, string.format('<font color="#%s">%s %s%%</font>', Data.Rarities[r].color:ToHex(), Data.RarityNames[r], (pct < 1) and string.format("%.1f", pct) or string.format("%d", math.floor(pct + 0.5))))
		end
	end
	makeLabel(base, string.format("🎰 ROLETA %s\n<font size=\"16\">💰 %s moedas</font>\n<font size=\"14\">%s</font>", layout.icon, Data.Format(Data.Zones[zoneId].spinCost), table.concat(lines, " • ")),
		UDim2.fromOffset(300, 90), 22, 120)
	return base, hub
end

------------------------------------------------------------------
-- Construir tudo
------------------------------------------------------------------
function World.Build(Data, makeLabel)
	local M = Data.Map
	local function folder(name)
		local f = workspace:FindFirstChild(name)
		if not f then
			f = Instance.new("Folder")
			f.Name = name
			f.Parent = workspace
		end
		return f
	end
	local zonesFolder = folder("Zones")
	local decorFolder = folder("Decor")
	local pathsFolder = folder("Paths")
	local roulettes = {}

	for zoneId, layout in pairs(World.Layout) do
		local d, right = Data.ZoneDir(zoneId)
		local zoneData = Data.Zones[zoneId]
		local terrainOn = workspace.Terrain:GetAttribute(zoneData.far and "PantanalGerado" or "Gerado")
		local zf = Instance.new("Folder")
		zf.Name = zoneId
		zf.Parent = zonesFolder

		-- chão de cada fase (fica mais escuro/intenso quanto mais fundo)
		for phase = 1, M.Phases do
			local along = (phase - 0.5) * M.PhaseLength
			local p = Data.ZonePoint(zoneId, along, 0)
			local color = layout.color:Lerp(layout.deep, (phase - 1) / (M.Phases - 1))
			local floor = part(zf, Vector3.new(M.Width, 1, M.PhaseLength), CFrame.lookAt(p + Vector3.new(0, 0.5, 0), p + Vector3.new(0, 0.5, 0) + d), color, layout.material)
			floor.Name = "Phase" .. phase
			if terrainOn then
				-- o terreno realista substitui o chão de peças
				floor.Transparency = 1
				floor.CanCollide = false
				floor.CastShadow = false
			end

			-- linha e placa da fase
			local lineP = Data.ZonePoint(zoneId, (phase - 1) * M.PhaseLength, 0)
			if not terrainOn then
				part(zf, Vector3.new(M.Width, 0.3, 1.2), CFrame.lookAt(lineP + Vector3.new(0, 1.1, 0), lineP + Vector3.new(0, 1.1, 0) + d), layout.color:Lerp(rgb(255, 255, 255), 0.6), Enum.Material.Neon, {collide = false})
			end
			local signP = Data.ZonePoint(zoneId, (phase - 1) * M.PhaseLength + 2, -M.Width / 2 + 4)
			local post = part(zf, Vector3.new(1, 8, 1), CFrame.new(Vector3.new(signP.X, Data.GroundY(signP.X, signP.Z) + 3.5, signP.Z)), rgb(90, 70, 50), Enum.Material.Wood)
			local minL, maxL = Data.PhaseLevels(phase)
			makeLabel(post, string.format("%s Fase %d\n<font size=\"14\">Nv %d-%d • renda x%.2f</font>", layout.icon, phase, minL, maxL, Data.PhaseIncomeMult(phase)), UDim2.fromOffset(170, 50), 6, 90)

			local df = Instance.new("Folder")
			df.Name = zoneId .. "_" .. phase
			df.Parent = decorFolder
			decoratePhase(df, zoneId, layout, phase, Data)
		end

		-- caminho do centro até o bioma (biomas distantes usam portal)
		if not zoneData.far then
			local startP = d * 45
			local endP = d * M.Start
			local mid = (startP + endP) / 2
			local path = part(pathsFolder, Vector3.new(14, 0.4, (endP - startP).Magnitude), CFrame.lookAt(mid + Vector3.new(0, 0.2, 0), endP + Vector3.new(0, 0.2, 0)), rgb(150, 145, 140), Enum.Material.Cobblestone)
			if terrainOn then
				path.Transparency = 1
				path.CanCollide = false
			end
		end

		-- portal de entrada
		local gatePos = d * (Data.ZoneStart(zoneId) + 2)
		for _, side in ipairs({-1, 1}) do
			part(zf, Vector3.new(3, 18, 3), CFrame.new(gatePos + right * side * 10 + Vector3.new(0, 9.5, 0)), layout.color:Lerp(rgb(255, 255, 255), 0.25), Enum.Material.Marble)
		end
		local top = part(zf, Vector3.new(3, 3, 24), CFrame.lookAt(gatePos + Vector3.new(0, 19.5, 0), gatePos + Vector3.new(0, 19.5, 0) + right), layout.color:Lerp(rgb(255, 255, 255), 0.25), Enum.Material.Marble)
		local priceText = (zoneData.price > 0) and string.format("\n<font size=\"18\">🔒 %s moedas para desbloquear</font>", Data.Format(zoneData.price)) or ""
		makeLabel(top, layout.icon .. " " .. zoneData.name .. priceText, UDim2.fromOffset(260, 64), 4, 160)

		-- roleta do bioma
		local base, wheel = buildRoulette(zf, zoneId, layout, Data, makeLabel)
		roulettes[zoneId] = {base = base, wheel = wheel}
	end

	return roulettes
end

return World
