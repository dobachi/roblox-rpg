-- クエストの進み具合を扱う部品（受注・報告の会話は Story）
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestDefs = require(ReplicatedStorage:WaitForChild("RPG"):WaitForChild("Data"):WaitForChild("Quests"))

local Quests = {}

local indexById = {}
for i, q in ipairs(QuestDefs) do
	indexById[q.Id] = i
end

-- クエストの順番（1から）。知らない Id なら nil
function Quests.indexOf(questId)
	return indexById[questId]
end

-- そのクエストを受注済み（または完了済み）か
function Quests.isUnlocked(player, questId)
	local idx = indexById[questId]
	if not idx then
		return true
	end
	local cur = player:GetAttribute("QuestIndex")
	return cur > idx or (cur == idx and player:GetAttribute("QuestState") ~= "none")
end

-- 敵を倒したとき。進行中のクエストの目標なら数を進め、達成したら log に一行足す
function Quests.onEnemyDefeated(player, enemyType, log)
	local q = QuestDefs[player:GetAttribute("QuestIndex")]
	if q and player:GetAttribute("QuestState") == "active" and q.Target == enemyType then
		local count = math.min(q.Count, player:GetAttribute("QuestCount") + 1)
		player:SetAttribute("QuestCount", count)
		if count >= q.Count then
			player:SetAttribute("QuestState", "ready")
			table.insert(log, ("クエスト「%s」達成！ 村長に報告しよう。"):format(q.Title))
		end
	end
end

return Quests
