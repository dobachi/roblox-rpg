-- RPG のバランス設定。数値を変えるだけで調整できる。
local Config = {}

Config.Enemies = {
	Slime = { DisplayName = "スライム", MaxHP = 12, Atk = 6, Def = 1, Exp = 5, Gold = 3 },
	Goblin = { DisplayName = "ゴブリン", MaxHP = 28, Atk = 10, Def = 4, Exp = 14, Gold = 10 },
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

function Config.ExpToNext(level)
	return math.floor(10 * level ^ 1.5)
end

return Config
