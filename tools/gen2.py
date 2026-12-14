import os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
def L(t):
    eq="===="
    while "]"+eq+"]" in t: eq+="="
    return f"[{eq}[\n{t}]{eq}]"
SORT3 = "\tlocal sorted = table.clone(d.inventory)\n\ttable.sort(sorted, function(a, b)\n\t\treturn Data.BattleStats(a).power > Data.BattleStats(b).power\n\tend)\n"
ARENA = "\t\t\tlocal sorted = table.clone(d.inventory)\n\t\t\ttable.sort(sorted, function(a, b)\n\t\t\t\treturn Data.BattleStats(a).power > Data.BattleStats(b).power\n\t\t\tend)\n"
DATAFN = '''
-- 🃏 Cartas: time equipado (até 3) -> segue o jogador e luta nas batalhas
function Data.CardKey(item)
	return item.id .. "|" .. (item.mutation or "Normal") .. "|" .. (item.evo or 0)
end
function Data.PickTeam(d, n)
	n = n or 3
	local team, used = {}, {}
	local inv = d.inventory or {}
	if type(d.team) == "table" then
		for _, key in ipairs(d.team) do
			local best, bp = nil, -1
			for i, it in ipairs(inv) do
				if not used[i] and Data.CardKey(it) == key then
					local p = Data.BattleStats(it).power
					if p > bp then
						best, bp = i, p
					end
				end
			end
			if best then
				used[best] = true
				table.insert(team, inv[best])
			end
			if #team >= n then
				break
			end
		end
	end
	if #team < n then
		local rest = {}
		for i, it in ipairs(inv) do
			if not used[i] then
				table.insert(rest, it)
			end
		end
		table.sort(rest, function(a, b)
			return Data.BattleStats(a).power > Data.BattleStats(b).power
		end)
		for _, it in ipairs(rest) do
			if #team >= n then
				break
			end
			table.insert(team, it)
		end
	end
	return team
end

'''
HANDLERS = '''function handlers.cartas(player, d)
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

'''
INIT = "------------------------------------------------------------------\n-- Inicialização\n"
head = '''-- Pacote 3: 🃏 Cartas (servidor + tela)
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local function R(s, a, b, nome)
	local i, j = string.find(s, a, 1, true)
	assert(i, "NAO ACHEI em " .. nome .. ": " .. string.sub(a, 1, 60))
	assert(not string.find(s, a, j + 1, true), "REPETIDO em " .. nome .. ": " .. string.sub(a, 1, 40))
	return string.sub(s, 1, i - 1) .. b .. string.sub(s, j + 1)
end
local out = {}
-- Data
do
	local s = RS.Data.Source
	if string.find(s, "function Data.PickTeam", 1, true) then
		print("Data: ja")
	else
		local i = string.find(s, "\\nreturn Data%s*$")
		assert(i, "fim do Data nao achado")
		out[RS.Data] = string.sub(s, 1, i) .. ''' + L(DATAFN) + ''' .. string.sub(s, i + 1)
	end
end
-- GameServer
do
	local s = SSS.GameServer.Source
	if string.find(s, "Data.PickTeam", 1, true) then
		print("GameServer: ja")
	else
		s = R(s, "local top = sortedInventory(d)", "local top = Data.PickTeam(d)", "GameServer")
		s = R(s, ''' + L(SORT3) + ''', "\\tlocal sorted = Data.PickTeam(d)\\n", "GameServer")
		out[SSS.GameServer] = s
	end
end
-- Arena
do
	local s = SSS.Arena.Source
	if string.find(s, "Data.PickTeam", 1, true) then
		print("Arena: ja")
	else
		out[SSS.Arena] = R(s, ''' + L(ARENA) + ''', "\\t\\t\\tlocal sorted = Data.PickTeam(d, #d.inventory)\\n", "Arena")
	end
end
-- Aventura
do
	local s = SSS.Aventura.Source
	if string.find(s, "handlers.cartas", 1, true) then
		print("Aventura: ja")
	else
		s = R(s, ''' + L(SORT3) + ''', "\\tlocal sorted = Data.PickTeam(d)\\n", "Aventura")
		s = R(s, ''' + L(INIT) + ''', ''' + L(HANDLERS + INIT) + ''', "Aventura")
		out[SSS.Aventura] = s
	end
end
for sc, src in pairs(out) do
	sc.Source = src
	print(sc.Name .. ": atualizado")
end
local cc = SPS:FindFirstChild("CartasClient") or Instance.new("LocalScript")
cc.Name = "CartasClient"
cc.Source = ''' + L(open("CartasClient.lua").read()) + '''
cc.Parent = SPS
print("CartasClient: OK", #cc.Source)
'''
open("instalar_3_cartas.lua","w").write(head)
mob = '''-- Pacote 4: MobileUI v2 (tela do celular mais limpa). Guarda copia da v1 no ServerStorage.
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local SS = game:GetService("ServerStorage")
local m = SPS:FindFirstChild("MobileUI")
assert(m, "MobileUI nao achado")
if not SS:FindFirstChild("MobileUI_v1_backup") then
	local b = m:Clone()
	b.Name = "MobileUI_v1_backup"
	b.Disabled = true
	b.Parent = SS
end
m.Source = ''' + L(open("MobileUI.lua").read()) + '''
print("MobileUI v2: OK", #m.Source)
'''
open("instalar_4_celular.lua","w").write(mob)
print(len(head), len(mob))
