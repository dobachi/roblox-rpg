-- シナリオの部品：村長との会話（クエストの受注と報告）と、エンディング
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local S = require(script.Parent)
local RPG = ReplicatedStorage:WaitForChild("RPG")
local Config = require(RPG:WaitForChild("Config"))
local QuestDefs = require(RPG:WaitForChild("Data"):WaitForChild("Quests"))
local StoryText = require(RPG.Data:WaitForChild("Story"))
local Remotes = RPG:WaitForChild("Remotes")
local Notice = Remotes:WaitForChild("Notice")
local Ending = Remotes:WaitForChild("Ending")
local EndingDone = Remotes:WaitForChild("EndingDone")

local Story = {}

-- エンディングを始める。プレイヤーは「続ける」が押されるまで動けない
function Story.startEnding(player)
	player:SetAttribute("Cleared", true)
	player:SetAttribute("InEnding", true)
	S.PlayerData.setFrozen(player, true)
	Ending:FireClient(player, {
		level = player:GetAttribute("Level"),
		kills = player:GetAttribute("Kills"),
		gold = player:GetAttribute("Gold"),
	})
	-- 押されないまま放置されても、いずれ動けるようにする
	task.delay(Config.Ending.StartDelay + Config.Ending.Timeout, function()
		if player.Parent and player:GetAttribute("InEnding") then
			player:SetAttribute("InEnding", false)
			S.PlayerData.setFrozen(player, false)
		end
	end)
end

-- エンディングを取り消して、動けるようにする（デバッグでフェーズを切り替えたときなど）
function Story.cancelEnding(player)
	if player:GetAttribute("InEnding") then
		player:SetAttribute("InEnding", false)
		S.PlayerData.setFrozen(player, false)
	end
end

-- 村長に話しかけた
function Story.talkToElder(player)
	if S.Battle.isInBattle(player) or player:GetAttribute("InEnding") then
		return
	end
	local idx = player:GetAttribute("QuestIndex")
	local q = QuestDefs[idx]
	if not q then
		Notice:FireClient(player, StoryText.QuestAllDone)
		return
	end
	local state = player:GetAttribute("QuestState")
	if state == "none" then
		player:SetAttribute("QuestCount", 0)
		player:SetAttribute("QuestState", "active")
		Notice:FireClient(player, q.Offer .. ("\n\nクエスト「%s」を受けた！"):format(q.Title))
	elseif state == "active" then
		Notice:FireClient(
			player,
			q.Progress .. ("\n（%s　%d/%d）"):format(q.Title, player:GetAttribute("QuestCount"), q.Count)
		)
	elseif state == "ready" then
		local msg = { q.Done }
		if q.RewardGold > 0 then
			S.PlayerData.setGold(player, player:GetAttribute("Gold") + q.RewardGold)
			table.insert(msg, ("%d ゴールドをもらった！"):format(q.RewardGold))
		end
		if q.RewardExp > 0 then
			table.insert(msg, ("経験値を %d もらった！"):format(q.RewardExp))
			S.PlayerData.addExp(player, q.RewardExp, msg)
		end
		player:SetAttribute("QuestIndex", idx + 1)
		player:SetAttribute("QuestState", "none")
		player:SetAttribute("QuestCount", 0)
		if QuestDefs[idx + 1] then
			table.insert(msg, "（もう一度話しかけてみよう）")
		end
		Notice:FireClient(player, table.concat(msg, "\n"))
		-- 最後のクエストを初めて報告したらエンディング
		if not QuestDefs[idx + 1] and not player:GetAttribute("Cleared") then
			Story.startEnding(player)
		end
	end
end

function Story.init()
	local elder = workspace:WaitForChild("Village"):WaitForChild("Elder")
	elder.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(Story.talkToElder)
	-- 「続ける」が押された
	EndingDone.OnServerEvent:Connect(Story.cancelEnding)
end

return Story
