-- 雑魚敵の動き（タスク13）。近づくと「！」を出して追いかける・離れるとあきらめて戻る・強いと逃げる・追わない場面・村に入らない
return function(H)
	local p = H.player
	H.reset()
	local function root()
		return p.Character.HumanoidRootPart
	end
	local function flatDist(a, b)
		return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
	end
	-- プレイヤーを敵の横（distance スタッド）に置いて、動かないようにする
	local function standNear(enemy, distance)
		local e = enemy.PrimaryPart.Position
		p.Character:PivotTo(CFrame.new(e.X + distance, e.Y + 2, e.Z))
		root().Anchored = true
	end
	local slime = workspace.Enemies:FindFirstChild("Slime")

	-- C1 追いかける: 「！」を出して近づき、触れると戦闘になる
	standNear(slime, 9)
	local d0 = flatDist(slime.PrimaryPart.Position, root().Position)
	task.wait(0.4)
	H.check(
		"C1 notices and alerts",
		slime:GetAttribute("Chasing") == true and slime.PrimaryPart:FindFirstChild("Alert") ~= nil
	)
	task.wait(0.5)
	H.check("C1 comes closer", flatDist(slime.PrimaryPart.Position, root().Position) < d0 - 1)
	local t = os.clock()
	while not p:GetAttribute("InBattle") and os.clock() - t < 5 do
		task.wait(0.1)
	end
	H.check("C1 touching starts a battle", p:GetAttribute("InBattle") == true)
	H.hook("endBattle")
	-- C1 逃げた後は、その敵はしばらく追いかけない（すぐ捕まらない）
	task.wait(3.5)
	H.check("C1 rests after the battle", slime:GetAttribute("Chasing") == false and not p:GetAttribute("InBattle"))
	H.client("waitBattleClosed", 20)

	-- C2 あきらめる: 遠くへ離れると追うのをやめ、家へ戻る
	root().Anchored = false
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(2.5) -- ひと休みが終わるのを待つ
	local home = slime:GetAttribute("Home")
	standNear(slime, 11)
	task.wait(0.8)
	local chased = slime:GetAttribute("Chasing") == true
	p.Character:PivotTo(CFrame.new(slime.PrimaryPart.Position + Vector3.new(60, 2, 0)))
	task.wait(1)
	local away = flatDist(slime.PrimaryPart.Position, home)
	H.check("C2 gives up when far", chased and slime:GetAttribute("Chasing") == false)
	-- 家に着いた後はまたうろつくので、4 秒のあいだにいちばん家に近づいた距離で判定する
	local nearest = away
	for _ = 1, 40 do
		task.wait(0.1)
		nearest = math.min(nearest, flatDist(slime.PrimaryPart.Position, home))
	end
	H.check("C2 returns home", nearest < math.max(away - 1, 1.5), ("away=%.1f nearest=%.1f"):format(away, nearest))
	root().Anchored = false

	-- C4 会話中のプレイヤーは追わない
	H.hook("registerEvent", {
		id = "TestHold",
		def = { Pages = { { Commands = { { Text = "待っている" } } } } },
	})
	H.client("dialogAuto", false)
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.5)
	H.hook("startEvent", "TestHold")
	standNear(slime, 9)
	task.wait(1.2)
	H.check("C4 ignores players in an event", slime:GetAttribute("Chasing") == false and not p:GetAttribute("InBattle"))
	H.client("dialogReply", nil)
	H.client("dialogAuto", true)
	H.hook("unregisterEvent", "TestHold")
	root().Anchored = false
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(1)

	-- C3 逃げる: 主人公のレベルが高いと離れていく（戦闘にならない）
	H.hook("addExp", 3000)
	H.check("C3 player is strong", p:GetAttribute("Level") >= 6, tostring(p:GetAttribute("Level")))
	standNear(slime, 8)
	local d1 = flatDist(slime.PrimaryPart.Position, root().Position)
	task.wait(1.5)
	H.check(
		"C3 weak enemy flees",
		flatDist(slime.PrimaryPart.Position, root().Position) > d1 + 1 and not p:GetAttribute("InBattle"),
		("%.1f → %.1f"):format(d1, flatDist(slime.PrimaryPart.Position, root().Position))
	)
	root().Anchored = false

	-- C2 村には入らない（村の側に立っても、敵は境目より北に来ない）
	H.reset()
	-- スライムを村の境目（z = -12）の少し南に置き、プレイヤーは村の中（境目の北）に立つ。スライムは追ってくるが境目で止まる
	-- （逃げる検証に使ったスライムは家へ戻る途中で、戻るあいだは追わないので、別のスライムを使う）
	local other = slime
	for _, e in ipairs(workspace.Enemies:GetChildren()) do
		if e.Name == "Slime" and e ~= slime then
			other = e
			break
		end
	end
	local sx = other.PrimaryPart.Position
	other.PrimaryPart.CFrame = CFrame.new(sx.X, sx.Y, -15)
	p.Character:PivotTo(CFrame.new(sx.X, 4, -6))
	root().Anchored = true
	local maxZ = -math.huge
	t = os.clock()
	while os.clock() - t < 3 do
		for _, e in ipairs(workspace.Enemies:GetChildren()) do
			if e.PrimaryPart and not e:GetAttribute("Defeated") and e.Name ~= "GoblinKing" then
				maxZ = math.max(maxZ, e.PrimaryPart.Position.Z)
			end
		end
		task.wait(0.1)
	end
	H.check("C2 chases but never enters the village", maxZ <= -12 + 0.01 and maxZ > -14, ("maxZ=%.2f"):format(maxZ))
	root().Anchored = false
	if p:GetAttribute("InBattle") then
		H.hook("endBattle")
		H.client("waitBattleClosed", 20)
	end
end
