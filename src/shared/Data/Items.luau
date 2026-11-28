-- 道具・武器・防具のデータベース（道具屋の品ぞろえの順）
-- kind = "herb": 所持数が増える / kind = "weapon" or "shield": 買うとその場で装備を置き換える
local Items = {
	{ Id = "Herb", Name = "薬草", Price = 8, Kind = "herb", Desc = "HPを20回復" },
	{ Id = "CopperSword", Name = "銅の剣", Price = 30, Kind = "weapon", Atk = 4, Desc = "攻撃 +4" },
	{ Id = "IronSword", Name = "鉄の剣", Price = 90, Kind = "weapon", Atk = 9, Desc = "攻撃 +9" },
	{ Id = "WoodShield", Name = "木の盾", Price = 25, Kind = "shield", Def = 3, Desc = "防御 +3" },
}

return Items
