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
		"PartyTest",
		"GuildTest",
		"PartyMenu",
		"BattleParty",
		"PartyStates",
		"Church",
		"FollowersTest",
		"TacticsTest",
		"TroopTest",
		"LooksTest",
		"StatesTest",
		"AreasTest",
		"VillageEvents",
		"DebugPhases",
		"QuestBoss",
		"Ending",
	},
	-- 敵の復活・家に戻す・戦闘やお店の後片づけは、基本部品の RunAll（H.clean）が毎回する。
	-- このゲームだけの準備が要るときは beforeEach = function(H) … end を書く
}
