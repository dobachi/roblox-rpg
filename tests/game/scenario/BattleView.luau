-- 戦闘に入ったときの画面（タスク12）。切り替わりの演出・向き合う・戦闘のカメラ・ぼかし・元に戻る
return function(H)
	local p = H.player
	H.client("driver", false)
	H.reset()
	local function root()
		return p.Character.HumanoidRootPart
	end
	local function flatDir(from, to)
		local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		return d.Unit
	end

	-- ふつうの敵: 向き合い、カメラが敵を映し、景色がぼける
	local slime = workspace.Enemies:FindFirstChild("Slime")
	local sp = slime:GetPivot().Position
	p.Character:PivotTo(CFrame.new(sp + Vector3.new(8, 2.4, 6)))
	task.wait(0.3)
	local enc0 = H.client("fx", "encounter")
	H.hook("battle", slime.Name)
	task.wait(2)
	local v = H.client("battleView")
	H.check("T1 encounter transition played", H.client("fx", "encounter") == enc0 + 1)
	H.check(
		"T2 battle camera shows the enemy",
		v.cameraType == "Scriptable" and v.onScreen and not v.hidden and v.roll < 0.01,
		("%s on=%s hidden=%s at=(%.2f,%.2f) roll=%.3f"):format(
			v.cameraType,
			tostring(v.onScreen),
			tostring(v.hidden),
			v.point.x,
			v.point.y,
			v.roll
		)
	)
	H.check("T3 background blurred", v.blur == true)
	-- タスク14: 戦闘の場所と、二人を真ん中に映す
	local function framing(label, view, stageId, minActor)
		H.check(
			label .. " stage " .. stageId,
			view.stage == stageId and view.stageExists and view.copies,
			("stage=%s exists=%s copies=%s"):format(
				tostring(view.stage),
				tostring(view.stageExists),
				tostring(view.copies)
			)
		)
		local a = view.actor or { x = -1, y = -1 }
		local centered = view.point.x > 0.3 and view.point.x < 0.8 and a.x > 0.2 and a.x < 0.7
		H.check(
			label .. " both in the middle, not hidden",
			centered and a.onScreen and not a.hidden and view.onScreen and not view.hidden,
			("actor=(%.2f,%.2f,%s) enemy=(%.2f,%.2f,%s)"):format(
				a.x,
				a.y,
				tostring(a.hidden),
				view.point.x,
				view.point.y,
				tostring(view.hidden)
			)
		)
		H.check(
			label .. " both large enough",
			-- 小さい画面（スマホ）は上下の窓のあいだが狭いので、基準を下げる
			if view.compact
				then view.actorHeight >= 1 / 12 and view.enemyHeight >= 1 / 10
				else view.actorHeight >= (minActor or 1 / 6) and view.enemyHeight >= 1 / 8,
			("actor=%.2f enemy=%.2f"):format(view.actorHeight, view.enemyHeight)
		)
	end
	framing("G1-G3", v, "Grassland")
	local e = slime:GetPivot().Position
	H.check("T2 player faces the enemy", root().CFrame.LookVector:Dot(flatDir(root().Position, e)) > 0.9)
	H.check("T2 enemy faces the player", slime:GetPivot().LookVector:Dot(flatDir(e, root().Position)) > 0.9)
	H.hook("setEnemyHP", 500)
	local punch0 = H.client("fx", "cameraPunch")
	H.client("fire", "attack")
	task.wait(2)
	H.check("T2 camera moves on attack", H.client("fx", "cameraPunch") > punch0)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
	task.wait(0.5)
	v = H.client("battleView")
	H.check("T2 camera restored after battle", v.cameraType == "Custom" and not v.blur and not v.active)
	H.check("G4 stage removed after battle", not v.stageExists and v.stage == nil)
	for _, id in ipairs({ "Grassland", "Cave", "BossLair" }) do
		local r = H.client("tryStage", id)
		H.check("G1 stage can be built: " .. id, r.built and r.parts > 5 and r.gone, ("parts=%d"):format(r.parts))
	end

	-- ボス: 向きは変えない（撃破の演出が元の位置と向きを使う）
	H.hook("reviveEnemy", "GoblinKing")
	p:SetAttribute("QuestIndex", 2)
	p:SetAttribute("QuestState", "active")
	local king = workspace.Enemies.GoblinKing
	local before = king:GetPivot()
	p.Character:PivotTo(CFrame.new(before.Position + Vector3.new(10, 3, 12)))
	task.wait(0.3)
	H.hook("battle", "GoblinKing")
	task.wait(2)
	v = H.client("battleView")
	H.check("T2 boss keeps its facing", (king:GetPivot().LookVector - before.LookVector).Magnitude < 0.01)
	framing("G1-G3 boss", v, "BossLair", 1 / 8) -- ボスは大きいのでカメラが引き、主人公は小さめ
	H.check(
		"T2 boss battle camera",
		v.cameraType == "Scriptable" and v.onScreen and not v.hidden,
		("hidden=%s at=(%.2f,%.2f)"):format(tostring(v.hidden), v.point.x, v.point.y)
	)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)

	-- 全滅したときも、復活した後は元のカメラ
	H.reset()
	p.Character:PivotTo(CFrame.new(sp + Vector3.new(8, 2.4, 6)))
	task.wait(0.3)
	H.hook("battle", slime.Name)
	task.wait(2)
	p:SetAttribute("HP", 1)
	H.client("fire", "defend")
	local t = os.clock()
	task.wait(1)
	while (p:GetAttribute("Downed") or p:GetAttribute("InBattle")) and os.clock() - t < 20 do
		task.wait(0.2)
	end
	H.client("waitBattleClosed", 20)
	task.wait(1)
	v = H.client("battleView")
	H.check("T2 camera restored after wipe", v.cameraType == "Custom" and not v.blur)
	H.check("G4 stage removed after wipe", not v.stageExists)
end
