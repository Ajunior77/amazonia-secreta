-- Visuals: aparência única de cada criatura
-- Visuals.Build(id, mutationName, scale) -> rootPart, altura
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Data = require(ReplicatedStorage:WaitForChild("Data"))

local Visuals = {}

local RARITY_SCALE = {Common = 1, Rare = 1.2, Epic = 1.45, Legendary = 1.8, Mythic = 1.9, Secret = 2}
local FLOATERS = {BotoRosa = true, Fenixa = true, Iara = true, Boitata = true, Pirarucu = true, Boiuna = true, Morcegao = true, DragaoPrisma = true, Matinta = true}

local TEX_SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local TEX_SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local TEX_FIRE = "rbxasset://textures/particles/fire_main.dds"

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Paleta
local C = {
	white = rgb(255, 255, 255), black = rgb(25, 25, 35), pink = rgb(255, 150, 170),
	brown = rgb(120, 80, 50), darkBrown = rgb(80, 50, 30), leaf = rgb(90, 200, 70), leaf2 = rgb(60, 160, 50),
	green = rgb(110, 210, 90), darkGreen = rgb(40, 110, 40), teal = rgb(60, 190, 150),
	cream = rgb(245, 230, 200), purple = rgb(150, 70, 220), yellow = rgb(255, 210, 40), gold = rgb(255, 200, 60),
	navy = rgb(40, 50, 90), orange = rgb(255, 150, 40), red = rgb(220, 50, 50), mint = rgb(150, 240, 200),
	cone = rgb(220, 170, 100), snow = rgb(235, 245, 255), ice = rgb(160, 220, 255), cyan = rgb(80, 230, 255),
	ember = rgb(255, 110, 30), fire = rgb(255, 70, 20), rock = rgb(100, 95, 95), lava = rgb(255, 90, 20),
	shell = rgb(110, 75, 45), phoenix = rgb(230, 60, 40), bot = rgb(255, 140, 190), bot2 = rgb(240, 110, 170),
	water = rgb(150, 220, 255), skin = rgb(170, 115, 75), hair = rgb(255, 80, 30), blueFire = rgb(60, 140, 255),
	fur = rgb(95, 65, 40), pearl = rgb(250, 240, 230),
	cactus = rgb(80, 170, 80), terracotta = rgb(200, 100, 60), sandRed = rgb(200, 90, 50), camel = rgb(205, 160, 100),
	sand = rgb(225, 190, 120), blueStripe = rgb(40, 80, 180), sacisSkin = rgb(110, 70, 45), frog = rgb(90, 200, 80),
	frogBelly = rgb(220, 240, 160), darkShell = rgb(60, 70, 55), greyHead = rgb(90, 95, 90), pirarucu = rgb(70, 95, 85),
	otter = rgb(110, 75, 50), serpent = rgb(30, 70, 40), neonGreen = rgb(120, 255, 120), crystal = rgb(170, 110, 255),
	bat = rgb(80, 50, 110), prism = rgb(140, 90, 230), owl = rgb(60, 45, 50), owlFace = rgb(150, 125, 110),
}

local MUTATION_LOOK = {
	Ouro = {mat = Enum.Material.Foil},
	Lava = {mat = Enum.Material.Neon},
	Gelo = {mat = Enum.Material.Ice},
	["Arco-Íris"] = {mat = Enum.Material.Neon},
}

------------------------------------------------------------------
-- Construtor de peças
------------------------------------------------------------------
local function basePart(class)
	local p = Instance.new(class or "Part")
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function newBuilder(core, u, mutation)
	local B = {u = u, core = core}
	local look = MUTATION_LOOK[mutation.name]

	local function place(p, color, x, y, z, o)
		o = o or {}
		local rot = o.rot or {0, 0, 0}
		local offset = CFrame.new(x * u, y * u, z * u) * CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
		if o.main and mutation.name ~= "Normal" and mutation.name ~= "Chefão" and mutation.color then
			color = mutation.color
		end
		p.Color = color
		if o.neon then
			p.Material = Enum.Material.Neon
		end
		if o.mat then
			p.Material = o.mat
		end
		if o.main then
			p:SetAttribute("Main", true)
			if look then
				p.Material = look.mat
			end
		end
		if o.transp then
			p.Transparency = o.transp
		end
		if o.wing then
			p:SetAttribute("Wing", o.wing) -- -1 esquerda, 1 direita (o cliente bate as asas)
		end
		p.CFrame = core.CFrame * offset
		local w = Instance.new("Weld")
		w.Part0 = core
		w.Part1 = p
		w.C0 = offset
		w.Parent = p
		p.Parent = core
		return p
	end

	-- elipse (bola esticada)
	function B.oval(sx, sy, sz, color, x, y, z, o)
		local p = basePart()
		p.Size = Vector3.new(math.max(0.05, sx * u), math.max(0.05, sy * u), math.max(0.05, sz * u))
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return place(p, color, x, y, z, o)
	end

	function B.ball(d, color, x, y, z, o)
		return B.oval(d, d, d, color, x, y, z, o)
	end

	function B.box(sx, sy, sz, color, x, y, z, o)
		local p = basePart()
		p.Size = Vector3.new(math.max(0.05, sx * u), math.max(0.05, sy * u), math.max(0.05, sz * u))
		return place(p, color, x, y, z, o)
	end

	-- cilindro em pé (len = altura)
	function B.cyl(len, dia, color, x, y, z, o)
		local p = basePart()
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(math.max(0.05, len * u), math.max(0.05, dia * u), math.max(0.05, dia * u))
		o = o or {}
		o.rot = o.rot or {0, 0, 90}
		return place(p, color, x, y, z, o)
	end

	function B.wedge(sx, sy, sz, color, x, y, z, o)
		local p = basePart("WedgePart")
		p.Size = Vector3.new(math.max(0.05, sx * u), math.max(0.05, sy * u), math.max(0.05, sz * u))
		return place(p, color, x, y, z, o)
	end

	-- olhos fofos: branco + pupila + brilho
	function B.eyes(y, z, spread, d)
		for _, s in ipairs({-1, 1}) do
			B.ball(d, C.white, s * spread, y, z)
			B.ball(d * 0.62, C.black, s * spread, y - d * 0.05, z - d * 0.28)
			B.ball(d * 0.22, C.white, s * spread + d * 0.1, y + d * 0.12, z - d * 0.5, {neon = true})
		end
	end

	-- olhos brilhantes (sem pupila)
	function B.glowEyes(y, z, spread, d, color)
		for _, s in ipairs({-1, 1}) do
			B.ball(d, color, s * spread, y, z, {neon = true})
		end
	end

	function B.cheeks(y, z, spread)
		for _, s in ipairs({-1, 1}) do
			B.oval(0.4, 0.25, 0.15, C.pink, s * spread, y, z, {transp = 0.25})
		end
	end

	return B
end

------------------------------------------------------------------
-- Efeitos
------------------------------------------------------------------
local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX_SPARKLE
	e.LightEmission = 0.6
	e.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1)})
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = parent
	return e
end

local function elementParticles(core, element, u)
	local rateMult = math.clamp(u, 0.4, 1.5)
	if element == "Grama" or element == "Floresta" then
		emitter(core, {Color = ColorSequence.new(C.leaf), Size = NumberSequence.new(0.25 * u), Rate = 2 * rateMult,
			Lifetime = NumberRange.new(1.2, 2), Speed = NumberRange.new(0.5, 1.2), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -1, 0), RotSpeed = NumberRange.new(-90, 90)})
	elseif element == "Gelo" then
		emitter(core, {Color = ColorSequence.new(C.snow), Size = NumberSequence.new(0.2 * u), Rate = 4 * rateMult,
			Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(0.3, 0.8), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -0.8, 0)})
	elseif element == "Fogo" then
		emitter(core, {Color = ColorSequence.new(C.orange, C.red), Size = NumberSequence.new(0.22 * u), Rate = 6 * rateMult,
			Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(1.5, 3), SpreadAngle = Vector2.new(25, 25),
			LightEmission = 1, EmissionDirection = Enum.NormalId.Top})
	elseif element == "Areia" then
		emitter(core, {Texture = TEX_SMOKE, Color = ColorSequence.new(C.sand), Size = NumberSequence.new(0.5 * u, 1.2 * u), Rate = 2 * rateMult,
			Lifetime = NumberRange.new(1, 1.6), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(180, 30),
			LightEmission = 0, EmissionDirection = Enum.NormalId.Bottom})
	elseif element == "Cristal" then
		emitter(core, {Color = ColorSequence.new(C.crystal, C.cyan), Size = NumberSequence.new(0.3 * u), Rate = 5 * rateMult,
			Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(0.5, 1.2), SpreadAngle = Vector2.new(180, 180), LightEmission = 1})
	elseif element == "Água" then
		emitter(core, {Color = ColorSequence.new(C.water), Size = NumberSequence.new(0.3 * u), Rate = 3 * rateMult,
			Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, 1, 0)})
	end
end

local function rarityAura(core, rarity, u)
	local color = Data.Rarities[rarity].color
	local order = Data.RarityOrder[rarity] or 1
	if order >= 3 then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 7 * u
		light.Brightness = (order >= 4) and 1.6 or 0.8
		light.Parent = core
	end
	if order >= 4 then
		emitter(core, {Color = ColorSequence.new(color), Size = NumberSequence.new(0.35 * u), Rate = 4,
			Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 1.5), SpreadAngle = Vector2.new(180, 180), LightEmission = 1})
	end
	if order >= 5 then
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = color
		sp.Parent = core
	end
