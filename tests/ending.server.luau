-- タスク6（ボス撃破の演出とエンディング）の検証・前半（Server で実行）
-- ボスを一撃で倒し、崩れ落ちを観察してから、村長に報告してエンディングを始める。
-- client_driver.luau を先に Client で実行しておく。続けて ending.client.luau を Client で実行する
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
T:Invoke("wipe", p)
T:Invoke("reload", p)
p:SetAttribute("QuestIndex", 2)
p:SetAttribute("QuestState", "active")
p:SetAttribute("Atk", 9999)
p:SetAttribute("Kills", 7)
p.Character:PivotTo(CFrame.new(0, 4, -138))
task.wait(0.5)
local king = workspace.Enemies.GoblinKing
local body = king.PrimaryPart
local origin = king:GetPivot()
local origT = body.Transparency
p:SetAttribute("TestCmd", "attack")
T:Invoke("battle", p, "GoblinKing")
local t = os.clock()
while p:GetAttribute("InBattle") and os.clock() - t < 10 do
	task.wait(0.1)
end
p:SetAttribute("TestCmd", "")
local tEnd = os.clock()
check("E2 boss marked defeated", king:GetAttribute("Defeated") == true)
check(
	"E2 still visible right after battle",
	body.Transparency == origT and (king:GetPivot().Position - origin.Position).Magnitude < 0.01
)
check("E6 kills +1", p:GetAttribute("Kills") == 8)
local tStart, maxSink, tGone
while os.clock() - tEnd < 20 do
	task.wait(0.05)
	local sink = origin.Position.Y - king:GetPivot().Position.Y
	if not tStart and (body.Transparency > origT + 0.01 or sink > 0.05) then
		tStart = os.clock() - tEnd
	end
	maxSink = math.max(maxSink or 0, sink)
	if tStart and body.Transparency >= 1 and not tGone then
		tGone = os.clock() - tEnd
		break
	end
end
check("E2 collapse starts after messages (>3s)", tStart and tStart > 3, ("start=%.1fs"):format(tStart or -1))
check("E2 sinks while fading", (maxSink or 0) > 2, ("maxSink=%.1f"):format(maxSink or 0))
check("E2 gone", tGone ~= nil)
task.wait(0.2)
check("E2 pivot restored while hidden", (king:GetPivot().Position - origin.Position).Magnitude < 0.01)
check("E3 quest ready", p:GetAttribute("QuestState") == "ready")
task.wait(5) -- 撃破後のカメラ演出が終わるのを待つ
p.Character:PivotTo(CFrame.new(0, 4, 26))
task.wait(0.3)
T:Invoke("talk", p)
check("E3 cleared", p:GetAttribute("Cleared") == true and p:GetAttribute("QuestIndex") == 3)
check("E4 in ending & frozen", p:GetAttribute("InEnding") == true and p.Character.HumanoidRootPart.Anchored == true)
return table.concat(res, "\n")
