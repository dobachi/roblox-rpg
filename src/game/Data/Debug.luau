-- デバッグ用のデータ（Studio のテストプレイでだけ使える）
-- フェーズ: シナリオの途中の状態。「デバッグ」ボタンのメニューの「フェーズ」か Config.Debug.StartPhase で選ぶ
--   Quest:      いま取り組んでいるクエストの Id（nil なら全クエスト完了）
--   QuestState: "none" 受注前 / "active" 進行中 / "ready" 報告待ち
--   Level・Gold: レベルとお金
--   Items:      持ち物 { Id = 数 }（道具・武器・防具）。Weapon・Armor はそのうち装備するもの
--   Position:   飛んだ先の位置
--   ReviveEnemies: 復活させておく敵の名前のリスト（倒されたボスを戻すなど）
local Debug = {}

Debug.Phases = {
	{
		Id = "start",
		Name = "1. はじめから",
		Level = 1,
		Gold = 0,
		Items = {},
		Quest = "GoblinHunt",
		QuestState = "none",
		Position = Vector3.new(0, 4, 0),
	},
	{
		Id = "goblinHunt",
		Name = "2. ゴブリン退治（受注直後）",
		Level = 3,
		Gold = 40,
		Items = { Herb = 3 },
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
		Items = { Herb = 3 },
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
		Items = { Herb = 5 },
		Weapon = "IronSword",
		Armor = "WoodShield",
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
		Items = { Herb = 5 },
		Weapon = "IronSword",
		Armor = "WoodShield",
		Quest = "KingHunt",
		QuestState = "active",
		Kills = 18,
		Position = Vector3.new(0, 4, -128),
		ReviveEnemies = { "GoblinKing" },
	},
	{
		Id = "kingReport",
		Name = "6. ボス撃破・報告前",
		Level = 7,
		Gold = 210,
		Items = { Herb = 2 },
		Weapon = "IronSword",
		Armor = "WoodShield",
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
		Items = { Herb = 2 },
		Weapon = "IronSword",
		Armor = "WoodShield",
		Quest = nil,
		Kills = 19,
		Cleared = true,
		Position = Vector3.new(0, 4, 26),
	},
}

-- 主人公の操作（デバッグメニューの「キャラクター」で主人公を選ぶと出る）。使った後は保存しない。
-- 仲間の操作（加える／外す・最強・レベルアップ・全回復）と、道具・敵・移動の操作は基本部品が自動で作る
Debug.Actions = {
	{ Id = "boost", Name = "最強にする" },
	{ Id = "heal", Name = "全回復" },
	{ Id = "levelUp", Name = "レベルアップ" },
}
-- 仲間・道具・敵・移動の操作は、データベース（Data/Actors・Items・Weapons・Armors・Areas）から自動で作る

-- 「道具」の「お金と道具をまとめてもらう」でもらうもの
Debug.Rich = { Gold = 1000, Items = { Herb = 9 } }

-- 「最強にする」の値（レベルや装備の分はそのまま）。
-- 攻撃 999 ならボスも1撃、防御 999 なら受けるダメージは最低の 1 になる（ファイアはレベルで決まるので変わらない）
Debug.Boost = { MaxHP = 999, MaxMP = 99, Atk = 999, Def = 999 }

return Debug