end

local function mutationEffects(root, core, mutation, u)
	local name = mutation.name
	if name == "Ouro" then
		emitter(core, {Color = ColorSequence.new(mutation.color), Size = NumberSequence.new(0.3 * u), Rate = 5,
			Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(0.5, 1), SpreadAngle = Vector2.new(180, 180), LightEmission = 1})
	elseif name == "Lava" then
		emitter(core, {Texture = TEX_SMOKE, Color = ColorSequence.new(rgb(60, 40, 35)), Size = NumberSequence.new(0.8 * u, 2 * u),
			Rate = 3, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(1, 2), LightEmission = 0,
			EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(15, 15)})
		emitter(core, {Texture = TEX_FIRE, Color = ColorSequence.new(C.lava), Size = NumberSequence.new(0.6 * u, 0),
			Rate = 8, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(1, 2), LightEmission = 1,
			EmissionDirection = Enum.NormalId.Top})
	elseif name == "Gelo" then
		emitter(core, {Color = ColorSequence.new(mutation.color), Size = NumberSequence.new(0.25 * u), Rate = 6,
			Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(0.3, 0.8), SpreadAngle = Vector2.new(180, 180),
			Acceleration = Vector3.new(0, -1, 0)})
	elseif name == "Arco-Íris" then
		root:SetAttribute("Rainbow", true)
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = mutation.color
		sp.Parent = core
	end
end

------------------------------------------------------------------
-- Desenho de cada criatura (frente = -Z, altura total ~3 unidades)
------------------------------------------------------------------
local DESIGNS = {}

DESIGNS.Folhito = function(B)
	B.ball(2.6, C.green, 0, -0.2, 0, {main = true})
	B.cyl(0.6, 0.15, C.brown, 0, 1.25, 0)
	B.oval(0.15, 0.6, 1.1, C.leaf, 0.3, 1.55, 0, {rot = {0, 0, -35}})
	B.oval(0.15, 0.5, 0.9, C.leaf2, -0.28, 1.5, 0.05, {rot = {0, 0, 35}})
	B.eyes(0.15, -1.05, 0.5, 0.6)
	B.cheeks(-0.3, -1.1, 0.85)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.7, 0.35, 0.8, C.darkGreen, s * 0.6, -1.4, -0.2)
	end
end

DESIGNS.Brotossauro = function(B)
	B.oval(2.0, 1.8, 2.6, C.teal, 0, -0.3, 0.3, {main = true})
	B.ball(1.6, C.teal, 0, 0.7, -1.1, {main = true})
	B.oval(1.1, 0.8, 0.8, C.mint, 0, 0.45, -1.75)
	B.oval(0.8, 0.7, 1.8, C.teal, 0, -0.6, 1.7, {rot = {-15, 0, 0}, main = true})
	for i, z in ipairs({-0.2, 0.4, 1.0}) do
		B.oval(0.25, 0.8, 0.6, C.leaf, 0, 0.75 - i * 0.08, z, {rot = {0, 0, (i % 2 == 0) and 15 or -15}})
	end
	for _, x in ipairs({-0.6, 0.6}) do
		for _, z in ipairs({-0.4, 0.9}) do
			B.cyl(0.7, 0.5, C.darkGreen, x, -1.2, z)
		end
	end
	B.eyes(0.95, -1.75, 0.38, 0.42)
	B.cheeks(0.55, -1.85, 0.55)
end

DESIGNS.Cogumelao = function(B)
	B.cyl(1.8, 1.5, C.cream, 0, -0.6, 0)
	B.oval(3.2, 1.5, 3.2, C.purple, 0, 0.75, 0, {main = true})
	for _, p in ipairs({{0.8, 1.25, -0.6}, {-0.9, 1.15, 0.2}, {0.2, 1.45, 0.5}, {-0.3, 1.15, -1.1}, {1.1, 1.0, 0.6}}) do
		B.ball(0.45, C.white, p[1], p[2], p[3], {neon = true})
	end
	B.eyes(-0.4, -0.65, 0.33, 0.4)
	B.cheeks(-0.8, -0.72, 0.55)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.6, 0.3, 0.7, C.cream, s * 0.45, -1.55, -0.2)
	end
end

DESIGNS.ReiIpe = function(B)
	B.cyl(2.2, 1.2, C.brown, 0, -0.4, 0)
	for _, p in ipairs({{0, 1.1, 0, 2.2}, {0.9, 0.8, 0.2, 1.4}, {-0.9, 0.8, 0.1, 1.4}, {0, 0.9, 0.9, 1.4}, {0, 0.95, -0.75, 1.2}}) do
		B.ball(p[4], C.yellow, p[1], p[2], p[3], {main = true})
	end
	B.box(1.0, 0.25, 1.0, C.gold, 0, 2.25, 0, {mat = Enum.Material.Foil})
	for _, x in ipairs({-0.35, 0.35}) do
		for _, z in ipairs({-0.35, 0.35}) do
			B.box(0.22, 0.45, 0.22, C.gold, x, 2.55, z, {mat = Enum.Material.Foil, rot = {0, 45, 0}})
		end
	end
	B.ball(0.25, C.red, 0, 2.5, -0.5, {neon = true})
	B.eyes(-0.3, -0.55, 0.28, 0.38)
	for _, s in ipairs({-1, 1}) do
		B.cyl(0.9, 0.25, C.brown, s * 0.85, -0.35, 0, {rot = {0, 0, s * 35}})
	end
	emitter(B.core, {Color = ColorSequence.new(C.yellow), Size = NumberSequence.new(0.3 * B.u), Rate = 4,
		Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0.2, 0.5), SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, -1.5, 0), RotSpeed = NumberRange.new(-120, 120), LightEmission = 0.3})
end

DESIGNS.Pinguinho = function(B)
	B.oval(2.0, 2.6, 1.9, C.navy, 0, -0.2, 0, {main = true})
	B.oval(1.4, 2.0, 0.6, C.white, 0, -0.35, -0.72)
	B.oval(0.45, 0.25, 0.55, C.orange, 0, 0.4, -1.0)
	B.eyes(0.75, -0.82, 0.38, 0.4)
	B.cyl(0.35, 2.05, C.red, 0, 0.1, 0)
	B.box(0.4, 0.8, 0.15, C.red, 0.5, -0.35, -0.95, {rot = {0, 0, 10}})
	for _, s in ipairs({-1, 1}) do
		B.oval(0.3, 1.2, 0.7, C.navy, s * 1.0, -0.3, 0, {rot = {0, 0, s * 20}, main = true})
		B.oval(0.6, 0.25, 0.8, C.orange, s * 0.45, -1.5, -0.3)
	end
	B.cheeks(0.4, -0.9, 0.6)
end

DESIGNS.Gelatto = function(B)
	B.cyl(1.6, 1.1, C.cone, 0, -0.9, 0)
	B.ball(1.8, C.mint, 0, 0.1, 0, {main = true})
	B.ball(1.4, C.pink, 0, 1.05, 0)
	B.ball(0.45, C.red, 0, 1.85, 0)
	B.cyl(0.35, 0.08, C.darkGreen, 0.12, 2.1, 0, {rot = {0, 0, 70}})
	B.oval(0.3, 0.5, 0.3, C.mint, 0.55, -0.65, -0.45, {main = true})
	B.eyes(0.25, -0.75, 0.33, 0.38)
	B.cheeks(-0.1, -0.8, 0.6)
end

DESIGNS.Nevasco = function(B)
	B.oval(1.6, 1.4, 2.6, C.snow, 0, -0.4, 0.3, {main = true})
	B.ball(1.5, C.snow, 0, 0.55, -0.9, {main = true})
	B.oval(0.7, 0.55, 0.8, C.white, 0, 0.35, -1.6)
	B.ball(0.25, C.black, 0, 0.45, -2.0)
	for _, s in ipairs({-1, 1}) do
		B.wedge(0.3, 0.6, 0.35, C.snow, s * 0.45, 1.35, -0.85, {main = true})
	end
	B.eyes(0.75, -1.45, 0.33, 0.33)
	for i, z in ipairs({0, 0.6, 1.1}) do
		B.box(0.3, 0.9, 0.3, C.ice, (i % 2 == 0) and 0.2 or -0.2, 0.55, z, {neon = true, rot = {20, 0, (i % 2 == 0) and 15 or -15}})
	end
	B.oval(0.6, 0.6, 1.4, C.snow, 0, 0.0, 1.9, {rot = {-35, 0, 0}, main = true})
	for _, x in ipairs({-0.5, 0.5}) do
		for _, z in ipairs({-0.4, 1.0}) do
			B.cyl(0.9, 0.45, C.snow, x, -1.2, z)
		end
	end
end

DESIGNS.Glaciador = function(B)
	B.box(2.2, 2.0, 1.6, C.ice, 0, -0.1, 0, {main = true, mat = Enum.Material.Ice})
	B.box(1.3, 1.0, 1.1, C.ice, 0, 1.4, 0, {main = true, mat = Enum.Material.Ice})
	for _, s in ipairs({-1, 1}) do
		B.box(0.3, 0.18, 0.1, C.cyan, s * 0.3, 1.45, -0.56, {neon = true})
		B.box(0.7, 1.8, 0.7, C.ice, s * 1.5, -0.3, 0, {main = true, mat = Enum.Material.Ice})
		B.box(0.7, 0.7, 0.7, C.ice, s * 0.55, -1.4, 0, {mat = Enum.Material.Ice})
		B.box(0.35, 0.9, 0.35, C.cyan, s * 1.5, 0.9, 0, {neon = true, rot = {0, 45, s * 20}})
	end
	B.ball(0.6, C.cyan, 0, 0, -0.82, {neon = true})
