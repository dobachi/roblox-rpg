-- 地域と移動（段階 S5）。入ると名前が出る・Warp・教会で戻る場所が決まり、全滅するとそこに戻る・セーブされる
return function(H)
	local p = H.player
	-- うろつく敵に捕まると話しかけられない（イベントが始まらない）。検証の戦闘は検証用の操作で直接始めるので、敵とは戦わない
	p:SetAttribute("DebugNoEncounter", true)
	local function root()
		return p.Character.HumanoidRootPart
	end
	local function near(pos, r)
		local d = root().Position - pos
		return Vector3.new(d.X, 0, d.Z).Magnitude <= (r or 4)
	end
	H.reset()
	-- 南の草原で調べる場所は、うろつく敵から離れたところ（敵に触れると戦闘になり、イベントが始まらない）

	-- 入った地域が属性 Area になり、名前の表示が出る
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.6)
	H.check("S5 village area", p:GetAttribute("Area") == "Village")
	local fx0 = H.client("fx", "areaBanner")
	p.Character:PivotTo(CFrame.new(-75, 4, -55))
	task.wait(0.8)
	H.check(
		"S5 grassland area and banner",
		p:GetAttribute("Area") == "Grassland" and H.client("fx", "areaBanner") == fx0 + 1
	)
	p.Character:PivotTo(CFrame.new(0, 4, -165))
	task.wait(0.6)
	H.check("S5 altar area", p:GetAttribute("Area") == "Altar" and p:GetAttribute("AreaName") == "古い祭壇")

	-- イベントの Warp で移動する（知らない行き先なら動かずに先へ進む）
	H.hook("registerEvent", {
		id = "TestWarp",
		def = {
			Pages = {
				{
					Commands = {
						{ Warp = "Nowhere.Gate" },
						{ SetVar = "TestWarpStep", Value = 1 },
						{ Warp = "Village.Inn" },
					},
				},
			},
		},
	})
	H.hook("talk", "TestWarp")
	H.hook("unregisterEvent", "TestWarp")
	H.check(
		"S5 warp to a point",
		near(Vector3.new(16, 4, 28)) and p:GetAttribute("Area") == "Village" and p:GetAttribute("Warping") == false
	)
	H.check("S5 unknown target is skipped", H.hook("var", "TestWarpStep") == 1)

	-- 教会で話すと、戻る場所が教会の前になる（K1。宿屋では決めない）
	H.hook("talk", "Pastor")
	H.check("S5 church sets respawn", p:GetAttribute("Respawn") == "Village.Church")

	-- 全滅すると教会の前に戻る
	p.Character:PivotTo(CFrame.new(-75, 4, -55))
	task.wait(0.3)
	H.hook("battle", "Goblin")
	task.wait(1.5)
	p:SetAttribute("HP", 1)
	H.client("fire", "defend")
	local t = os.clock()
	task.wait(1)
	while (p:GetAttribute("Downed") or p:GetAttribute("InBattle")) and os.clock() - t < 20 do
		task.wait(0.2)
	end
	task.wait(0.5)
	H.check("S5 revive at respawn point", near(Vector3.new(40, 4, 26)), tostring(root().Position))
	H.client("waitBattleClosed", 20)

	-- 戻る場所はセーブされる
	H.check("S5 respawn saved", H.hook("save") == true)
	H.hook("reload")
	H.check("S5 respawn loaded", p:GetAttribute("Respawn") == "Village.Church")
end
