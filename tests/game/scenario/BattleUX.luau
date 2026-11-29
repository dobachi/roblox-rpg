-- 戦闘画面のベストプラクティス（タスク15、framework/docs/BATTLE_UI.md）。
-- 押してメッセージを進める・HP のバーの色・ボス戦の切り替わり。一覧の出し方は単体テスト（Database.menuEntries）と BattleMenu
return function(H)
	local p = H.player
	H.client("driver", false)
	H.reset()
	local slime = workspace.Enemies:FindFirstChild("Slime")
	local function startBattle(name, offset)
		p.Character:PivotTo(CFrame.new(workspace.Enemies[name]:GetPivot().Position + offset))
		task.wait(0.3)
		H.hook("battle", name)
		H.client("waitBattleReady", 10)
	end

	-- コマンドを送り、戦闘の画面がメッセージを出し始めるのを待つ
	local function fireAndWaitBusy(cmd)
		H.client("fire", cmd)
		local t = os.clock()
		while H.client("waitIdle", 0) and os.clock() - t < 3 do
			task.wait(0.02)
		end
	end

	-- B1 押すと次の行に進む: 「防御」のメッセージ（数行）を、押しながらと押さずに見る
	startBattle(slime.Name, Vector3.new(8, 2.4, 6))
	H.hook("setEnemyHP", 500)
	local t0 = os.clock()
	fireAndWaitBusy("defend")
	H.client("waitIdle", 10)
	local slow = os.clock() - t0
	local before = H.client("skipCount")
	t0 = os.clock()
	fireAndWaitBusy("defend")
	while not H.client("waitIdle", 0) and os.clock() - t0 < 10 do
		H.client("skip")
		task.wait(0.05)
	end
	local fast = os.clock() - t0
	H.check(
		"B1 tapping advances the message",
		H.client("skipCount") > before and fast < slow - 0.4,
		("slow=%.2fs fast=%.2fs"):format(slow, fast)
	)

	-- B3 HP のバーの色: ふつうは緑、1/4 以下で黄
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
	local c = H.client("hpColors")
	H.check("B3 HP bar is green when healthy", c.strip == "ok", c.strip)
	p:SetAttribute("HP", math.max(1, math.floor(p:GetAttribute("MaxHP") / 5)))
	c = H.client("hpColors")
	H.check("B3 HP bar is yellow when low", c.strip == "low" and c.panel == "low", c.strip .. "/" .. c.panel)
	p:SetAttribute("HP", p:GetAttribute("MaxHP"))

	-- B4 ボス戦は別の切り替わり。ふつうの戦闘ではボスの演出は出ない
	local boss0, normal0 = H.client("fx", "encounterBoss"), H.client("fx", "encounter")
	startBattle(slime.Name, Vector3.new(8, 2.4, 6))
	H.check(
		"B4 normal battle uses the normal transition",
		H.client("fx", "encounter") == normal0 + 1 and H.client("fx", "encounterBoss") == boss0
	)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
	H.hook("reviveEnemy", "GoblinKing")
	p:SetAttribute("QuestIndex", 2)
	p:SetAttribute("QuestState", "active")
	startBattle("GoblinKing", Vector3.new(10, 3, 12))
	H.check("B4 boss battle uses the boss transition", H.client("fx", "encounterBoss") == boss0 + 1)
	H.hook("endBattle")
	H.client("waitBattleClosed", 20)
end
