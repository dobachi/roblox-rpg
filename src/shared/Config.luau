-- RPG のバランス設定。数値を変えるだけで調整できる。
local Config = {}

Config.Enemies = {
	Slime = { DisplayName = "スライム", MaxHP = 12, Atk = 6, Def = 1, Exp = 5, Gold = 3 },
	Goblin = { DisplayName = "ゴブリン", MaxHP = 28, Atk = 10, Def = 4, Exp = 14, Gold = 10 },
	-- ボス。NoRun = にげられない / ChargeEvery = この間隔で「ためる」→次のターンに ChargePower 倍の攻撃
	-- RequiresQuest = このクエストを受けるまで戦えない / RespawnTime = 個別の復活秒数
	GoblinKing = {
		DisplayName = "ゴブリンキング",
		MaxHP = 140,
		Atk = 15,
		Def = 6,
		Exp = 120,
		Gold = 150,
		Boss = true,
		NoRun = true,
		ChargeEvery = 3,
		ChargePower = 2.2,
		RequiresQuest = "KingHunt",
		RespawnTime = 60,
	},
}

-- レベル1のステータス
Config.Base = { MaxHP = 30, MaxMP = 10, Atk = 9, Def = 3 }
-- レベルアップ時の上昇量
Config.Growth = { MaxHP = 6, MaxMP = 2, Atk = 2, Def = 1 }

Config.FireCost = 3 -- ファイアの消費MP
Config.RunChance = 0.6 -- にげる成功率
Config.RespawnTime = 10 -- 倒した敵が復活するまでの秒数
Config.BattleCooldown = 3 -- 戦闘後に再エンカウントしない秒数
Config.RegenInterval = 3 -- 戦闘外の自然回復間隔（秒）
Config.RegenRate = 0.05 -- 1回の回復量（最大HP/MPに対する割合）

-- 道具屋の品ぞろえ（表示順）
-- kind = "herb": 所持数が増える / kind = "weapon" or "shield": 買うとその場で装備を置き換える
Config.ShopItems = {
	{ Id = "Herb", Name = "薬草", Price = 8, Kind = "herb", Desc = "HPを20回復" },
	{ Id = "CopperSword", Name = "銅の剣", Price = 30, Kind = "weapon", Atk = 4, Desc = "攻撃 +4" },
	{ Id = "IronSword", Name = "鉄の剣", Price = 90, Kind = "weapon", Atk = 9, Desc = "攻撃 +9" },
	{ Id = "WoodShield", Name = "木の盾", Price = 25, Kind = "shield", Def = 3, Desc = "防御 +3" },
}
Config.HerbHeal = 20
Config.MaxHerbs = 9
Config.InnPrice = 10
Config.ShopRange = 15 -- 店員からこの距離以内でないと買えない
Config.AutoSaveInterval = 60 -- 自動保存の間隔（秒）

-- 敵のうろつき（ボスは動かない）
Config.WanderRadius = 12 -- 最初の位置からこの距離まで
Config.WanderSpeed = 4 -- 歩く速さ（スタッド/秒）
Config.WanderPause = { 2, 5 } -- 立ち止まる秒数（最小, 最大）
Config.WanderMaxZ = -12 -- これより北（村・スポーン側）には行かない

