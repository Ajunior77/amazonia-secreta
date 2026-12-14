import os
os.chdir(os.path.dirname(os.path.abspath(__file__)))
def lstr(t):
    eq="===="
    while "]"+eq+"]" in t: eq+="="
    return f"[{eq}[\n{t}]{eq}]"
srv=open("Aventura.lua").read(); cli=open("AventuraClient.lua").read()
anchor='require(script.Parent:WaitForChild("Novidades")).Init('
block='''

do
	local okA, errA = pcall(function()
		require(script.Parent:WaitForChild("Aventura")).Init({sessions = sessions, runtime = runtime, Notify = Notify, CaptureFX = CaptureFX, notifyAll = notifyAll, makeLabel = makeLabel, buildCreature = buildCreature, displayName = displayName, inventoryChanged = inventoryChanged, sendState = sendState, slotsFor = slotsFor, addXP = addXP, questProgress = questProgress})
	end)
	if not okA then
		warn("[Aventura] " .. tostring(errA))
	end
end
'''
a=f'''-- Pacote Aventura 1/2: servidor (Mundos, Guardiões, Boto, Presentes)
local SSS = game:GetService("ServerScriptService")
local sc = SSS:FindFirstChild("Aventura") or Instance.new("ModuleScript")
sc.Name = "Aventura"
sc.Source = {lstr(srv)}
sc.Parent = SSS
print("Aventura: OK", #sc.Source)
local gs = SSS.GameServer
local s = gs.Source
if string.find(s, 'WaitForChild("Aventura")', 1, true) then
	print("GameServer: ja tinha")
else
	local i = string.find(s, {lstr(anchor)}, 1, true)
	assert(i, "NAO ACHEI o bloco Novidades no GameServer")
	local _, e3 = string.find(s, "\\nend\\n", i, true)
	assert(e3, "fim do bloco nao achado")
	s = string.sub(s, 1, e3) .. {lstr(block.lstrip(chr(10)))} .. string.sub(s, e3 + 1)
	gs.Source = s
	print("GameServer: bloco Aventura adicionado")
end
'''
open("instalar_1_servidor.lua","w").write(a)
b=f'''-- Pacote Aventura 2/2: tela do jogador
local SPS = game:GetService("StarterPlayer").StarterPlayerScripts
local sc = SPS:FindFirstChild("AventuraClient") or Instance.new("LocalScript")
sc.Name = "AventuraClient"
sc.Source = {lstr(cli)}
sc.Parent = SPS
print("AventuraClient: OK", #sc.Source)
'''
open("instalar_2_cliente.lua","w").write(b)
print(len(a),len(b))
