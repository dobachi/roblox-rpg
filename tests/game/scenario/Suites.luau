-- このゲームの検証の一覧と、各検証の前にすること（基本部品の RunAll が読む）
return {
	Order = {
		"Save",
		"Town",
		"Wander",
		"BattleTiming",
		"Layout",
		"BattleMenu",
		"BattleView",
		"FieldMenu",
		"EquipView",
		"StatesTest",
		"AreasTest",
		"VillageEvents",
		"DebugPhases",
		"QuestBoss",
		"Ending",
	},
	-- 倒されたボスが残っていると次の検証に響くので、毎回復活させる
	beforeEach = function(H)
		H.hook("reviveEnemy", "GoblinKing")
	end,
}
