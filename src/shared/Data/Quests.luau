-- クエスト（上から順に進む）。受注と報告はイベント（Data/Events の村長）で行う
-- Target の敵を Count 体倒すと達成。報告すると報酬がもらえる
local Quests = {
	{
		Id = "GoblinHunt",
		Title = "ゴブリン退治",
		Target = "Goblin",
		Count = 3,
		RewardExp = 30,
		RewardGold = 50,
	},
	{
		Id = "KingHunt",
		Title = "ゴブリンキングを倒せ",
		Target = "GoblinKing",
		Count = 1,
		RewardExp = 0,
		RewardGold = 300,
	},
}

return Quests