end

DESIGNS.Brasinha = function(B)
	B.ball(2.4, C.ember, 0, -0.3, 0, {main = true})
	B.oval(0.5, 1.1, 0.5, C.yellow, 0, 1.2, 0, {neon = true})
	for _, s in ipairs({-1, 1}) do
		B.oval(0.4, 0.8, 0.4, C.fire, s * 0.45, 1.0, 0.1, {neon = true, rot = {0, 0, s * -25}})
		B.oval(0.5, 0.25, 0.6, C.darkBrown, s * 0.5, -1.45, -0.2)
	end
	B.oval(0.35, 0.7, 0.35, C.red, 0, 1.0, 0.45, {neon = true, rot = {25, 0, 0}})
	B.eyes(0.0, -1.0, 0.45, 0.55)
	B.cheeks(-0.4, -1.05, 0.8)
end

DESIGNS.Fagulho = function(B)
	B.oval(1.5, 1.4, 2.3, C.orange, 0, -0.5, 0.3, {main = true})
	B.ball(1.5, C.orange, 0, 0.45, -0.8, {main = true})
	B.oval(0.7, 0.5, 0.7, C.white, 0, 0.25, -1.45)
	B.ball(0.2, C.black, 0, 0.35, -1.8)
	for _, s in ipairs({-1, 1}) do
		B.wedge(0.35, 0.7, 0.35, C.orange, s * 0.45, 1.3, -0.75, {main = true})
		B.ball(0.2, C.black, s * 0.45, 1.65, -0.75)
	end
	B.eyes(0.6, -1.4, 0.33, 0.33)
	B.oval(0.9, 0.9, 1.8, C.orange, 0, 0.2, 1.8, {rot = {-40, 0, 0}, main = true})
	local tip = B.oval(0.7, 0.7, 0.8, C.yellow, 0, 0.85, 2.4, {neon = true})
	local f = Instance.new("Fire")
	f.Size = 2 * B.u
	f.Heat = 3
	f.Color = C.orange
	f.SecondaryColor = C.yellow
	f.Parent = tip
	for _, x in ipairs({-0.45, 0.45}) do
		for _, z in ipairs({-0.3, 0.9}) do
			B.cyl(0.6, 0.35, C.darkBrown, x, -1.25, z)
		end
	end
end

DESIGNS.Vulcano = function(B)
	B.oval(3.0, 1.7, 3.0, C.shell, 0, -0.2, 0.2, {main = true})
	B.cyl(0.3, 3.1, C.darkBrown, 0, -0.85, 0.2)
	B.cyl(0.9, 1.0, C.rock, 0, 0.85, 0.2)
	local crater = B.ball(0.7, C.lava, 0, 1.3, 0.2, {neon = true})
	emitter(crater, {Texture = TEX_SMOKE, Color = ColorSequence.new(rgb(70, 65, 65)), Size = NumberSequence.new(0.5 * B.u, 1.6 * B.u),
		Rate = 3, Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(1, 2), LightEmission = 0,
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(10, 10)})
	B.ball(1.1, C.green, 0, -0.3, -1.75)
	B.eyes(-0.15, -2.2, 0.25, 0.3)
	for _, x in ipairs({-1.1, 1.1}) do
		for _, z in ipairs({-0.7, 1.0}) do
			B.oval(0.7, 0.5, 0.8, C.green, x, -1.05, z)
		end
	end
end

DESIGNS.Fenixa = function(B)
	B.oval(1.6, 1.7, 2.0, C.phoenix, 0, -0.2, 0.2, {main = true})
	B.ball(1.2, C.phoenix, 0, 0.95, -0.6, {main = true})
	B.oval(0.35, 0.3, 0.6, C.yellow, 0, 0.85, -1.3)
	B.oval(0.2, 0.8, 0.5, C.yellow, 0, 1.65, -0.5, {neon = true, rot = {-20, 0, 0}})
	B.eyes(1.05, -1.1, 0.28, 0.3)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.25, 1.0, 2.0, C.orange, s * 1.1, 0.3, 0.3, {neon = true, rot = {0, 0, s * -40}})
	end
	for _, ry in ipairs({-15, 0, 15}) do
		B.oval(0.3, 0.3, 1.6, C.yellow, 0, -0.3, 1.6, {neon = true, rot = {-25, ry, 0}})
	end
	emitter(B.core, {Texture = TEX_FIRE, Color = ColorSequence.new(C.orange, C.red), Size = NumberSequence.new(0.5 * B.u, 0),
		Rate = 10, Lifetime = NumberRange.new(0.4, 0.8), Speed = NumberRange.new(0.5, 1.5), LightEmission = 1,
		EmissionDirection = Enum.NormalId.Back})
end

DESIGNS.BotoRosa = function(B)
	B.oval(1.7, 1.5, 3.0, C.bot, 0, 0, 0.2, {main = true})
	B.oval(0.5, 0.45, 1.1, C.bot2, 0, -0.1, -1.6)
	B.ball(1.1, C.bot, 0, 0.35, -0.9, {main = true})
	B.wedge(0.2, 0.6, 0.8, C.bot2, 0, 0.85, 0.4)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.2, 0.4, 0.9, C.bot2, s * 0.9, -0.35, -0.3, {rot = {0, s * 30, s * 30}})
	end
	B.oval(1.3, 0.15, 0.6, C.bot2, 0, 0, 1.85)
	B.eyes(0.25, -1.15, 0.5, 0.3)
	B.cheeks(-0.05, -1.25, 0.6)
	B.ball(4.2, C.water, 0, 0, 0.1, {transp = 0.78, mat = Enum.Material.Glass})
end

DESIGNS.Curupira = function(B)
	B.oval(1.2, 1.4, 1.0, C.skin, 0, -0.3, 0)
	B.ball(1.3, C.skin, 0, 0.75, 0)
	B.oval(1.4, 0.9, 1.3, C.hair, 0, 1.3, 0.1, {main = true, neon = true})
	for _, p in ipairs({{0, 1.85, 0.1}, {-0.45, 1.7, 0.2}, {0.45, 1.7, 0.2}, {0, 1.6, 0.6}}) do
		B.oval(0.35, 0.8, 0.35, C.orange, p[1], p[2], p[3], {neon = true})
	end
	B.eyes(0.8, -0.6, 0.25, 0.3)
	B.cyl(0.5, 1.35, C.leaf, 0, -0.6, 0)
	for _, s in ipairs({-1, 1}) do
		B.cyl(0.6, 0.3, C.skin, s * 0.25, -1.15, 0)
		-- pés virados para trás (a lenda!)
		B.oval(0.35, 0.25, 0.75, C.skin, s * 0.25, -1.45, 0.3)
	end
end

DESIGNS.Iara = function(B)
	B.oval(1.1, 1.0, 2.4, C.teal, 0, -0.6, 0.5, {main = true, rot = {-20, 0, 0}})
	B.oval(1.4, 0.15, 0.6, C.mint, 0, -0.95, 1.75)
	B.oval(1.1, 1.2, 0.9, C.teal, 0, 0.2, -0.2, {main = true})
	B.ball(1.1, C.skin, 0, 1.05, -0.25)
	B.oval(1.3, 1.6, 1.0, C.darkGreen, 0, 0.85, 0.15)
	B.oval(0.5, 0.3, 0.2, C.pearl, 0, 1.62, -0.5, {neon = true})
	B.eyes(1.1, -0.75, 0.22, 0.26)
end

DESIGNS.Boitata = function(B)
	local segs = {{0, 0.3, -1.2, 1.5}, {0.4, -0.1, -0.2, 1.3}, {-0.3, -0.4, 0.7, 1.2}, {0.2, -0.6, 1.5, 1.0}, {-0.1, -0.7, 2.2, 0.8}}
	for _, s in ipairs(segs) do
		B.ball(s[4], C.blueFire, s[1], s[2], s[3], {main = true, neon = true})
		B.oval(0.3, 0.6, 0.3, C.cyan, s[1], s[2] + s[4] * 0.5, s[3], {neon = true})
	end
	B.glowEyes(0.55, -1.85, 0.35, 0.45, rgb(255, 240, 120))
	local f = Instance.new("Fire")
	f.Size = 3 * B.u
	f.Heat = 4
	f.Color = C.blueFire
	f.SecondaryColor = C.cyan
	f.Parent = B.core
end

DESIGNS.Mapinguari = function(B)
	B.oval(2.6, 2.8, 2.2, C.fur, 0, -0.1, 0, {main = true})
	B.ball(1.6, C.fur, 0, 1.5, -0.1, {main = true})
	-- um olho só na testa e a boca na barriga (a lenda!)
	B.ball(0.7, C.white, 0, 1.65, -0.8)
	B.ball(0.4, C.red, 0, 1.65, -1.05, {neon = true})
	B.oval(1.2, 0.6, 0.25, C.black, 0, -0.2, -1.05)
	for _, x in ipairs({-0.4, -0.13, 0.13, 0.4}) do
		B.box(0.15, 0.2, 0.1, C.white, x, 0.0, -1.12)
		B.box(0.15, 0.2, 0.1, C.white, x, -0.4, -1.12)
	end
	for _, s in ipairs({-1, 1}) do
		B.oval(0.7, 1.8, 0.7, C.fur, s * 1.5, -0.2, -0.2, {rot = {0, 0, s * 15}, main = true})
		B.wedge(0.15, 0.4, 0.3, C.white, s * 1.65, -1.15, -0.4)
		B.oval(0.8, 0.8, 0.8, C.fur, s * 0.6, -1.4, 0)
	end
