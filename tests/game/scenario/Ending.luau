-- ボス撃破の演出とエンディング（タスク6）
return function(H)
	local p = H.player
	H.client("driver", true)
	H.reset()
	H.hook("reviveEnemy", "GoblinKing")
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
	H.hook("battle", "GoblinKing")
	H.waitBattleEnd(10)
	p:SetAttribute("TestCmd", "")
	local tEnd = os.clock()
	H.check("E2 boss marked defeated", king:GetAttribute("Defeated") == true)
	H.check(
		"E2 still visible right after battle",
		body.Transparency == origT and (king:GetPivot().Position - origin.Position).Magnitude < 0.01
	)
	H.check("E6 kills +1", p:GetAttribute("Kills") == 8)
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
	H.check(
		"E2 collapse starts after messages (>3s)",
		tStart ~= nil and tStart > 3,
		("start=%.1fs"):format(tStart or -1)
	)
	H.check("E2 sinks while fading", (maxSink or 0) > 2)
	H.check("E2 gone", tGone ~= nil)
	task.wait(0.2)
	H.check("E2 pivot restored while hidden", (king:GetPivot().Position - origin.Position).Magnitude < 0.01)
	H.check("E1 boss defeat fx played", H.client("fx", "bossDefeat") >= 1)
	H.check("E2 boss cinematic played", H.client("fx", "bossCinematic") >= 1)
	H.check("E3 quest ready", p:GetAttribute("QuestState") == "ready")
	task.wait(5) -- 撃破後のカメラ演出が終わるのを待つ
	p.Character:PivotTo(CFrame.new(0, 4, 26))
	task.wait(0.3)
	H.hook("talk", "Elder")
	H.check("E3 cleared", p:GetAttribute("Cleared") == true and p:GetAttribute("QuestIndex") == 3)
	H.check(
		"E4 in ending & frozen",
		p:GetAttribute("InEnding") == true and p.Character.HumanoidRootPart.Anchored == true
	)
	for _, r in ipairs(H.client("endingCheck")) do
		H.check(r.text, r.ok)
	end
	-- 「続ける」を押したときと同じ通知を送る（ボタンを押す操作そのものは手で確かめる）
	H.client("endingDone")
	task.wait(0.5)
	H.check(
		"E4 unfrozen after continue",
		p:GetAttribute("InEnding") == false and p.Character.HumanoidRootPart.Anchored == false
	)
	H.check("E4 ending screen closed", H.client("endingClosed"))
	H.hook("talk", "Elder")
	H.check("E3 no replay", p:GetAttribute("InEnding") == false)
	H.client("driver", false)
end
