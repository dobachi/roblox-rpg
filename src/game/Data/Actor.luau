-- 主人公（RPG ツクールの Actors・Classes）。レベル1の値・レベルごとの増え方・経験値・覚える技
return {
	Base = { MaxHP = 30, MaxMP = 10, Atk = 9, Def = 3 },
	Growth = { MaxHP = 6, MaxMP = 2, Atk = 2, Def = 1 },
	-- 次のレベルまでの経験値 = floor(Base × レベル ^ Power)
	ExpCurve = { Base = 10, Power = 1.5 },
	-- 覚える技（そのレベルになると使える）
	Skills = {
		{ Level = 1, Skill = "Fire" },
		{ Level = 3, Skill = "Heal" },
	},
}