end

------------------------------------------------------------------
-- Deserto
------------------------------------------------------------------
DESIGNS.Cactinho = function(B)
	B.cyl(0.4, 1.8, C.terracotta, 0, -1.35, 0)
	B.cyl(2.0, 1.6, C.cactus, 0, -0.4, 0, {main = true})
	B.ball(1.6, C.cactus, 0, 0.6, 0, {main = true})
	for _, s in ipairs({-1, 1}) do
		B.cyl(0.7, 0.5, C.cactus, s * 1.0, -0.2, 0, {rot = {0, 0, 0}, main = true})
		B.cyl(0.8, 0.5, C.cactus, s * 1.3, 0.2, 0, {main = true})
		B.ball(0.5, C.cactus, s * 1.3, 0.6, 0, {main = true})
	end
	for _, p in ipairs({{0.5, 0.2, -0.75}, {-0.55, -0.6, -0.72}, {0.6, -0.9, -0.7}, {-0.3, 0.9, -0.6}}) do
		B.ball(0.12, C.white, p[1], p[2], p[3])
	end
	B.ball(0.6, C.pink, 0, 1.45, 0, {neon = true})
	B.eyes(0.1, -0.75, 0.32, 0.4)
	B.cheeks(-0.25, -0.8, 0.55)
end

DESIGNS.Escorpix = function(B)
	B.oval(1.8, 0.9, 2.2, C.sandRed, 0, -0.8, 0.2, {main = true})
	B.ball(1.0, C.sandRed, 0, -0.6, -1.1, {main = true})
	for _, s in ipairs({-1, 1}) do
		B.oval(0.4, 0.3, 1.0, C.sandRed, s * 0.8, -0.8, -1.3, {rot = {0, s * 25, 0}})
		B.oval(0.7, 0.45, 0.8, C.sandRed, s * 1.15, -0.7, -1.95, {main = true})
		B.wedge(0.25, 0.3, 0.5, C.darkBrown, s * 1.3, -0.7, -2.4)
		for i, z in ipairs({-0.3, 0.2, 0.7}) do
			B.cyl(0.9, 0.15, C.darkBrown, s * 1.05, -1.1, z, {rot = {0, 0, s * 40}})
		end
	end
	local tail = {{0, -0.3, 1.3, 0.7}, {0, 0.35, 1.6, 0.6}, {0, 1.0, 1.4, 0.55}, {0, 1.4, 0.9, 0.5}}
	for _, t in ipairs(tail) do
		B.ball(t[4], C.sandRed, t[1], t[2], t[3], {main = true})
	end
	B.wedge(0.3, 0.6, 0.4, C.yellow, 0, 1.35, 0.5, {neon = true, rot = {180, 0, 0}})
	B.eyes(-0.4, -1.5, 0.22, 0.28)
end

DESIGNS.Camelao = function(B)
	B.oval(1.6, 1.4, 2.8, C.camel, 0, -0.2, 0.2, {main = true})
	B.ball(1.2, C.camel, 0, 0.6, -0.2, {main = true})
	B.ball(1.2, C.camel, 0, 0.6, 0.8, {main = true})
	B.box(1.5, 0.15, 1.6, C.red, 0, 0.2, 0.3)
	B.oval(0.6, 1.4, 0.6, C.camel, 0, 0.5, -1.35, {rot = {-30, 0, 0}, main = true})
	B.oval(0.8, 0.7, 1.1, C.camel, 0, 1.25, -1.8, {main = true})
	B.eyes(1.4, -2.15, 0.25, 0.25)
	for _, x in ipairs({-0.5, 0.5}) do
		for _, z in ipairs({-0.6, 1.0}) do
			B.cyl(1.4, 0.35, C.camel, x, -1.3, z)
		end
	end
	B.cyl(0.6, 0.15, C.camel, 0, -0.1, 1.6, {rot = {30, 0, 90}})
end

DESIGNS.Faraonix = function(B)
	B.oval(1.6, 1.2, 2.6, C.sand, 0, -0.7, 0.4, {main = true})
	B.ball(1.5, C.sand, 0, 0.5, -0.8, {main = true})
	for _, s in ipairs({-1, 1}) do
		B.box(0.35, 1.7, 0.9, C.gold, s * 0.8, 0.1, -0.7, {mat = Enum.Material.Foil})
		B.box(0.37, 0.25, 0.92, C.blueStripe, s * 0.8, 0.4, -0.7)
		B.box(0.37, 0.25, 0.92, C.blueStripe, s * 0.8, -0.1, -0.7)
		B.oval(0.6, 0.4, 1.0, C.sand, s * 0.5, -1.2, -1.2, {main = true})
	end
	B.box(1.4, 0.35, 1.2, C.gold, 0, 1.25, -0.75, {mat = Enum.Material.Foil})
	B.ball(0.3, C.gold, 0, 1.4, -1.4, {neon = true})
	B.eyes(0.6, -1.4, 0.32, 0.36)
	B.oval(0.3, 0.3, 1.4, C.sand, 0, -0.4, 1.8, {rot = {-40, 0, 0}, main = true})
end

DESIGNS.Saci = function(B)
	-- redemoinho
	for i, d in ipairs({3.2, 2.6, 2.0}) do
		B.cyl(0.25, d, C.sand, 0, -1.4 + i * 0.25, 0, {transp = 0.55})
	end
	B.cyl(1.0, 0.35, C.sacisSkin, 0, -0.9, 0)
	B.oval(1.1, 1.3, 0.9, C.red, 0, -0.1, 0, {main = true})
	B.ball(1.2, C.sacisSkin, 0, 1.0, 0)
	B.oval(1.3, 0.6, 1.3, C.red, 0, 1.6, 0.05, {main = true, neon = true})
	B.ball(0.45, C.red, 0.4, 2.0, 0.3, {main = true, neon = true})
	B.cyl(0.6, 0.15, C.darkBrown, 0.35, 0.75, -0.7, {rot = {0, 0, 0}})
	B.ball(0.3, C.darkBrown, 0.7, 0.85, -0.7)
	B.eyes(1.1, -0.5, 0.24, 0.3)
end

------------------------------------------------------------------
-- Igarapé
------------------------------------------------------------------
DESIGNS.Sapinho = function(B)
	B.oval(2.2, 1.5, 2.0, C.frog, 0, -0.6, 0, {main = true})
	B.oval(1.6, 1.0, 0.8, C.frogBelly, 0, -0.8, -0.65)
	for _, s in ipairs({-1, 1}) do
		B.ball(0.85, C.frog, s * 0.5, 0.2, -0.35, {main = true})
		B.oval(0.8, 0.5, 1.4, C.frog, s * 1.0, -1.15, 0.4, {main = true})
		B.ball(0.25, C.darkGreen, s * 0.6, -0.2, 0.4)
	end
	B.eyes(0.3, -0.72, 0.5, 0.55)
	B.box(1.0, 0.08, 0.1, C.darkGreen, 0, -0.5, -0.98)
	B.cheeks(-0.45, -0.92, 0.7)
end

DESIGNS.Tracaja = function(B)
	B.oval(2.6, 1.3, 2.8, C.darkShell, 0, -0.5, 0.2, {main = true})
	B.cyl(0.25, 2.7, C.greyHead, 0, -1.05, 0.2)
	B.ball(1.0, C.greyHead, 0, -0.5, -1.6)
	for _, p in ipairs({{0.25, -0.2, -1.95}, {-0.25, -0.2, -1.95}, {0, -0.05, -1.8}}) do
		B.ball(0.22, C.yellow, p[1], p[2], p[3], {neon = true})
	end
	B.eyes(-0.45, -2.0, 0.25, 0.28)
	for _, x in ipairs({-1.0, 1.0}) do
		for _, z in ipairs({-0.6, 1.0}) do
			B.oval(0.6, 0.4, 0.8, C.greyHead, x, -1.1, z)
		end
	end
end

DESIGNS.Pirarucu = function(B)
	B.oval(1.4, 1.6, 3.6, C.pirarucu, 0, 0, 0, {main = true})
	B.oval(1.42, 1.5, 1.6, C.red, 0, 0, 1.0)
	B.oval(0.3, 1.5, 1.0, C.red, 0, 0, 2.1, {neon = true})
	B.oval(0.2, 0.8, 1.2, C.red, 0, 0.8, 0.8)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.15, 0.5, 0.8, C.pirarucu, s * 0.7, -0.4, -0.5, {rot = {0, s * 20, s * 20}})
	end
	B.eyes(0.25, -1.45, 0.45, 0.35)
	B.box(0.7, 0.08, 0.1, C.black, 0, -0.25, -1.75)
end

