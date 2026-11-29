-- 敵のデータベース。キーは敵の種類（Workspace の敵モデルの属性 EnemyType と同じ）
-- ボス。NoRun = 逃げられない / ChargeEvery = この間隔で「ためる」→次のターンに ChargePower 倍の攻撃
-- 雑魚の動き（MOTHER2 のような）: Chase = { Radius 気づく距離, Speed 速さ, Leash 家から離れてよい距離 }、
--   Flee = { Level, Speed }（主人公のレベルがこれ以上なら、近づくと逃げる）
-- RequiresQuest = このクエストを受けるまで戦えない（近づくと LockedText が出る） / RespawnTime = 個別の復活秒数
-- Troop = 群れ: 一緒に出てくる敵の組み合わせの候補（毎回ひとつ選ぶ。{} なら 1 体だけ）
local Enemies = {
	Slime = {
		DisplayName = "スライム",
		MaxHP = 12,
		Atk = 6,
		Def = 1,
		Exp = 5,
		Gold = 3,
		Chase = { Radius = 12, Speed = 6, Leash = 28 },
		Flee = { Level = 6, Speed = 7 },
		Troop = { {}, {}, { "Slime" } }, -- 3 回に 1 回は 2 体
	},
	Goblin = {
		DisplayName = "ゴブリン",
		MaxHP = 28,
		Atk = 10,
		Def = 4,
		Exp = 14,
		Gold = 10,
		Chase = { Radius = 14, Speed = 9, Leash = 32 },
		Flee = { Level = 12, Speed = 9 },
		Troop = { {}, { "Slime" } }, -- 2 回に 1 回はスライムを連れている
	},
	GoblinKing = {
		DisplayName = "ゴブリンキング",
		MaxHP = 140,
		Atk = 15,
		Def = 6,
		Exp = 120,
		Gold = 150,
		Boss = true,
		Stage = "BossLair", -- 戦う場所（Stages）。書かなければ地域の Stage
		NoRun = true,
		ChargeEvery = 3,
		ChargePower = 2.2,
		RequiresQuest = "KingHunt",
		LockedText = "ただならぬ気配を感じる……\n今は近づかないほうがよさそうだ。",
		RespawnTime = 60,
	},
}

return Enemies