-- クエスト（上から順に進む）。むらおさに話しかけて受注・報告する
-- Target の敵を Count 体たおすと達成。報告すると報酬がもらえる
Config.Quests = {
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
Config.QuestAllDone = "村長「そなたのおかげで村は平和になった。\nありがとう。」"

-- エンディング（最後のクエストを報告したときに1回だけ流れる）
Config.Ending = {
	StartDelay = 4, -- 報告のメッセージを読む時間（秒）を置いてから始める
	FadeTime = 2, -- 画面が暗くなるまでの秒数
	LineInterval = 1.8, -- 文章を1行ずつ出す間隔（秒）
	Lines = {
		"ゴブリンキングは倒れ、",
		"草原に静けさが戻った。",
		"",
		"村人たちは勇者の名をたたえ、",
		"その物語をいつまでも語り継いだという。",
	},
	Timeout = 180, -- 「つづける」が押されなくても、この秒数で動けるように戻す
}

-- 戦闘メッセージを1行出す間隔（秒）。クライアントの表示とボスの消え始めをそろえるのに使う
Config.MessageDelay = 0.9
-- 全滅したとき、メッセージが流れ終わってから復活（全回復・スポーン地点へ）するまでの秒数。
-- この間にクライアントは画面を暗くする
Config.ReviveDelay = 2

-- デバッグ用：シナリオのフェーズ（Studio のテストプレイでだけ使える）
-- 画面右端の「フェーズ」ボタンから選ぶか、StartPhase にフェーズの Id を書くと、そのフェーズから始まる。
-- フェーズに飛んだ後は保存しない（セーブデータを上書きしないため）
--   Quest:      いま取り組んでいるクエストの Id（nil なら全クエスト完了）
--   QuestState: "none" 受注前 / "active" 進行中 / "ready" 報告待ち
--   Position:   飛んだ先の位置
--   ResetBoss:  true ならボスを復活させておく
Config.Debug = {
	Enabled = true, -- false にすると Studio でも使えなくする
	StartPhase = nil, -- 例: "beforeBoss"。nil ならセーブデータのとおりに始まる
	Phases = {
		{
			Id = "start",
			Name = "1. はじめから",
			Level = 1,
			Gold = 0,
			Herbs = 0,
			Quest = "GoblinHunt",
			QuestState = "none",
			Position = Vector3.new(0, 4, 0),
		},
		{
			Id = "goblinHunt",
			Name = "2. ゴブリン退治（受注直後）",
			Level = 3,
			Gold = 40,
			Herbs = 3,
			Weapon = "CopperSword",
			Quest = "GoblinHunt",
			QuestState = "active",
			Kills = 6,
			Position = Vector3.new(0, 4, -60),
		},
		{
			Id = "goblinReport",
			Name = "3. ゴブリン退治（報告前）",
			Level = 4,
			Gold = 70,
			Herbs = 3,
			Weapon = "CopperSword",
			Quest = "GoblinHunt",
			QuestState = "ready",
			QuestCount = 3,
			Kills = 10,
			Position = Vector3.new(0, 4, 26),
		},
		{
			Id = "kingHunt",
			Name = "4. ゴブリンキング（受注直後）",
			Level = 6,
			Gold = 60,
			Herbs = 5,
			Weapon = "IronSword",
			Shield = "WoodShield",
			Quest = "KingHunt",
			QuestState = "active",
			Kills = 18,
			Position = Vector3.new(0, 4, 26),
		},
		{
			Id = "beforeBoss",
			Name = "5. ボスの間の前",
			Level = 6,
			Gold = 60,
			Herbs = 5,
			Weapon = "IronSword",
			Shield = "WoodShield",
			Quest = "KingHunt",
			QuestState = "active",
			Kills = 18,
			Position = Vector3.new(0, 4, -128),
			ResetBoss = true,
		},
		{
			Id = "kingReport",
			Name = "6. ボス撃破・報告前",
			Level = 7,
			Gold = 210,
			Herbs = 2,
			Weapon = "IronSword",
			Shield = "WoodShield",
			Quest = "KingHunt",
			QuestState = "ready",
			QuestCount = 1,
			Kills = 19,
			Position = Vector3.new(0, 4, 26),
		},
		{
			Id = "cleared",
			Name = "7. クリア後",
			Level = 7,
			Gold = 510,
			Herbs = 2,
			Weapon = "IronSword",
			Shield = "WoodShield",
			Quest = nil,
			Kills = 19,
			Cleared = true,
			Position = Vector3.new(0, 4, 26),
		},
	},
	-- テスト用のステータス操作（フェーズの一覧の下に出る）。使った後は保存しない
	Actions = {
		{ Id = "boost", Name = "最強にする" },
		{ Id = "heal", Name = "全回復" },
		{ Id = "levelUp", Name = "レベルアップ" },
		{ Id = "rich", Name = "お金・薬草" },
	},
	Boost = { MaxHP = 999, MaxMP = 99, Atk = 99, Def = 99 }, -- 「さいきょうにする」の値（レベルや装備の分はそのまま）
}

function Config.ExpToNext(level)
	return math.floor(10 * level ^ 1.5)
end

return Config