DESIGNS.Ariranha = function(B)
	B.oval(1.4, 1.4, 2.6, C.otter, 0, -0.6, 0.3, {main = true})
	B.ball(1.3, C.otter, 0, 0.5, -0.8, {main = true})
	B.oval(0.9, 0.8, 0.5, C.cream, 0, -0.1, -1.0)
	B.oval(0.6, 0.45, 0.6, C.cream, 0, 0.35, -1.35)
	B.ball(0.25, C.black, 0, 0.5, -1.65)
	B.oval(0.6, 0.3, 2.0, C.otter, 0, -0.9, 2.0, {rot = {-10, 0, 0}, main = true})
	B.box(0.9, 0.3, 0.9, C.gold, 0, 1.2, -0.8, {mat = Enum.Material.Foil})
	for _, x in ipairs({-0.3, 0, 0.3}) do
		B.box(0.15, 0.35, 0.15, C.gold, x, 1.45, -1.15, {mat = Enum.Material.Foil})
	end
	for _, s in ipairs({-1, 1}) do
		B.box(0.6, 0.04, 0.04, C.white, s * 0.45, 0.35, -1.5)
		B.oval(0.5, 0.4, 0.6, C.otter, s * 0.45, -1.3, -0.5)
		B.ball(0.35, C.otter, s * 0.55, 1.05, -0.6, {main = true})
	end
	B.eyes(0.7, -1.3, 0.3, 0.3)
end

DESIGNS.Boiuna = function(B)
	local segs = {{0, 0.4, -1.3, 1.6}, {0.5, 0, -0.3, 1.4}, {-0.4, -0.3, 0.6, 1.3}, {0.3, -0.5, 1.4, 1.1}, {-0.2, -0.6, 2.1, 0.9}, {0.1, -0.7, 2.7, 0.7}}
	for _, sg in ipairs(segs) do
		B.ball(sg[4], C.serpent, sg[1], sg[2], sg[3], {main = true})
		B.oval(sg[4] * 0.7, sg[4] * 0.3, sg[4] * 0.6, C.neonGreen, sg[1], sg[2] - sg[4] * 0.38, sg[3], {neon = true})
	end
	B.glowEyes(0.65, -2.0, 0.4, 0.45, C.neonGreen)
	B.wedge(0.2, 0.15, 0.6, C.red, 0, 0.1, -2.3, {neon = true})
end

------------------------------------------------------------------
-- Reino de Cristal
------------------------------------------------------------------
DESIGNS.Cristalito = function(B)
	B.ball(2.4, C.crystal, 0, -0.3, 0, {main = true, mat = Enum.Material.Glass, transp = 0.1})
	for _, p in ipairs({{0, 1.2, 0, 0}, {0.6, 0.95, 0.3, -25}, {-0.6, 0.95, 0.2, 25}, {0.1, 0.85, 0.7, 0}}) do
		B.box(0.5, 1.2, 0.5, C.cyan, p[1], p[2], p[3], {neon = true, rot = {0, 45, p[4]}})
	end
	B.eyes(0.0, -1.0, 0.45, 0.5)
	B.cheeks(-0.4, -1.05, 0.75)
end

DESIGNS.Morcegao = function(B)
	B.ball(1.6, C.bat, 0, 0, 0, {main = true})
	for _, s in ipairs({-1, 1}) do
		B.wedge(0.35, 0.8, 0.4, C.bat, s * 0.45, 0.95, 0, {main = true})
		B.oval(0.15, 1.3, 2.3, C.bat, s * 1.6, 0.2, 0.1, {rot = {0, 90, s * 25}, main = true})
		B.box(0.25, 0.7, 0.25, C.cyan, s * 2.6, 0.6, 0.1, {neon = true, rot = {0, 0, s * 30}})
		B.wedge(0.1, 0.2, 0.1, C.white, s * 0.15, -0.45, -0.72, {rot = {180, 0, 0}})
	end
	B.eyes(0.2, -0.65, 0.3, 0.38)
end

DESIGNS.Cristalicornio = function(B)
	B.oval(1.4, 1.4, 2.4, C.white, 0, -0.4, 0.3, {main = true})
	B.oval(0.9, 1.0, 1.3, C.white, 0, 0.75, -1.1, {main = true, rot = {20, 0, 0}})
	for i, d in ipairs({0.4, 0.3, 0.2, 0.1}) do
		B.cyl(0.35, d, C.cyan, 0, 1.35 + i * 0.3, -1.35 - i * 0.08, {neon = true})
	end
	local mane = {C.pink, C.crystal, C.cyan}
	for i = 1, 3 do
		B.oval(0.35, 0.8, 0.5, mane[i], 0, 0.9 - i * 0.2, -0.6 + i * 0.25, {neon = true})
	end
	B.oval(0.5, 0.5, 1.4, C.crystal, 0, -0.2, 1.7, {neon = true, rot = {-30, 0, 0}})
	for _, x in ipairs({-0.45, 0.45}) do
		for _, z in ipairs({-0.4, 0.9}) do
			B.cyl(1.0, 0.35, C.white, x, -1.3, z)
		end
	end
	B.eyes(0.85, -1.65, 0.3, 0.28)
end

DESIGNS.DragaoPrisma = function(B)
	B.oval(1.6, 1.6, 2.6, C.prism, 0, -0.2, 0.2, {main = true})
	B.ball(1.3, C.prism, 0, 0.9, -1.2, {main = true})
	B.oval(0.8, 0.6, 0.9, C.prism, 0, 0.7, -1.95, {main = true})
	for _, s in ipairs({-1, 1}) do
		B.wedge(0.25, 0.7, 0.4, C.cyan, s * 0.35, 1.7, -1.0, {neon = true, rot = {-25, 0, 0}})
		B.oval(0.15, 1.6, 2.6, C.cyan, s * 1.6, 0.6, 0.3, {neon = true, transp = 0.35, rot = {0, 90, s * 30}})
	end
	for i, z in ipairs({-0.4, 0.2, 0.8}) do
		B.box(0.3, 0.7, 0.3, C.cyan, 0, 0.75, z, {neon = true, rot = {0, 45, 0}})
	end
	for i, t in ipairs({{0, -0.4, 1.6, 0.8}, {0, -0.5, 2.2, 0.6}, {0, -0.55, 2.7, 0.45}}) do
		B.ball(t[4], C.prism, t[1], t[2], t[3], {main = true})
	end
	B.eyes(1.0, -1.75, 0.35, 0.32)
end

DESIGNS.Matinta = function(B)
	B.oval(1.6, 2.0, 1.5, C.owl, 0, -0.2, 0, {main = true})
	B.oval(1.4, 1.1, 0.4, C.owlFace, 0, 0.4, -0.6)
	B.glowEyes(0.5, -0.78, 0.32, 0.5, C.yellow)
	B.wedge(0.25, 0.35, 0.3, C.orange, 0, 0.15, -0.85, {rot = {180, 0, 0}})
	for _, s in ipairs({-1, 1}) do
		B.wedge(0.25, 0.6, 0.3, C.owl, s * 0.5, 1.0, -0.2, {main = true})
		B.oval(0.25, 1.4, 1.0, C.owl, s * 0.9, -0.2, 0.1, {rot = {0, 0, s * 15}, main = true})
	end
	B.oval(1.7, 0.9, 1.6, C.purple, 0, -0.3, 0.15, {neon = false})
	B.cheeks(0.05, -0.8, 0.5)
end

------------------------------------------------------------------
-- Montarias (originais)
------------------------------------------------------------------
DESIGNS.Uirapuru = function(B)
	local blue, light, gold = rgb(40, 110, 220), rgb(170, 230, 255), rgb(255, 180, 70)
	B.oval(2.2, 1.8, 3.0, blue, 0, -0.3, 0.2, {main = true})
	B.oval(1.6, 1.2, 2.0, light, 0, -0.65, -0.1)
	B.ball(1.4, blue, 0, 0.7, -1.5, {main = true})
	B.oval(0.3, 0.3, 0.9, gold, 0, 0.55, -2.3)
	for i, z in ipairs({-1.25, -0.95, -0.65}) do
		B.oval(0.18, 0.9 - i * 0.12, 0.4, C.cyan, 0, 1.45 + (3 - i) * 0.05, z, {neon = true, rot = {-25 - i * 10, 0, 0}})
	end
	B.eyes(0.85, -2.05, 0.32, 0.32)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.22, 1.1, 3.0, blue, s * 1.6, 0.35, 0.2, {rot = {0, 0, s * -25}, main = true, wing = s})
		B.oval(0.16, 0.9, 2.8, C.cyan, s * 2.7, 0.85, 0.4, {rot = {0, 0, s * -35}, neon = true, wing = s})
		B.oval(0.12, 0.6, 2.2, light, s * 3.5, 1.35, 0.55, {rot = {0, 0, s * -45}, neon = true, wing = s})
		B.cyl(0.6, 0.18, gold, s * 0.45, -1.35, 0.1)
	end
	for _, ry in ipairs({-18, 0, 18}) do
		B.oval(0.25, 0.25, 3.2, (ry == 0) and C.white or C.cyan, 0, -0.1, 2.6, {neon = true, rot = {-12, ry, 0}})
	end
	emitter(B.core, {Color = ColorSequence.new(C.cyan, C.white), Size = NumberSequence.new(0.5 * B.u, 0), Rate = 14,
		Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(1, 3), LightEmission = 1, EmissionDirection = Enum.NormalId.Back,
		SpreadAngle = Vector2.new(25, 25)})
end

