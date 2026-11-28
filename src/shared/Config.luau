-- RPG のバランス設定。数値を変えるだけで調整できる。
local Config = {}

Config.Enemies = {
	Slime = { DisplayName = "スライム", MaxHP = 12, Atk = 6, Def = 1, Exp = 5, Gold = 3 },
	Goblin = { DisplayName = "ゴブリン", MaxHP = 28, Atk = 10, Def = 4, Exp = 14, Gold = 10 },
	-- ボス。NoRun = にげられない / ChargeEvery = この間隔で「ためる」→次のターンに ChargePower 倍の攻撃
	-- RequiresQuest = このクエストを受けるまで戦えない / RespawnTime = 個別の復活秒数
	GoblinKing = {
		DisplayName = "ゴブリンキング", MaxHP = 140, Atk = 15, Def = 6, Exp = 120, Gold = 150,
		Boss = true, NoRun = true, ChargeEvery = 3, ChargePower = 2.2,
		RequiresQuest = "KingHunt", RespawnTime = 60,
	},
}

-- レベル1のステータス
Config.Base = { MaxHP = 30, MaxMP = 10, Atk = 9, Def = 3 }
-- レベルアップ時の上昇量
Config.Growth = { MaxHP = 6, MaxMP = 2, Atk = 2, Def = 1 }

Config.FireCost = 3          -- ファイアの消費MP
Config.RunChance = 0.6       -- にげる成功率
Config.RespawnTime = 10      -- 倒した敵が復活するまでの秒数
Config.BattleCooldown = 3    -- 戦闘後に再エンカウントしない秒数
Config.RegenInterval = 3     -- 戦闘外の自然回復間隔（秒）
Config.RegenRate = 0.05      -- 1回の回復量（最大HP/MPに対する割合）

-- 道具屋の品ぞろえ（表示順）
-- kind = "herb": 所持数が増える / kind = "weapon" or "shield": 買うとその場で装備を置き換える
Config.ShopItems = {
	{ Id = "Herb", Name = "やくそう", Price = 8, Kind = "herb", Desc = "HPを 20 かいふく" },
	{ Id = "CopperSword", Name = "どうのつるぎ", Price = 30, Kind = "weapon", Atk = 4, Desc = "こうげき +4" },
	{ Id = "IronSword", Name = "てつのつるぎ", Price = 90, Kind = "weapon", Atk = 9, Desc = "こうげき +9" },
	{ Id = "WoodShield", Name = "きのたて", Price = 25, Kind = "shield", Def = 3, Desc = "ぼうぎょ +3" },
}
Config.HerbHeal = 20
Config.MaxHerbs = 9
Config.InnPrice = 10
Config.ShopRange = 15   -- 店員からこの距離以内でないと買えない
Config.AutoSaveInterval = 60 -- 自動保存の間隔（秒）

-- 敵のうろつき（ボスは動かない）
Config.WanderRadius = 12        -- 最初の位置からこの距離まで
Config.WanderSpeed = 4          -- 歩く速さ（スタッド/秒）
Config.WanderPause = { 2, 5 }   -- 立ち止まる秒数（最小, 最大）
Config.WanderMaxZ = -12         -- これより北（村・スポーン側）には行かない

-- クエスト（上から順に進む）。むらおさに話しかけて受注・報告する
-- Target の敵を Count 体たおすと達成。報告すると報酬がもらえる
Config.Quests = {
	{
		Id = "GoblinHunt", Title = "ゴブリンたいじ", Target = "Goblin", Count = 3,
		RewardExp = 30, RewardGold = 50,
		Offer = "むらおさ「みなみの そうげんに ゴブリンが ふえて こまっておる。\n3びき たいじ してきては くれんか？」",
		Progress = "むらおさ「ゴブリンは みなみの そうげんに おる。たのんだぞ。」",
		Done = "むらおさ「おお、ゴブリンを たいじ してくれたか！ これは おれいじゃ。」",
	},
	{
		Id = "KingHunt", Title = "ゴブリンキングを たおせ", Target = "GoblinKing", Count = 1,
		RewardExp = 0, RewardGold = 300,
		Offer = "むらおさ「ゴブリンたちを たばねる ゴブリンキングが みちの さきの どうくつに おる。\nやつは ちからを ためて おそろしい いちげきを はなつ。ためたら みを まもるのじゃ。」",
		Progress = "むらおさ「ゴブリンキングは みちを まっすぐ みなみに すすんだ さきじゃ。\nにげることは できんぞ。じゅんびを おこたるな。」",
		Done = "むらおさ「なんと、ゴブリンキングを たおしたのか！ そなたこそ まことの ゆうしゃじゃ！」",
	},
}
Config.QuestAllDone = "むらおさ「そなたの おかげで むらは へいわに なった。ありがとう。」"

-- エンディング（最後のクエストを報告したときに1回だけ流れる）
Config.Ending = {
	StartDelay = 4,     -- 報告のメッセージを読む時間（秒）を置いてから始める
	FadeTime = 2,       -- 画面が暗くなるまでの秒数
	LineInterval = 1.8, -- 文章を1行ずつ出す間隔（秒）
	Lines = {
		"ゴブリンキングは たおれ、",
		"そうげんに しずけさが もどった。",
		"",
		"むらびとたちは ゆうしゃの なを たたえ、",
		"その ものがたりを いつまでも かたりついだという。",
	},
	Timeout = 180,      -- 「つづける」が押されなくても、この秒数で動けるように戻す
}

-- 戦闘メッセージを1行出す間隔（秒）。クライアントの表示とボスの消え始めをそろえるのに使う
Config.MessageDelay = 0.9
-- 全滅したとき、メッセージが流れ終わってから復活（全回復・スポーン地点へ）するまでの秒数。
-- この間にクライアントは画面を暗くする
Config.ReviveDelay = 2

function Config.ExpToNext(level)
	return math.floor(10 * level ^ 1.5)
end

return Config
