-- このゲームの検証の一覧と、各検証の前にすること（基本部品の RunAll が読む）
return {
	Order = {
		"Save",
		"Town",
		"Wander",
		"EnemyChase",
		"BattleTiming",
		"Layout",
		"BattleMenu",
		"BattleView",
		"BattleUX",
		"FieldMenu",
		"EquipView",
		"StatesTest",
		"AreasTest",
		"VillageEvents",
		"DebugPhases",
		"QuestBoss",
		"Ending",
	},
	-- 倒されたボスや、追いかけて動いた敵が残っていると次の検証に響くので、毎回元に戻す
	beforeEach = function(H)
		H.hook("reviveEnemy", "GoblinKing")
		H.hook("homeEnemies") -- 追いかけて動いた敵を家に戻す
	end,
}
