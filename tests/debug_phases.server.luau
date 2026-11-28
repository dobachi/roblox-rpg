-- タスク8（フェーズ・つよさ）の検証（Server で実行）。すべてのフェーズに飛んで状態を確かめる
local T = game.ServerStorage:WaitForChild("RPGTest", 10)
local C = require(game.ReplicatedStorage.RPG.Config)
local p = game.Players:GetPlayers()[1]
local t0 = os.clock()
while not p:GetAttribute("DataLoaded") and os.clock() - t0 < 15 do
	task.wait(0.2)
end
local res = {}
local function check(id, cond, info)
	table.insert(res, (cond and "PASS " or "FAIL ") .. id .. (info and (" " .. info) or ""))
end
check("D2 debug enabled in Studio", game.ReplicatedStorage.RPG:GetAttribute("DebugEnabled") == true)
local qIndex = {}
for i, q in ipairs(C.Quests) do
	qIndex[q.Id] = i
end
local items = {}
for _, it in ipairs(C.ShopItems) do
	items[it.Id] = it
end
for _, ph in ipairs(C.Debug.Phases) do
	T:Invoke("phase", p, ph.Id)
	task.wait(0.3)
	local bad = {}
	local function eq(k, want)
		if p:GetAttribute(k) ~= want then
			table.insert(bad, ("%s=%s(want %s)"):format(k, tostring(p:GetAttribute(k)), tostring(want)))
		end
	end
	eq("Level", ph.Level)
	eq("Gold", ph.Gold)
	eq("Herbs", ph.Herbs)
	eq("Weapon", ph.Weapon or "")
	eq("Shield", ph.Shield or "")
	eq("EquipAtk", ph.Weapon and items[ph.Weapon].Atk or 0)
	eq("EquipDef", ph.Shield and items[ph.Shield].Def or 0)
	eq("QuestIndex", ph.Quest and qIndex[ph.Quest] or #C.Quests + 1)
	eq("QuestState", ph.Quest and (ph.QuestState or "none") or "none")
	eq("QuestCount", ph.QuestCount or 0)
	eq("Cleared", ph.Cleared == true)
	eq("HP", C.Base.MaxHP + C.Growth.MaxHP * (ph.Level - 1))
	eq("DebugSession", true)
	eq("DebugPhase", ph.Id)
	local pos = p.Character.HumanoidRootPart.Position
	if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(ph.Position.X, 0, ph.Position.Z)).Magnitude > 1 then
		table.insert(bad, "position")
	end
	check("D1 phase " .. ph.Id, #bad == 0, table.concat(bad, ", "))
end
check("D3 save skipped in debug session", T:Invoke("save", p) == false)
-- つよさ
T:Invoke("debugAction", p, "boost")
check("D7 boost", p:GetAttribute("MaxHP") == C.Debug.Boost.MaxHP and p:GetAttribute("Atk") == C.Debug.Boost.Atk)
p:SetAttribute("HP", 1)
T:Invoke("debugAction", p, "heal")
check("D7 heal", p:GetAttribute("HP") == p:GetAttribute("MaxHP"))
local lv = p:GetAttribute("Level")
T:Invoke("debugAction", p, "levelUp")
check("D7 levelUp", p:GetAttribute("Level") == lv + 1)
local g = p:GetAttribute("Gold")
T:Invoke("debugAction", p, "rich")
check("D7 rich", p:GetAttribute("Gold") == g + 1000 and p:GetAttribute("Herbs") == C.MaxHerbs)
-- 戦闘中に飛ぶ
T:Invoke("phase", p, "goblinHunt")
task.wait(3.5)
T:Invoke("battle", p, "Goblin")
local wasInBattle = p:GetAttribute("InBattle")
check("D7 actions refused in battle", T:Invoke("debugAction", p, "heal") == false)
T:Invoke("phase", p, "beforeBoss")
task.wait(0.3)
check(
	"D1 jump during battle",
	wasInBattle == true and p:GetAttribute("InBattle") == false and p.Character.HumanoidRootPart.Anchored == false
)
-- 報告前からエンディング → エンディング中に飛ぶ
T:Invoke("phase", p, "kingReport")
task.wait(0.3)
T:Invoke("talk", p)
check("D6 ending starts from kingReport", p:GetAttribute("InEnding") == true)
T:Invoke("phase", p, "start")
task.wait(0.3)
check("D1 jump during ending", p:GetAttribute("InEnding") == false and p.Character.HumanoidRootPart.Anchored == false)
-- 後片付け（セーブデータを読みなおして通常の状態に戻す）
T:Invoke("wipe", p)
T:Invoke("reload", p)
return table.concat(res, "\n")
