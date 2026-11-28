-- クエスト（上から順に進む）。村長に話しかけて受注・報告する
-- Target の敵を Count 体倒すと達成。報告すると報酬がもらえる
local Quests = {
	{
		Id = "GoblinHunt",
		Title = "ゴブリン退治",
		Target = "Goblin",
		Count = 3,
		RewardExp = 30,
		RewardGold = 50,
		Offer = "村長「南の草原でゴブリンが増えて困っておる。\n3匹退治してきてはくれんか？」",
		Progress = "村長「ゴブリンは南の草原におる。頼んだぞ。」",
		Done = "村長「おお、ゴブリンを退治してくれたか！\nこれはお礼じゃ。」",
	},
	{
		Id = "KingHunt",
		Title = "ゴブリンキングを倒せ",
		Target = "GoblinKing",
		Count = 1,
		RewardExp = 0,
		RewardGold = 300,
		Offer = "村長「ゴブリンたちを束ねるゴブリンキングが、\n道の先の古い祭壇におる。\nやつは力をためて恐ろしい一撃を放つ。\nためたら身を守るのじゃ。」",
		Progress = "村長「ゴブリンキングは、\n道をまっすぐ南に進んだ先じゃ。\n逃げることはできんぞ。準備を怠るな。」",
		Done = "村長「なんと、ゴブリンキングを倒したのか！\nそなたこそ真の勇者じゃ！」",
	},
}

return Quests