DESIGNS.OncaSombria = function(B)
	local dark, muzzle, wing, glow = rgb(35, 30, 45), rgb(70, 62, 80), rgb(85, 45, 140), rgb(200, 120, 255)
	B.oval(1.8, 1.6, 3.2, dark, 0, -0.4, 0.3, {main = true})
	B.ball(1.6, dark, 0, 0.4, -1.5, {main = true})
	B.oval(0.9, 0.6, 0.7, muzzle, 0, 0.15, -2.15)
	B.ball(0.25, C.black, 0, 0.35, -2.5)
	B.glowEyes(0.65, -2.15, 0.35, 0.3, glow)
	for _, s in ipairs({-1, 1}) do
		B.ball(0.5, dark, s * 0.55, 1.15, -1.35, {main = true})
		B.ball(0.25, glow, s * 0.55, 1.15, -1.55, {neon = true})
	end
	for _, p in ipairs({{0.6, -0.1, -0.4}, {-0.55, 0, 0.2}, {0.5, 0.05, 0.9}, {-0.4, -0.1, 1.3}, {0, 0.35, 0.5}, {0.75, -0.5, 0.3}, {-0.75, -0.5, 0.8}}) do
		B.oval(0.35, 0.3, 0.35, glow, p[1], p[2], p[3], {neon = true})
	end
	for _, x in ipairs({-0.6, 0.6}) do
		for _, z in ipairs({-0.7, 1.2}) do
			B.cyl(1.2, 0.5, dark, x, -1.3, z)
			B.oval(0.6, 0.3, 0.7, muzzle, x, -1.9, z - 0.15)
		end
	end
	B.oval(0.35, 0.35, 2.4, dark, 0, -0.1, 2.6, {rot = {-20, 0, 0}, main = true})
	B.ball(0.5, glow, 0, 0.35, 3.75, {neon = true})
	for _, s in ipairs({-1, 1}) do
		for i = 1, 3 do
			B.oval(0.18, 1.0, 2.8 - i * 0.4, wing, s * (1.2 + i * 0.75), 0.4 + i * 0.35, 0.2 + i * 0.15, {rot = {0, 0, s * -(20 + i * 8)}, main = true, wing = s})
			B.oval(0.1, 0.3, 2.6 - i * 0.4, glow, s * (1.25 + i * 0.75), 0.0 + i * 0.35, 0.25 + i * 0.15, {rot = {0, 0, s * -(20 + i * 8)}, neon = true, wing = s})
		end
	end
	emitter(B.core, {Color = ColorSequence.new(glow), Size = NumberSequence.new(0.4 * B.u, 0), Rate = 10,
		Lifetime = NumberRange.new(0.8, 1.4), Speed = NumberRange.new(0.5, 2), LightEmission = 1, SpreadAngle = Vector2.new(180, 180)})
end

------------------------------------------------------------------
-- Modelos 3D: se existir ReplicatedStorage.Modelos3D.<id>, usa o modelo
-- (atributo opcional "Giro" no modelo = graus para virar de frente)
------------------------------------------------------------------
local ReplicatedStorageV = game:GetService("ReplicatedStorage")

local function attachModel(core, id, fitSize, bottomY, mutation)
	local folder = ReplicatedStorageV:FindFirstChild("Modelos3D")
	local src = folder and folder:FindFirstChild(id)
	if not src then
		return false
	end
	local m = src:Clone()
	if m:IsA("BasePart") then
		local holder = Instance.new("Model")
		m.Parent = holder
		m = holder
	end
	-- limpa scripts, humanoides e juntas antigas
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Humanoid") or d:IsA("AnimationController") or d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("ClickDetector") or d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
	-- escala pelo maior lado
	local _, ext = m:GetBoundingBox()
	local biggest = math.max(ext.X, ext.Y, ext.Z)
	if biggest > 0 then
		pcall(function()
			m:ScaleTo(m:GetScale() * fitSize / biggest)
		end)
	end
	local bbCF, bbExt = m:GetBoundingBox()
	local pivotToBox = m:GetPivot():ToObjectSpace(bbCF)
	local yaw = math.rad(src:GetAttribute("Giro") or 0)
	local target = core.CFrame * CFrame.new(0, bottomY + bbExt.Y / 2, 0) * CFrame.Angles(0, yaw, 0)
	m:PivotTo(target * pivotToBox:Inverse())

	local look = MUTATION_LOOK[mutation.name]
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Massless = true
			if mutation.name ~= "Normal" and mutation.name ~= "Chefão" and mutation.color then
				p.Color = p.Color:Lerp(mutation.color, 0.65)
				if look then
					p.Material = look.mat
				end
				p:SetAttribute("Main", true)
				local sa = p:FindFirstChildOfClass("SurfaceAppearance")
				if sa then
					sa:Destroy() -- deixa a cor da mutação aparecer
				end
			end
			local w = Instance.new("Weld")
			w.Part0 = core
			w.Part1 = p
			w.C0 = core.CFrame:ToObjectSpace(p.CFrame)
			w.Parent = p
			-- peças com "Asa"/"Wing" no nome batem as asas
			local lower = string.lower(p.Name)
			if string.find(lower, "asa") or string.find(lower, "wing") then
				p:SetAttribute("Wing", (w.C0.Position.X < 0) and -1 or 1)
			end
			p.Parent = core
		end
	end
	m:Destroy()
	return true
end

------------------------------------------------------------------
-- Montagem
------------------------------------------------------------------
------------------------------------------------------------------
-- Pantanal Selvagem
------------------------------------------------------------------
local P = {
	capi = rgb(150, 105, 65), capiDark = rgb(110, 75, 45), tuiuiu = rgb(245, 245, 245), tuiuiuNeck = rgb(30, 30, 35),
	tuiuiuRed = rgb(215, 40, 40), arara = rgb(40, 90, 210), araraLight = rgb(80, 140, 240), araraYellow = rgb(255, 210, 40),
	jacare = rgb(85, 105, 60), jacareBelly = rgb(225, 205, 110), onca = rgb(235, 175, 70), oncaSpot = rgb(45, 30, 20),
	sucuri = rgb(75, 95, 45), sucuriSpot = rgb(35, 40, 25), sucuriBelly = rgb(215, 200, 120), minhoca = rgb(170, 95, 90),
	minhocaRing = rgb(130, 65, 60), mud = rgb(95, 70, 45),
}

DESIGNS.Capivarinha = function(B)
	B.oval(1.8, 1.4, 2.4, P.capi, 0, -0.5, 0.2, {main = true})
	B.oval(1.2, 1.1, 1.3, P.capi, 0, 0.1, -1.1, {main = true})
	B.box(1.0, 0.8, 0.5, P.capiDark, 0, -0.05, -1.7)
	B.ball(0.18, C.black, -0.25, 0.1, -1.95)
	B.ball(0.18, C.black, 0.25, 0.1, -1.95)
	for _, s in ipairs({-1, 1}) do
		B.ball(0.35, P.capiDark, s * 0.45, 0.75, -0.9)
		B.cyl(0.6, 0.4, P.capiDark, s * 0.55, -1.25, -0.6)
		B.cyl(0.6, 0.4, P.capiDark, s * 0.55, -1.25, 0.9)
	end
	B.eyes(0.45, -1.45, 0.35, 0.28)
	B.cheeks(0.05, -1.6, 0.45)
	-- passarinho amigo na cabeça
	B.ball(0.45, C.yellow, 0, 0.85, -0.9)
	B.wedge(0.12, 0.1, 0.2, C.orange, 0, 0.85, -1.2)
end

DESIGNS.Tuiuiu = function(B)
	B.oval(1.5, 1.3, 1.9, P.tuiuiu, 0, -0.2, 0.3, {main = true})
	B.cyl(1.3, 0.45, P.tuiuiuNeck, 0, 0.75, -0.3)
	B.box(0.6, 0.35, 0.5, P.tuiuiuRed, 0, 0.3, -0.45)
	B.ball(0.8, P.tuiuiuNeck, 0, 1.55, -0.35)
	B.wedge(0.25, 0.3, 1.6, P.tuiuiuNeck, 0, 1.35, -1.35, {rot = {-12, 0, 0}})
	for _, s in ipairs({-1, 1}) do
		B.oval(0.25, 1.0, 1.7, P.tuiuiu, s * 0.85, -0.05, 0.3, {main = true, wing = s})
		B.oval(0.2, 0.5, 0.9, P.tuiuiuNeck, s * 0.88, -0.2, 0.95, {wing = s})
		B.cyl(1.3, 0.14, P.tuiuiuNeck, s * 0.3, -1.45, 0.3)
	end
	B.eyes(1.65, -0.65, 0.22, 0.22)
end

DESIGNS.AraraAzul = function(B)
	B.oval(1.3, 1.7, 1.3, P.arara, 0, -0.2, 0, {main = true})
	B.ball(1.15, P.arara, 0, 1.0, -0.2, {main = true})
	B.ball(0.5, P.araraYellow, -0.3, 1.0, -0.65)
	B.ball(0.5, P.araraYellow, 0.3, 1.0, -0.65)
	B.oval(0.45, 0.6, 0.45, C.black, 0, 0.75, -0.8, {rot = {20, 0, 0}})
	B.oval(0.6, 0.35, 0.5, P.araraYellow, 0, 0.45, -0.55)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.25, 1.4, 1.0, P.araraLight, s * 0.75, -0.1, 0.1, {main = true, wing = s})
		B.oval(0.2, 0.3, 0.3, C.black, s * 0.3, -1.15, -0.1)
	end
	B.oval(0.35, 0.25, 2.0, P.arara, 0, -0.9, 1.1, {rot = {-35, 0, 0}, main = true})
	B.eyes(1.15, -0.72, 0.28, 0.24)
