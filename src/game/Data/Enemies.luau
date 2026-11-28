-- 敵のデータベース。キーは敵の種類（Workspace の敵モデルの属性 EnemyType と同じ）
-- ボス。NoRun = 逃げられない / ChargeEvery = この間隔で「ためる」→次のターンに ChargePower 倍の攻撃
-- RequiresQuest = このクエストを受けるまで戦えない（近づくと LockedText が出る） / RespawnTime = 個別の復活秒数
local Enemies = {
	Slime = { DisplayName = "スライム", MaxHP = 12, Atk = 6, Def = 1, Exp = 5, Gold = 3 },
	Goblin = { DisplayName = "ゴブリン", MaxHP = 28, Atk = 10, Def = 4, Exp = 14, Gold = 10 },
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
		LockedText = "ただならぬ気配を感じる……\n今は近づかないほうがよさそうだ。",
		RespawnTime = 60,
	},
}

return Enemies
