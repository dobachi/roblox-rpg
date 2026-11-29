-- 冒険者ギルド（村）: 話しかけて仲間を加える・外す。もういる・満員・いない人を外すときの返事
return function(H)
	local p = H.player
	local function ids()
		local out = {}
		for _, m in ipairs(H.hook("party")) do
			table.insert(out, m.Id)
		end
		return table.concat(out, ",")
	end
	-- 選択肢を choices の順に選んで話す。最後に出た文章を返す
	local function talk(choices)
		H.client("dialogAuto", true, choices)
		H.client("dialogLogStart")
		H.hook("talk", "Guildkeeper")
		local log = H.client("dialogLog")
		H.client("dialogAuto", true)
		local last = log[#log]
		return last and last.text or ""
	end
	p.Character:PivotTo(CFrame.new(-40, 4, 26))
	task.wait(0.5)
	H.check("G1 guild keeper stands in the village", workspace.Village:FindFirstChild("Guildkeeper") ~= nil)

	local said = talk({ 1, 1 })
	H.check("G1 add a member at the guild", ids() == "Mage" and said:find("仲間になった", 1, true) ~= nil, said)
	said = talk({ 1, 1 })
	H.check("G1 already in the party", ids() == "Mage" and said:find("もう仲間に", 1, true) ~= nil, said)
	talk({ 1, 2 })
	talk({ 1, 3 })
	H.check("G1 add the others", ids() == "Mage,Warrior,Priest", ids())
	local old = H.hook("setPartyMax", 3)
	H.hook("removeMember", "Priest")
	said = talk({ 1, 3 })
	H.hook("setPartyMax", old)
	H.check("G1 party is full", ids() == "Mage,Warrior" and said:find("いっぱい", 1, true) ~= nil, said)
	said = talk({ 2, 1 })
	H.check("G1 remove a member", ids() == "Warrior" and said:find("待っている", 1, true) ~= nil, said)
	said = talk({ 2, 1 })
	H.check("G1 remove someone not in the party", ids() == "Warrior" and said:find("いない", 1, true) ~= nil, said)
	said = talk({ 3 })
	H.check("G1 leave without changes", ids() == "Warrior" and said:find("またおいで", 1, true) ~= nil, said)
end