end

DESIGNS.Jacare = function(B)
	B.oval(1.8, 0.9, 2.6, P.jacare, 0, -0.9, 0.3, {main = true})
	B.oval(1.4, 0.4, 2.0, P.jacareBelly, 0, -1.25, 0.2)
	B.box(1.2, 0.55, 1.8, P.jacare, 0, -0.75, -1.6, {main = true})
	B.box(1.15, 0.2, 1.6, P.jacareBelly, 0, -1.05, -1.65)
	B.oval(0.9, 0.5, 2.2, P.jacare, 0, -0.95, 2.2, {rot = {-8, 0, 0}, main = true})
	for i = -1, 2 do
		B.wedge(0.25, 0.3, 0.4, P.jacare:Lerp(C.black, 0.3), 0, -0.35, i * 0.6, {main = true})
	end
	for _, s in ipairs({-1, 1}) do
		B.ball(0.55, P.jacare, s * 0.35, -0.4, -1.05, {main = true})
		for _, z in ipairs({-0.6, 1.0}) do
			B.oval(0.45, 0.4, 0.6, P.jacare, s * 1.0, -1.25, z)
		end
		for k = 0, 3 do
			B.wedge(0.1, 0.15, 0.12, C.white, s * 0.55, -0.95, -2.3 + k * 0.35, {rot = {180, 0, 0}})
		end
	end
	B.eyes(-0.25, -1.1, 0.35, 0.3)
	-- papo amarelo
	B.oval(0.8, 0.3, 0.6, P.jacareBelly, 0, -1.1, -0.9, {neon = false})
end

DESIGNS.OncaPintada = function(B)
	B.oval(1.6, 1.4, 2.6, P.onca, 0, -0.5, 0.3, {main = true})
	B.ball(1.4, P.onca, 0, 0.55, -1.0, {main = true})
	B.oval(0.75, 0.55, 0.5, C.cream, 0, 0.3, -1.6)
	B.ball(0.3, C.black, 0, 0.45, -1.85)
	local spots = {{0.5, -0.1, 0}, {-0.5, 0.0, 0.6}, {0.3, 0.1, 1.1}, {-0.4, -0.3, -0.4}, {0.6, -0.5, 0.9}, {-0.6, -0.6, 1.3}, {0.0, 0.2, 0.5}}
	for _, sp in ipairs(spots) do
		B.ball(0.32, P.oncaSpot, sp[1] * 1.3, sp[2], sp[3])
	end
	for _, s in ipairs({-1, 1}) do
		B.ball(0.45, P.onca, s * 0.5, 1.25, -0.9, {main = true})
		B.ball(0.22, P.oncaSpot, s * 0.5, 1.28, -1.05)
		B.cyl(0.9, 0.45, P.onca, s * 0.5, -1.25, -0.6, {main = true})
		B.cyl(0.9, 0.45, P.onca, s * 0.5, -1.25, 1.0, {main = true})
		B.box(0.5, 0.04, 0.04, C.white, s * 0.4, 0.3, -1.7)
	end
	B.oval(0.3, 0.3, 1.8, P.onca, 0, -0.1, 2.2, {rot = {-30, 0, 0}, main = true})
	B.ball(0.32, P.oncaSpot, 0, 0.35, 2.95)
	B.glowEyes(0.75, -1.6, 0.3, 0.26, rgb(255, 225, 90))
	-- coroa de flores do ipê (rainha do Pantanal)
	for i = 0, 4 do
		local a = math.rad(i * 72)
		B.ball(0.3, rgb(255, 120, 190), math.cos(a) * 0.45, 1.3, -1.0 + math.sin(a) * 0.45, {neon = true})
	end
end

DESIGNS.Sucuri = function(B)
	local segs = {{0, 0.5, -1.4, 1.5}, {0.6, 0.0, -0.5, 1.45}, {-0.5, -0.4, 0.4, 1.4}, {0.4, -0.7, 1.3, 1.3}, {-0.3, -0.85, 2.1, 1.1}, {0.2, -1.0, 2.8, 0.9}, {-0.1, -1.1, 3.4, 0.7}}
	for i, sg in ipairs(segs) do
		B.ball(sg[4], P.sucuri, sg[1], sg[2], sg[3], {main = true})
		B.oval(sg[4] * 0.75, sg[4] * 0.3, sg[4] * 0.6, P.sucuriBelly, sg[1], sg[2] - sg[4] * 0.38, sg[3])
		if i % 2 == 0 then
			B.ball(sg[4] * 0.35, P.sucuriSpot, sg[1] + sg[4] * 0.3, sg[2] + sg[4] * 0.35, sg[3])
			B.ball(sg[4] * 0.3, P.sucuriSpot, sg[1] - sg[4] * 0.32, sg[2] + sg[4] * 0.3, sg[3] + 0.1)
		end
	end
	B.oval(1.3, 0.8, 1.6, P.sucuri, 0, 0.6, -2.2, {main = true})
	B.eyes(0.95, -2.6, 0.45, 0.4)
	B.wedge(0.15, 0.1, 0.5, C.red, 0, 0.35, -3.1)
	-- brilho mítico
	B.ball(0.5, rgb(120, 255, 200), 0, 1.6, -1.9, {neon = true, transp = 0.3})
end

DESIGNS.Minhocao = function(B)
	-- Minhocão: lenda do Pantanal, a minhoca gigante que cava os rios
	local segs = {{0, 0.9, -1.2, 1.7}, {0.2, 0.0, -0.3, 1.6}, {-0.2, -0.7, 0.6, 1.55}, {0.15, -1.0, 1.5, 1.4}, {-0.1, -1.1, 2.3, 1.2}, {0, -1.15, 3.0, 0.95}}
	for i, sg in ipairs(segs) do
		B.ball(sg[4], P.minhoca, sg[1], sg[2], sg[3], {main = true})
		B.cyl(0.22, sg[4] * 1.02, P.minhocaRing, sg[1], sg[2], sg[3] - sg[4] * 0.2, {rot = {0, 90, 0}})
	end
	B.ball(1.9, P.minhoca, 0, 1.4, -1.6, {main = true})
	B.oval(1.2, 0.7, 0.3, rgb(60, 20, 30), 0, 1.0, -2.5)
	for k = 0, 5 do
		local a = math.rad(k * 60)
		B.wedge(0.15, 0.3, 0.15, C.white, math.cos(a) * 0.45, 1.0 + math.sin(a) * 0.25, -2.55, {rot = {180, 0, 0}})
	end
	B.glowEyes(1.95, -2.2, 0.5, 0.42, rgb(255, 230, 120))
	-- lama e gotas de rio em volta
	B.oval(3.2, 0.3, 3.2, P.mud, 0, -1.5, 0.6)
	for k = 0, 3 do
		local a = math.rad(k * 90 + 45)
		B.ball(0.35, rgb(120, 210, 255), math.cos(a) * 1.6, -1.1, 0.6 + math.sin(a) * 1.6, {neon = true, transp = 0.2})
	end
end

------------------------------------------------------------------
-- Reino das Nuvens
------------------------------------------------------------------
local SKY = {
	cloud = rgb(250, 250, 255), cloudShade = rgb(215, 225, 245), pink = rgb(255, 170, 210), kiteRed = rgb(235, 60, 70),
	kiteYellow = rgb(255, 215, 50), kiteBlue = rgb(60, 140, 235), eagle = rgb(110, 110, 120), eagleLight = rgb(225, 225, 230),
	beak = rgb(40, 40, 45), storm = rgb(120, 125, 150), bolt = rgb(255, 235, 80), gold = rgb(255, 200, 40), dragon = rgb(235, 240, 255),
}
local RAINBOW = {rgb(255, 80, 80), rgb(255, 160, 50), rgb(255, 230, 60), rgb(90, 220, 100), rgb(70, 160, 255), rgb(150, 90, 230)}

DESIGNS.Nuvenzinho = function(B)
	B.ball(2.2, SKY.cloud, 0, -0.3, 0, {main = true})
	B.ball(1.5, SKY.cloud, -1.0, -0.6, 0.2, {main = true})
	B.ball(1.5, SKY.cloud, 1.0, -0.6, 0.2, {main = true})
	B.ball(1.3, SKY.cloud, 0, 0.6, 0.3, {main = true})
	B.oval(2.8, 0.6, 1.8, SKY.cloudShade, 0, -1.2, 0.1)
	B.eyes(-0.1, -1.05, 0.4, 0.45)
	B.cheeks(-0.45, -1.05, 0.7)
end

DESIGNS.Pipinha = function(B)
	-- pipa (losango) com carinha e rabiola colorida
	B.box(2.2, 2.2, 0.15, SKY.kiteRed, 0, 0.3, 0, {rot = {0, 0, 45}, main = true})
	B.box(1.1, 1.1, 0.17, SKY.kiteYellow, 0, 0.3, -0.01, {rot = {0, 0, 45}})
	B.box(0.08, 3.0, 0.2, SKY.beak, 0, 0.3, -0.05)
	B.box(3.0, 0.08, 0.2, SKY.beak, 0, 0.3, -0.05)
	B.eyes(0.45, -0.15, 0.35, 0.3)
	for i = 1, 5 do
		B.box(0.35, 0.18, 0.1, RAINBOW[i], math.sin(i) * 0.2, -1.3 - i * 0.35, 0.05, {rot = {0, 0, i * 25}})
	end
