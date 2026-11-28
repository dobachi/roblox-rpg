-- コモンイベント：どのイベントからも { Common = "Id" } で呼べるコマンドの列。
-- 話し手は呼び出したイベントの Speaker になる。書き方は docs/EVENTS.md
local Config = require(script.Parent.Parent:WaitForChild("Config"))

local CommonEvents = {}

-- 宿屋：泊まるか聞いて、お金を取って全回復する
CommonEvents.Inn = {
	{
		Text = ("旅の宿へようこそ。\n一晩 %d ゴールドです。泊まっていきますか？"):format(
			Config.InnPrice
		),
	},
	{ Choice = { "泊まる", "やめる" } },
	{
		If = { { Result = 1 } },
		Then = {
			{
				If = { { Full = true } },
				Then = { { Text = "今は疲れていないようですね。\nまたどうぞ。" } },
				Else = {
					{ TakeGold = Config.InnPrice },
					{
						If = { { Result = 1 } },
						Then = {
							{ Text = "おやすみなさい……" },
							{ Heal = true },
							{ SetRespawn = "Village.Inn" }, -- 全滅したら宿屋の前に戻る
							{ Text = "HP と MP が全回復した！", Speaker = "" },
						},
						Else = { { Text = "お金が足りないようですね。" } },
					},
				},
			},
		},
		Else = { { Text = "またどうぞ。" } },
	},
}

return CommonEvents
