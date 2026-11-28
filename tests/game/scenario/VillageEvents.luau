-- 村のイベント（このゲームの Data/Events）。看板・ボスの間の入口・村長の依頼
return function(H)
	local p = H.player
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
end
