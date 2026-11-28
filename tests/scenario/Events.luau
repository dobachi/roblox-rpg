-- イベントの仕組み（段階 B）。会話窓・選択肢・きっかけ（Talk・Touch・Autorun）・フラグの保存・偽の返事
return function(H)
	local p = H.player
	local function root()
		return p.Character.HumanoidRootPart
	end
	local function waitIdle(timeout)
		local t = os.clock()
		while p:GetAttribute("InEvent") and os.clock() - t < (timeout or 5) do
			task.wait(0.1)
		end
		return not p:GetAttribute("InEvent")
	end
	local function logHas(pattern)
		for _, l in ipairs(H.client("dialogLog")) do
			if l.text:find(pattern, 1, true) then
				return true
			end
		end
		return false
	end
	H.reset()
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.3)

	-- B5 会話窓：名前・文章・送り・選択肢（手で送る）
	H.hook("registerEvent", {
		id = "TestTalk",
		def = {
			Speaker = "テスト",
			Pages = {
				{
					Commands = {
						{ Text = "一つめの文章" },
						{ Text = "名前なしの文章", Speaker = "" },
						{ Choice = { "はい", "いいえ" } },
						{
							If = { { Result = 1 } },
							Then = { { SetFlag = "TestYes" } },
							Else = { { SetFlag = "TestNo" }, { AddVar = "TestCount", Value = 2 } },
						},
					},
				},
			},
		},
	})
	H.client("dialogAuto", false)
	H.hook("startEvent", "TestTalk")
	local st = H.client("dialogState")
	H.check(
		"B5 window shows speaker and text",
		st.visible and st.speaker == "テスト" and st.text == "一つめの文章" and st.kind == "text"
	)
	H.check("B5 player frozen during event", root().Anchored == true and p:GetAttribute("InEvent") == true)
	H.client("dialogReply", nil)
	st = H.client("dialogState")
	H.check("B5 advance to next text (no speaker)", st.text == "名前なしの文章" and st.speaker == "")
	H.client("dialogReply", nil)
	st = H.client("dialogState")
	H.check("B5 choice buttons shown", st.kind == "choice" and st.choices == 2 and st.text == "名前なしの文章")
	-- B10 偽の返事は無視される
	for _, kind in ipairs({ "wrongSeq", "badChoice", "fraction", "string" }) do
		H.client("dialogForge", kind)
		st = H.client("dialogState")
		H.check(
			"B10 forged reply ignored: " .. kind,
			st.waiting and st.kind == "choice" and H.hook("currentEvent") == "TestTalk"
		)
	end
	H.client("dialogReply", 2)
	H.check("B5 choice 2 goes to Else", waitIdle() and H.hook("flag", "TestNo") and not H.hook("flag", "TestYes"))
	H.check("B4 AddVar", H.hook("var", "TestCount") == 2)
	H.check("B5 window closed & unfrozen", not H.client("dialogState").visible and root().Anchored == false)

	-- B10 放置されたら時間切れで閉じる
	-- （検証の実行環境と、ゲームのスクリプトでは Config の表が別なので、サーバーのフックで変える）
	local saved = H.hook("setReplyTimeout", 1)
	H.hook("startEvent", "TestTalk")
	task.wait(2)
	H.hook("setReplyTimeout", saved)
	H.check("B10 timeout ends event", waitIdle(3) and not H.client("dialogState").visible and root().Anchored == false)
	H.client("dialogAuto", true)
	H.hook("unregisterEvent", "TestTalk")

	-- B4 知らないコマンドでは、そこで安全に終わる
	H.hook("registerEvent", {
		id = "TestTypo",
		def = { Pages = { { Commands = { { Txet = "typo" }, { SetFlag = "AfterTypo" } } } } },
	})
	H.hook("talk", "TestTypo")
	H.check("B4 unknown command stops safely", waitIdle() and not H.hook("flag", "AfterTypo"))
	H.hook("unregisterEvent", "TestTypo")

	-- B6 Touch：範囲に入ったら1回（セルフフラグで2回目は無し）
	H.hook("registerEvent", {
		id = "TestTouch",
		def = {
			Trigger = "Touch",
			Region = { Center = Vector3.new(30, 4, -20), Size = Vector3.new(6, 10, 6) },
			Pages = {
				{
					Conditions = { { NotSelfFlag = "A" } },
					Commands = { { Text = "踏んだ" }, { AddVar = "TestTouch", Value = 1 }, { SetSelfFlag = "A" } },
				},
			},
		},
	})
	p.Character:PivotTo(CFrame.new(30, 4, -20))
	task.wait(1)
	waitIdle()
	H.check("B6 touch runs on enter", H.hook("var", "TestTouch") == 1)
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.6)
	p.Character:PivotTo(CFrame.new(30, 4, -20))
	task.wait(1)
	waitIdle()
	H.check(
		"B6 touch once (self flag)",
		H.hook("var", "TestTouch") == 1 and H.hook("selfFlag", { id = "TestTouch", letter = "A" })
	)
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	H.hook("unregisterEvent", "TestTouch")

	-- B6 Autorun：条件を満たしたら自動で1回
	H.hook("registerEvent", {
		id = "TestAuto",
		def = {
			Trigger = "Autorun",
			Pages = {
				{ Conditions = { { Flag = "TestGo" } }, Commands = { { AddVar = "TestAuto", Value = 1 } } },
			},
		},
	})
	task.wait(0.6)
	H.check("B6 autorun waits for condition", H.hook("var", "TestAuto") == 0)
	H.hook("setFlag", { name = "TestGo", value = true })
	task.wait(1)
	waitIdle()
	task.wait(1)
	H.check("B6 autorun runs once", H.hook("var", "TestAuto") == 1)
	H.hook("unregisterEvent", "TestAuto")

	-- B6 Talk：看板に「読む」が付いている
	local prompt = workspace.Scenery.SignBoard:FindFirstChild("Prompt")
	H.check("B6 talk prompt attached", prompt ~= nil and prompt.ActionText == "読む")
	H.client("dialogLogStart")
	H.hook("talk", "Sign")
	H.check("B7 sign text", logHas("モンスター出没注意"))

	-- B7 ボスの間の入口の警告（はじめてのときだけ）
	H.client("dialogLogStart")
	p.Character:PivotTo(CFrame.new(0, 4, -141))
	task.wait(1)
	waitIdle()
	H.check(
		"B7 boss gate warns once",
		logHas("ただならぬ気配") and H.hook("selfFlag", { id = "BossGate", letter = "A" })
	)
	p.Character:PivotTo(CFrame.new(0, 4, 0))
	task.wait(0.3)

	-- B7 村長の依頼を断ると受注しない
	H.client("dialogAuto", true, { 2 })
	H.hook("talk", "Elder")
	H.check("B7 elder declined", p:GetAttribute("QuestState") == "none")
	H.client("dialogAuto", true)
	H.hook("talk", "Elder")
	H.check("B7 elder accepted", p:GetAttribute("QuestState") == "active")
	H.client("dialogLogStart")
	H.hook("talk", "Elder")
	H.check("B7 progress text", logHas("ゴブリン退治　0/3"))

	-- B1 フラグ・変数・セルフフラグは保存されて、読み込むと戻る
	H.check("B1 save", H.hook("save") == true)
	H.hook("reload")
	H.check(
		"B1 flags survive reload",
		H.hook("flag", "TestNo") == true
			and H.hook("var", "TestCount") == 2
			and H.hook("selfFlag", { id = "BossGate", letter = "A" }) == true
	)
	H.hook("wipe")
	H.hook("reload")
	H.check("B1 wipe clears flags", H.hook("flag", "TestNo") == false)
end
