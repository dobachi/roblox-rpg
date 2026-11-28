-- タスク1（クエストとボス戦）の検証。client_driver.luau を先に Client で実行しておく
local T = game.ServerStorage:WaitForChild("RPGTest", 10)
local p = game.Players:GetPlayers()[1]
local res = {}
local function check(id, cond, info)
	table.insert(res, (cond and "PASS " or "FAIL ") .. id .. (info and (" " .. info) or ""))
end
local t0 = os.clock()
while not p:GetAttribute("DataLoaded") and os.clock() - t0 < 15 do
	task.wait(0.2)
end
local function waitBattleEnd(timeout)
	local t = os.clock()
	while p:GetAttribute("InBattle") and os.clock() - t < timeout do
		task.wait(0.2)
	end
	return not p:GetAttribute("InBattle")
end
-- 前の検証でボスを倒していたら、復活するまで待つ
local t1 = os.clock()
while workspace.Enemies.GoblinKing:GetAttribute("Defeated") and os.clock() - t1 < 90 do
	task.wait(0.5)
end
-- 初期状態にそろえる
T:Invoke("wipe", p)
T:Invoke("reload", p)
p:SetAttribute("TestCmd", "")
T:Invoke("battle", p, "GoblinKing")
check("G1-3 boss locked before quest", not p:GetAttribute("InBattle"))
check("G1-1 initial none", p:GetAttribute("QuestState") == "none" and p:GetAttribute("QuestIndex") == 1)
T:Invoke("talk", p)
check("G1-1 accepted", p:GetAttribute("QuestState") == "active")
p:SetAttribute("Atk", 500)
p:SetAttribute("TestCmd", "attack")
T:Invoke("battle", p, "Slime")
waitBattleEnd(10)
check("G1-2 slime not counted", p:GetAttribute("QuestCount") == 0)
for i = 1, 3 do
	T:Invoke("battle", p, "Goblin")
	check("G1-2 goblin battle " .. i .. " ended", waitBattleEnd(10))
	task.wait(0.3)
end
check("G1-2 count=3 & ready", p:GetAttribute("QuestCount") == 3 and p:GetAttribute("QuestState") == "ready")
local g0 = p:GetAttribute("Gold")
T:Invoke("talk", p)
check("G1-2 reward gold +50", p:GetAttribute("Gold") == g0 + 50)
check("G1-3 next quest", p:GetAttribute("QuestIndex") == 2 and p:GetAttribute("QuestState") == "none")
T:Invoke("battle", p, "GoblinKing")
check("G1-3 boss still locked", not p:GetAttribute("InBattle"))
T:Invoke("talk", p)
check("G1-3 boss quest accepted", p:GetAttribute("QuestState") == "active")
-- ボス戦
p:SetAttribute("TestCmd", "")
p:SetAttribute("Atk", 1)
p:SetAttribute("Def", 0)
p:SetAttribute("EquipDef", 0)
p:SetAttribute("MaxHP", 9999)
p:SetAttribute("HP", 9999)
T:Invoke("battle", p, "GoblinKing")
check("G1-4 boss battle started", p:GetAttribute("InBattle") == true)
p:SetAttribute("TestCmd", "run")
task.wait(2)
p:SetAttribute("TestCmd", "")
check("G1-4 cannot run", p:GetAttribute("InBattle") and T:Invoke("state", p).turn == 0)
local function oneTurn(cmd)
	local before = T:Invoke("state", p).turn
	local hp0 = p:GetAttribute("HP")
	p:SetAttribute("TestCmd", cmd)
	local t = os.clock()
	while T:Invoke("state", p).turn == before and os.clock() - t < 3 do
		task.wait(0.05)
	end
	p:SetAttribute("TestCmd", "")
	task.wait(0.7)
	return hp0 - p:GetAttribute("HP"), T:Invoke("state", p).charged
end
local d, c = {}, {}
for i = 1, 6 do
	d[i], c[i] = oneTurn(i == 4 and "defend" or "attack")
end
local info = ""
for i = 1, 6 do
	info ..= ("t%d:%d%s "):format(i, d[i], c[i] and "(C)" or "")
end
check("G1-4 charge on turn 3", d[3] == 0 and c[3] == true, info)
check("G1-4 defended heavy on turn 4", d[4] >= 13 and d[4] <= 20 and not c[4])
check("G1-4 charge again on turn 6", d[6] == 0 and c[6] == true)
check("G1-4 normal hit range", d[1] >= 12 and d[1] <= 18 and d[2] >= 12 and d[2] <= 18)
local d7 = oneTurn("attack")
check("G1-4 undefended heavy", d7 >= 27 and d7 <= 39, tostring(d7))
T:Invoke("setEnemyHP", p, 1)
p:SetAttribute("TestCmd", "attack")
waitBattleEnd(10)
p:SetAttribute("TestCmd", "")
check(
	"G1-5 boss defeated",
	workspace.Enemies.GoblinKing:GetAttribute("Defeated") == true and p:GetAttribute("QuestState") == "ready"
)
task.wait(1)
g0 = p:GetAttribute("Gold")
T:Invoke("talk", p)
check("G1-5 reward +300", p:GetAttribute("Gold") == g0 + 300)
check("G1-5 all done", p:GetAttribute("QuestIndex") == 3)
T:Invoke("talk", p)
-- 後片付け
T:Invoke("wipe", p)
T:Invoke("reload", p)
return table.concat(res, "\n")