end

DESIGNS.GaviaoReal = function(B)
	B.oval(1.5, 1.8, 1.5, SKY.eagleLight, 0, -0.3, 0.1, {main = true})
	B.ball(1.25, SKY.eagle, 0, 0.95, -0.15, {main = true})
	-- penacho (coroa de penas)
	for i = -1, 1 do
		B.wedge(0.2, 0.7, 0.3, SKY.eagle, i * 0.25, 1.75, 0.0, {rot = {-20, 0, i * 15}})
	end
	B.wedge(0.3, 0.35, 0.5, SKY.beak, 0, 0.75, -0.85, {rot = {200, 0, 0}})
	B.oval(1.3, 0.3, 0.4, SKY.beak, 0, 0.5, -0.45)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.3, 1.5, 1.3, SKY.eagle, s * 0.85, -0.1, 0.2, {main = true, wing = s})
		B.cyl(0.6, 0.18, SKY.kiteYellow, s * 0.35, -1.3, -0.1)
	end
	B.glowEyes(1.05, -0.65, 0.28, 0.24, rgb(255, 190, 40))
end

DESIGNS.Trovaozinho = function(B)
	B.ball(2.3, SKY.storm, 0, 0.1, 0, {main = true})
	B.ball(1.5, SKY.storm, -1.0, -0.2, 0.2, {main = true})
	B.ball(1.5, SKY.storm, 1.0, -0.2, 0.2, {main = true})
	B.ball(1.3, SKY.storm:Lerp(C.black, 0.2), 0, 1.0, 0.3)
	for _, x in ipairs({-0.6, 0.3}) do
		B.wedge(0.25, 0.9, 0.15, SKY.bolt, x, -1.3, 0, {rot = {0, 0, 20}, neon = true})
		B.wedge(0.25, 0.8, 0.15, SKY.bolt, x + 0.25, -2.0, 0, {rot = {0, 0, -20}, neon = true})
	end
	B.glowEyes(0.2, -1.1, 0.4, 0.4, SKY.bolt)
end

DESIGNS.ArcoIrisSerpente = function(B)
	-- cobra feita de faixas de arco-íris
	local segs = {{0, 0.6, -1.3, 1.4}, {0.5, 0.0, -0.4, 1.35}, {-0.4, -0.4, 0.5, 1.3}, {0.35, -0.75, 1.35, 1.2}, {-0.25, -0.95, 2.1, 1.0}, {0.1, -1.05, 2.8, 0.8}}
	for i, sg in ipairs(segs) do
		B.ball(sg[4], RAINBOW[i], sg[1], sg[2], sg[3], {main = true})
	end
	B.oval(1.3, 0.9, 1.6, RAINBOW[1], 0, 0.75, -2.1, {main = true})
	B.eyes(1.05, -2.6, 0.45, 0.38)
	B.cheeks(0.7, -2.75, 0.6)
	for _, s in ipairs({-1, 1}) do
		B.oval(0.2, 0.9, 0.7, SKY.cloud, s * 0.9, 0.9, -1.6, {wing = s})
	end
end

DESIGNS.MaeDoOuro = function(B)
	-- Mãe-do-Ouro: lenda da bola de fogo dourada que voa no céu
	B.ball(2.6, SKY.gold, 0, 0.2, 0, {main = true, neon = true})
	B.ball(3.2, rgb(255, 230, 120), 0, 0.2, 0, {transp = 0.65, neon = true})
	for k = 0, 7 do
		local a = math.rad(k * 45)
		B.wedge(0.3, 0.8, 0.3, rgb(255, 160, 30), math.cos(a) * 1.7, 0.2 + math.sin(a) * 1.7, 0.1, {rot = {0, 0, k * 45 - 90}, neon = true})
	end
	B.oval(2.2, 0.6, 1.4, rgb(255, 120, 30), 0, -0.2, 1.6, {transp = 0.3, neon = true})
	B.eyes(0.4, -1.25, 0.45, 0.42)
	B.cheeks(0.0, -1.25, 0.7)
end

DESIGNS.DragaoNuvens = function(B)
	B.oval(1.8, 1.6, 3.0, SKY.dragon, 0, -0.3, 0.4, {main = true})
	B.ball(1.6, SKY.dragon, 0, 0.9, -1.4, {main = true})
	B.oval(0.9, 0.6, 0.9, SKY.cloudShade, 0, 0.65, -2.1)
	for _, s in ipairs({-1, 1}) do
		B.wedge(0.2, 0.9, 0.3, SKY.gold, s * 0.45, 1.8, -1.3, {rot = {-25, 0, s * 10}})
		B.oval(0.25, 2.2, 1.8, SKY.cloud, s * 1.3, 0.6, 0.3, {main = true, wing = s, transp = 0.1})
		B.cyl(0.8, 0.45, SKY.dragon, s * 0.6, -1.3, -0.4)
		B.cyl(0.8, 0.45, SKY.dragon, s * 0.6, -1.3, 1.2)
	end
	for i = 0, 3 do
		B.wedge(0.25, 0.4, 0.4, RAINBOW[i + 3], 0, 0.55 - i * 0.05, -0.4 + i * 0.6)
	end
	B.oval(0.6, 0.5, 2.2, SKY.dragon, 0, -0.5, 2.6, {rot = {-15, 0, 0}, main = true})
	-- nuvens em volta das patas
	for k = 0, 3 do
		local a = math.rad(k * 90 + 45)
		B.ball(0.9, SKY.cloud, math.cos(a) * 1.3, -1.6, 0.4 + math.sin(a) * 1.6, {transp = 0.15})
	end
	B.glowEyes(1.0, -2.0, 0.42, 0.36, rgb(120, 220, 255))
end

Visuals.DESIGNS = DESIGNS

-- efeitos extras de mutação (ex.: chefão cheio de mutações)
function Visuals.AddMutationFX(root, name)
	local core = root:FindFirstChild("Core")
	local m = Data.MutationsByName[name]
	if core and m then
		mutationEffects(root, core, m, root:GetAttribute("U") or 1)
	end
end

function Visuals.Build(id, mutationName, scale)
	local info = Data.Creatures[id]
	local mutation = Data.MutationsByName[mutationName] or Data.MutationsByName.Normal
	local u = (RARITY_SCALE[info.rarity] or 1) * (scale or 1)
	if mutationName == "Chefão" then
		u *= 1.5
	end
	local size = 3 * u

	local root = Instance.new("Part")
	root.Name = id
	root.Shape = Enum.PartType.Ball
	root.Size = Vector3.new(size, size, size)
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = true
	root:SetAttribute("U", u)
	if FLOATERS[id] then
		root:SetAttribute("Float", true)
	end

	local core = basePart()
	core.Name = "Core"
	core.Size = Vector3.new(1.5 * u, 1.5 * u, 1.5 * u)
	core.Transparency = 1
	core.CFrame = root.CFrame
	core.Parent = root
	local hop = Instance.new("Weld")
	hop.Name = "Hop"
	hop.Part0 = root
	hop.Part1 = core
	hop.Parent = core

	local B = newBuilder(core, u, mutation)
	local design = DESIGNS[id]
	if attachModel(core, id, size * 1.15, -size / 2, mutation) then
		-- modelo 3D realista carregado
	elseif design then
		design(B)
	else
		B.ball(2.6, info and Data.Rarities[info.rarity].color or C.white, 0, 0, 0, {main = true})
		B.eyes(0.2, -1.05, 0.5, 0.6)
	end

	elementParticles(core, info.element, u)
	rarityAura(core, info.rarity, u)
	mutationEffects(root, core, mutation, u)
	if mutation.name == "Chefão" then
		B.box(1.1, 0.3, 1.1, C.gold, 0, 1.75, 0, {mat = Enum.Material.Foil})
		for _, x in ipairs({-0.4, 0, 0.4}) do
			B.wedge(0.25, 0.45, 0.25, C.gold, x, 2.1, -0.4, {mat = Enum.Material.Foil})
		end
		local sp = Instance.new("Sparkles")
		sp.SparkleColor = Color3.fromRGB(255, 70, 70)
		sp.Parent = core
	end

	return root, size
end

-- montaria: maior, sem física, para ser soldada no jogador
function Visuals.BuildMount(id)
	local u = 2.2
	local root = Instance.new("Part")
	root.Name = "Mount"
	root.Size = Vector3.new(3 * u, 2 * u, 3 * u)
	root.Transparency = 1
	root.Anchored = false
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.Massless = true

	local core = basePart()
	core.Name = "Core"
	core.Size = Vector3.new(1.5 * u, 1.5 * u, 1.5 * u)
	core.Transparency = 1
	core.CFrame = root.CFrame
	core.Parent = root
	local hop = Instance.new("Weld")
	hop.Name = "Hop"
	hop.Part0 = root
	hop.Part1 = core
	hop.Parent = core

	local B = newBuilder(core, u, Data.MutationsByName.Normal)
	if not attachModel(core, id, 11, -2.2 * u, Data.MutationsByName.Normal) then
		DESIGNS[id](B)
	end
	rarityAura(core, "Mythic", u)
	return root
end

return Visuals
