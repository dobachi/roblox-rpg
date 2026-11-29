-- 仲間がフィールドでついてくる（P3）: 姿が出る・消える・ついてくる・離れたら後ろへ・敵と戦闘にならない・戦闘の場所の姿・戦闘不能は透ける
return function(H)
	local p = H.player
	local function folder()
		local f = workspace:FindFirstChild("Followers")
		return f and f:FindFirstChild(p.Name)
	end
	local function model(id)
		local f = folder()
		return f and f:FindFirstChild(id)
	end
	local function waitFor(cond, timeout)
		local t0 = os.clock()
		while not cond() and os.clock() - t0 < (timeout or 5) do
			task.wait(0.1)
		end
		return cond()
	end
	local function root()
		return p.Character.HumanoidRootPart
	end
	local function flat(a, b)
		return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
	end
	p.Character:PivotTo(CFrame.new(-40, 4, 10))
	p:SetAttribute("DebugNoEncounter", false)

	-- F-1 加わると姿が出る（人型）。外すと消える
	H.hook("addMember", "Priest")
	H.hook("addMember", "Warrior")
	local shown = waitFor(function()
		return model("Priest") ~= nil and model("Warrior") ~= nil
	end, 8)
	H.check("F-1 followers appear", shown and model("Priest"):FindFirstChildOfClass("Humanoid") ~= nil)
	H.hook("removeMember", "Warrior")
	H.check(
		"F-1 removed member disappears",
		waitFor(function()
			return model("Warrior") == nil
		end)
	)
	H.hook("addMember", "Warrior")
	waitFor(function()
		return model("Warrior") ~= nil
	end, 8)

	-- F-2 主人公が歩くと、後ろをついてくる
	local hum = p.Character:FindFirstChildOfClass("Humanoid")
	hum:MoveTo(Vector3.new(-40, 4, -14))
	task.wait(4)
	local r = root().Position
	local d1 = flat(model("Priest"):GetPivot().Position, r)
	local d2 = flat(model("Warrior"):GetPivot().Position, r)
	H.check("F-2 followers keep up", d1 < 8 and d2 < 12, ("%.1f / %.1f"):format(d1, d2))
	H.check("F-2 in party order", d1 < d2, ("%.1f / %.1f"):format(d1, d2))

	-- F-3 遠くへ移ったら、後ろへ移る
	p.Character:PivotTo(CFrame.new(60, 4, 10))
	H.check(
		"F-3 followers snap after a jump",
		waitFor(function()
			return flat(model("Warrior"):GetPivot().Position, root().Position) < 12
		end, 3)
	)

	-- F-4 仲間が敵に触れても戦闘にならない（主人公は離れたところ）
	local slime = workspace.Enemies:FindFirstChild("Slime")
	p.Character:PivotTo(CFrame.new(-75, 4, -55))
	task.wait(0.5)
	model("Priest"):PivotTo(slime:GetPivot())
	task.wait(1.5)
	H.check("F-4 follower touching an enemy is not a battle", not p:GetAttribute("InBattle"))

	-- F-6 戦闘不能の仲間は半分透ける
	H.hook("setMemberHP", { id = "Warrior", hp = 0 })
	H.check(
		"F-6 fallen member is see-through",
		waitFor(function()
			return model("Warrior"):GetAttribute("Dead") == true
		end, 3)
	)
	H.hook("setMemberHP", { id = "Warrior", hp = 10 })

	-- F-5 戦闘の場所の仲間は、フィールドと同じ人型
	H.battleNear("Slime")
	local v = H.client("battleView")
	H.check("F-5 battle copies of followers", v.allies == 3 and v.humanoidAllies == 3, tostring(v.humanoidAllies))
	H.endBattle()
end
