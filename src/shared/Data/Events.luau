-- イベント（RPG ツクール方式）。キーがイベントの Id。書き方は docs/EVENTS.md
--   Speaker  会話窓に出す名前（Text ごとに Speaker で変えられる。"" なら名前なし）
--   Trigger  "Talk"（話しかける）/ "Touch"（Region に入る）/ "Autorun"（条件を満たしたら自動で1回）
--   Target   Talk のとき、話しかける相手（workspace からの道筋。例 "Village.Elder"）
--   Prompt   Talk のときの表示 { Action = "話す", Object = "村長" }（省くと相手に付いているまま）
--   Region   Touch のときの範囲 { Center = Vector3, Size = Vector3 }
--   Pages    ページのリスト。出現条件 Conditions をすべて満たすページのうち、いちばん下のページの Commands を実行する
local Events = {}

-- 村長：クエストの受注と報告。最後の報告でエンディング
Events.Elder = {
	Speaker = "村長",
	Trigger = "Talk",
	Target = "Village.Elder",
	Pages = {
		-- 1つめのクエスト：受注前
		{
			Conditions = { { Quest = "GoblinHunt", State = "none" } },
			Commands = {
				{
					Text = "南の草原でゴブリンが増えて困っておる。\n3匹退治してきてはくれんか？",
				},
				{ Choice = { "引き受ける", "やめておく" } },
				{
					If = { { Result = 1 } },
					Then = { { Text = "おお、ありがたい！" }, { StartQuest = "GoblinHunt" } },
					Else = { { Text = "そうか……。\n気が変わったら、また来ておくれ。" } },
				},
			},
		},
		-- 進行中
		{
			Conditions = { { Quest = "GoblinHunt", State = "active" } },
			Commands = {
				{ Text = "ゴブリンは南の草原におる。頼んだぞ。\n（{progress:GoblinHunt}）" },
			},
		},
		-- 報告
		{
			Conditions = { { Quest = "GoblinHunt", State = "ready" } },
			Commands = {
				{ Text = "おお、ゴブリンを退治してくれたか！\nこれはお礼じゃ。" },
				{ CompleteQuest = "GoblinHunt" },
				{ Text = "（もう一度話しかけてみよう）", Speaker = "" },
			},
		},
		-- 2つめのクエスト：受注前
		{
			Conditions = { { Quest = "GoblinHunt", State = "done" }, { Quest = "KingHunt", State = "none" } },
			Commands = {
				{
					Text = "ゴブリンたちを束ねるゴブリンキングが、\n道の先の古い祭壇におる。",
				},
				{
					Text = "やつは力をためて恐ろしい一撃を放つ。\nためたら身を守るのじゃ。",
				},
				{ StartQuest = "KingHunt" },
			},
		},
		-- 進行中
		{
			Conditions = { { Quest = "KingHunt", State = "active" } },
			Commands = {
				{ Text = "ゴブリンキングは、\n道をまっすぐ南に進んだ先じゃ。" },
				{ Text = "逃げることはできんぞ。準備を怠るな。" },
			},
		},
		-- 報告 → エンディング
		{
			Conditions = { { Quest = "KingHunt", State = "ready" } },
			Commands = {
				{
					Text = "なんと、ゴブリンキングを倒したのか！\nそなたこそ真の勇者じゃ！",
				},
				{ CompleteQuest = "KingHunt" },
				{ Ending = true },
			},
		},
		-- すべて終わった後
		{
			Conditions = { { Quest = "KingHunt", State = "done" } },
			Commands = {
				{ Text = "そなたのおかげで村は平和になった。\nありがとう。" },
			},
		},
	},
}

-- 道具屋：あいさつしてお店を開く
Events.Shopkeeper = {
	Speaker = "道具屋",
	Trigger = "Talk",
	Target = "Village.Shopkeeper",
	Pages = {
		{ Commands = { { Text = "いらっしゃい！\n何にしましょう？" }, { OpenShop = "Village" } } },
	},
}

-- 宿屋：コモンイベント Inn を呼ぶ
Events.Innkeeper = {
	Speaker = "宿屋",
	Trigger = "Talk",
	Target = "Village.Innkeeper",
	Prompt = { Action = "話す", Object = "宿屋" },
	Pages = {
		{ Commands = { { Common = "Inn" } } },
	},
}

-- 村の外の看板
Events.Sign = {
	Speaker = "",
	Trigger = "Talk",
	Target = "Scenery.SignBoard",
	Prompt = { Action = "読む", Object = "看板" },
	Pages = {
		{
			Commands = {
				{
					Text = "「この先、モンスター出没注意」\n南の草原にはゴブリンが出るという。",
				},
			},
		},
	},
}

-- ボスの間の入口：はじめて近づいたときだけ警告する（セルフフラグ A で1回きり）
Events.BossGate = {
	Speaker = "",
	Trigger = "Touch",
	Region = { Center = Vector3.new(0, 4, -141), Size = Vector3.new(14, 10, 4) },
	Pages = {
		{
			Conditions = { { NotSelfFlag = "A" } },
			Commands = {
				{ Text = "ただならぬ気配がする……。\nこの先に何かがいるようだ。" },
				{ SetSelfFlag = "A" },
			},
		},
	},
}

return Events
