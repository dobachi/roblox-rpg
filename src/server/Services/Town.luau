-- 村の施設の部品：道具屋と宿屋
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local S = require(script.Parent)
local RPG = ReplicatedStorage:WaitForChild("RPG")
local Config = require(RPG:WaitForChild("Config"))
local Items = require(RPG:WaitForChild("Data"):WaitForChild("Items"))
local Remotes = RPG:WaitForChild("Remotes")
local ShopOpen = Remotes:WaitForChild("ShopOpen")
local ShopBuy = Remotes:WaitForChild("ShopBuy")
local Notice = Remotes:WaitForChild("Notice")

local Town = {}
local shopkeeper -- workspace.Village.Shopkeeper（init で設定）

local function isNear(player, npcModel)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return root ~= nil and (root.Position - npcModel:GetPivot().Position).Magnitude <= Config.ShopRange
end

local function shopList()
	local list = {}
	for _, item in ipairs(Items) do
		table.insert(list, { Id = item.Id, Name = item.Name, Price = item.Price, Kind = item.Kind, Desc = item.Desc })
	end
	return list
end

-- 買う。クライアントから来た Id は信用せず、ここで全部確かめる
local function onBuy(player, itemId)
	if S.Battle.isInBattle(player) or typeof(itemId) ~= "string" then
		return
	end
	local item = S.PlayerData.itemsById[itemId]
	if not item then
		return
	end
	if not isNear(player, shopkeeper) then
		Notice:FireClient(player, "店から離れすぎている。")
		return
	end
	local gold = player:GetAttribute("Gold")

	if item.Kind == "herb" and player:GetAttribute("Herbs") >= Config.MaxHerbs then
		Notice:FireClient(player, ("薬草は %d 個までしか持てない。"):format(Config.MaxHerbs))
		return
	end
	if
		item.Kind == "weapon" and player:GetAttribute("Weapon") == item.Id
		or item.Kind == "shield" and player:GetAttribute("Shield") == item.Id
	then
		Notice:FireClient(player, ("%sはもう装備している。"):format(item.Name))
		return
	end
	if gold < item.Price then
		Notice:FireClient(player, "お金が足りない！")
		return
	end

	S.PlayerData.setGold(player, gold - item.Price)
	if item.Kind == "herb" then
		player:SetAttribute("Herbs", player:GetAttribute("Herbs") + 1)
		Notice:FireClient(player, "薬草を買った。")
	elseif item.Kind == "weapon" then
		player:SetAttribute("Weapon", item.Id)
		player:SetAttribute("EquipAtk", item.Atk)
		Notice:FireClient(player, ("%sを装備した！"):format(item.Name))
	elseif item.Kind == "shield" then
		player:SetAttribute("Shield", item.Id)
		player:SetAttribute("EquipDef", item.Def)
		Notice:FireClient(player, ("%sを装備した！"):format(item.Name))
	end
end

function Town.useInn(player)
	if S.Battle.isInBattle(player) then
		return
	end
	if
		player:GetAttribute("HP") >= player:GetAttribute("MaxHP")
		and player:GetAttribute("MP") >= player:GetAttribute("MaxMP")
	then
		Notice:FireClient(player, "今は疲れていないようだ。")
		return
	end
	local gold = player:GetAttribute("Gold")
	if gold < Config.InnPrice then
		Notice:FireClient(
			player,
			("一晩 %d ゴールドです。\nお金が足りないようですね。"):format(Config.InnPrice)
		)
		return
	end
	S.PlayerData.setGold(player, gold - Config.InnPrice)
	player:SetAttribute("HP", player:GetAttribute("MaxHP"))
	player:SetAttribute("MP", player:GetAttribute("MaxMP"))
	Notice:FireClient(player, "おやすみなさい……\nHPとMPが全回復した！")
end

function Town.init()
	local village = workspace:WaitForChild("Village")
	shopkeeper = village:WaitForChild("Shopkeeper")
	local innkeeper = village:WaitForChild("Innkeeper")
	shopkeeper.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(function(player)
		if not S.Battle.isInBattle(player) then
			ShopOpen:FireClient(player, shopList())
		end
	end)
	ShopBuy.OnServerEvent:Connect(onBuy)
	innkeeper.PrimaryPart:WaitForChild("Prompt").Triggered:Connect(Town.useInn)
end

return Town
