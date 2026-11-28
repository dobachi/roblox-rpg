--!strict
-- セーブデータの補正（純粋な関数。単体テストあり）
-- 読み込んだデータの型や範囲がおかしくても、遊べる値に直して返す
local SaveData = {}

export type Clean = {
	Level: number,
	Exp: number,
	Gold: number,
	Herbs: number,
	Weapon: string,
	Shield: string,
	QuestIndex: number,
	QuestState: string,
	QuestCount: number,
	Kills: number,
	Cleared: boolean,
}

export type Context = {
	expToNext: (level: number) -> number,
	maxHerbs: number,
	items: { [string]: { Kind: string } }, -- Id → アイテム
	quests: { { Count: number } }, -- 上から順のクエスト
}

local QUEST_STATES = { none = true, active = true, ready = true }

local function num(v: any, lo: number, hi: number): number?
	if typeof(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(math.floor(v), lo, hi)
end

function SaveData.sanitize(data: any, ctx: Context): Clean
	if typeof(data) ~= "table" then
		data = {}
	end
	local level = num(data.Level, 1, 999) or 1
	local weapon = ctx.items[data.Weapon]
	local shield = ctx.items[data.Shield]
	local questIndex = num(data.QuestIndex, 1, #ctx.quests + 1) or 1
	local quest = ctx.quests[questIndex]
	local state = QUEST_STATES[data.QuestState] and data.QuestState or "none"
	if not quest then
		state = "none"
	end
	return {
		Level = level,
		Exp = num(data.Exp, 0, ctx.expToNext(level) - 1) or 0,
		Gold = num(data.Gold, 0, 1e9) or 0,
		Herbs = num(data.Herbs, 0, ctx.maxHerbs) or 0,
		Weapon = (weapon and weapon.Kind == "weapon") and data.Weapon or "",
		Shield = (shield and shield.Kind == "shield") and data.Shield or "",
		QuestIndex = questIndex,
		QuestState = state,
		QuestCount = quest and (num(data.QuestCount, 0, quest.Count) or 0) or 0,
		Kills = num(data.Kills, 0, 1e9) or 0,
		Cleared = data.Cleared == true,
	}
end

return SaveData
