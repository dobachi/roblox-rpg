-- 戦闘メッセージと HUD のタイミング（タスク7）。HUD はメッセージの行と同時に変わり、全滅後は暗転してから復活する
return function(H)
	local p = H.player
	local function hpOf(text)
		local cur, max = (text or ""):match("HP (%d+)/(%d+)")
		return tonumber(cur), tonumber(max)
	end

	-- 全滅: HP 1・お金 100 でゴブリンと戦い、ぼうぎょ1回で倒れる
	H.reset()
	p:SetAttribute("Gold", 100)
	p:SetAttribute("HP", 1)
	p.Character:PivotTo(CFrame.new(40, 4, -60))
	task.wait(1)
	H.hook("battle", "Goblin")
	H.client("waitBattleReady", 10) -- 切り替わりの演出と最初のメッセージが終わってから（実際に押せるのもここから）
	-- 攻撃力は能力の計算しなおしで元に戻ることがあるので、敵の HP を下げて 2 回くらいで確実に勝つようにする
	H.hook("setEnemyHP", 15)
	H.client("recordStart")
	H.client("fire", "defend")
	H.client("waitBattleClosed", 30)
	local rec = H.client("recordStop")
	local downRow, goldRow, jumpRow, firstGold
	local restoredEarly = false
	for _, r in ipairs(rec) do
		local cur, max = hpOf(r.hp)
		if not r.jumped and cur and max and cur == max then
			restoredEarly = true -- 戦闘画面が閉じる前に全回復の表示が出た
		end
		if r.line and r.line:find("力尽きた", 1, true) then
			downRow = r
		end
		if r.line and r.line:find("お金が半分", 1, true) then
			goldRow = r
		end
		if r.jumped then
			jumpRow = jumpRow or r
		end
		firstGold = firstGold or r.gold
	end
	H.check("T1 HP 0 shown at defeat line", downRow ~= nil and hpOf(downRow.hp) == 0)
	H.check("T1 no early full-heal display", not restoredEarly)
	H.check("T2 gold halves at its line", firstGold == "100" and goldRow ~= nil and goldRow.gold == "50")
	H.check(
		"T3 warp happens in full black",
		jumpRow ~= nil and jumpRow.black <= 0.05,
		jumpRow and ("black=%.2f"):format(jumpRow.black)
	)
	local root = p.Character.HumanoidRootPart
	H.check(
		"T4 revived at the church and can move",
		(root.Position - Vector3.new(40, 4, 26)).Magnitude < 6 -- 全滅したら教会の前（K1）
			and not root.Anchored
			and p:GetAttribute("Downed") == false
			and p:GetAttribute("HP") == p:GetAttribute("MaxHP")
	)

	-- ふだんの戦闘: HP 20・攻撃 12 でゴブリンを倒し、レベルが上がる
	task.wait(3.5)
	p:SetAttribute("Gold", 10)
	p:SetAttribute("Atk", 12)
	p:SetAttribute("HP", 20)
	p.Character:PivotTo(CFrame.new(40, 4, -60))
	task.wait(1)
	H.hook("battle", "Goblin")
	H.client("waitBattleReady", 10) -- 切り替わりの演出と最初のメッセージが終わってから（実際に押せるのもここから）
	-- 攻撃力は能力の計算しなおしで元に戻ることがあるので、敵の HP を下げて 2 回くらいで確実に勝つようにする
	H.hook("setEnemyHP", 15)
	H.client("recordStart")
	local t = os.clock()
	while p:GetAttribute("InBattle") and os.clock() - t < 30 do
		H.client("fire", "attack")
		task.wait(1)
	end
	H.client("waitBattleClosed", 30)
	rec = H.client("recordStop")
	local hitOk, expRow, goldRow2, lvRow, prev = true, nil, nil, nil, nil
	for _, r in ipairs(rec) do
		if prev and r.line then
			local changed = r.hp ~= prev.hp
			local isHit = r.line:find("ダメージを受けた", 1, true) ~= nil
			local isLevel = r.line:find("レベルが", 1, true) ~= nil
			if changed and not isHit and not isLevel then
				hitOk = false -- ダメージやレベルアップ以外の行で HP の表示が変わった
			end
		end
		if r.line and r.line:find("経験値を", 1, true) then
			expRow = r
		end
		if r.line and r.line:find("ゴールドを手に入れた", 1, true) then
			goldRow2 = r
		end
		if r.line and r.line:find("レベルが", 1, true) then
			lvRow = r
		end
		prev = r
	end
	H.check("T5 HP changes only on damage/level lines", hitOk)
	H.check(
		"T5 exp bar fills at exp line, level unchanged",
		expRow ~= nil and expRow.lv == "1" and expRow.exp == "EXP 10/10"
	)
	H.check("T5 gold rises at gold line", goldRow2 ~= nil and goldRow2.gold == "20")
	H.check("T5 level and full heal at level line", lvRow ~= nil and lvRow.lv == "2" and lvRow.hp == "HP 36/36")
end
