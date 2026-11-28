-- ステータス表示（HUD）とターン制バトル画面。表示と入力だけを担当し、計算はサーバーが行う。
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local Remotes = ReplicatedStorage:WaitForChild("RPG"):WaitForChild("Remotes")
local BattleStart = Remotes:WaitForChild("BattleStart")
local BattleCommand = Remotes:WaitForChild("BattleCommand")
local BattleUpdate = Remotes:WaitForChild("BattleUpdate")
local BattleEnd = Remotes:WaitForChild("BattleEnd")
local ShopOpen = Remotes:WaitForChild("ShopOpen")
local ShopBuy = Remotes:WaitForChild("ShopBuy")
local Notice = Remotes:WaitForChild("Notice")
local Ending = Remotes:WaitForChild("Ending")
local EndingDone = Remotes:WaitForChild("EndingDone")
local DebugJump = Remotes:WaitForChild("DebugJump")
local DebugAction = Remotes:WaitForChild("DebugAction")
local Config = require(ReplicatedStorage.RPG:WaitForChild("Config"))
local Quests = require(ReplicatedStorage.RPG:WaitForChild("Data"):WaitForChild("Quests"))
local Story = require(ReplicatedStorage.RPG.Data:WaitForChild("Story"))
local DebugData = require(ReplicatedStorage.RPG.Data:WaitForChild("Debug"))

local MESSAGE_DELAY = Config.MessageDelay
local FONT = Enum.Font.SourceSansBold
local WHITE = Color3.new(1, 1, 1)

---------------------------------------------------------------- UI 部品
local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

-- ドラクエ風の「黒地に白枠」ウィンドウ
local function window(props, parent)
	local f = make("Frame", props, parent)
	f.BackgroundColor3 = Color3.fromRGB(10, 10, 30)
	f.BackgroundTransparency = 0 -- 透けると後ろの名札などが重なって見えるので、不透明にする
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, f)
	make("UIStroke", { Color = WHITE, Thickness = 3 }, f)
	make("UIPadding", {
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 12),
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
	}, f)
	return f
end

local function text(props, parent)
	local t = make("TextLabel", {
		BackgroundTransparency = 1,
		Font = FONT,
		TextColor3 = WHITE,
		TextSize = 22,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	for k, v in pairs(props) do
		t[k] = v
	end
	return t
end

local function bar(color, props, parent)
	local bg = make("Frame", { BackgroundColor3 = Color3.fromRGB(40, 40, 40), BorderSizePixel = 0 }, parent)
	for k, v in pairs(props) do
		bg[k] = v
	end
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, bg)
	local fill = make("Frame", { BackgroundColor3 = color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, bg)
	make("UICorner", { CornerRadius = UDim.new(0, 4) }, fill)
	return function(ratio)
		ratio = math.clamp(ratio, 0, 1)
		TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.fromScale(ratio, 1) }):Play()
	end
end

-- ウィンドウは画面の安全領域（ノッチなどを避けた範囲）に置くが、
-- 戦闘の暗い背景は画面の端まで塗りたいので、安全領域の外にも描けるようにしておく
local gui = make("ScreenGui", {
	Name = "RPG",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ClipToDeviceSafeArea = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

-- 画面が小さい（スマホなど）ときは true。配置は下の「画面サイズに合わせた配置」で決める
local compact = false

---------------------------------------------------------------- HUD
-- 左上はチャット、右上はプレイヤー一覧が使うので、上部中央に置く。
-- フィールドでは1行の細いバー（hudBar）にして、正面の遠くの景色（敵やボス）を隠さないようにする。
-- 戦闘中は詳しい HUD（hud）に切り替える
local hud = window({
	Name = "HUD",
	Size = UDim2.fromOffset(300, 144),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	ZIndex = 10,
	Visible = false,
}, gui)
local hudTitle = text({ Size = UDim2.new(1, 0, 0, 24), Text = "" }, hud)
local hpText = text({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 28), TextSize = 18 }, hud)
local setHP =
	bar(Color3.fromRGB(80, 220, 100), { Size = UDim2.new(0.55, 0, 0, 10), Position = UDim2.new(0.45, 0, 0, 34) }, hud)
local mpText = text({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 52), TextSize = 18 }, hud)
local setMP =
	bar(Color3.fromRGB(80, 150, 255), { Size = UDim2.new(0.55, 0, 0, 10), Position = UDim2.new(0.45, 0, 0, 58) }, hud)
local expText = text({ Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 76), TextSize = 18 }, hud)
local setEXP =
	bar(Color3.fromRGB(240, 200, 60), { Size = UDim2.new(0.55, 0, 0, 10), Position = UDim2.new(0.45, 0, 0, 82) }, hud)
local invText = text({
	Size = UDim2.new(1, 0, 0, 20),
	Position = UDim2.fromOffset(0, 102),
	TextSize = 18,
	TextColor3 = Color3.fromRGB(255, 220, 120),
}, hud)

-- フィールド用の1行バー：名前 Lv ｜ HP ▬ ｜ MP ▬ ｜ EXP ▬ ｜ お金
local BAR_W, BAR_H = 640, 40
local hudBar = window({
	Name = "HudBar",
	Size = UDim2.fromOffset(BAR_W, BAR_H),
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 16),
	ZIndex = 10,
}, gui)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	Padding = UDim.new(0, 6),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, hudBar)
local function barText(order, width, props)
	local t = text(
		{ LayoutOrder = order, Size = UDim2.new(0, width, 1, 0), TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd },
		hudBar
	)
	for k, v in pairs(props or {}) do
		t[k] = v
	end
	return t
end
local barTitle = barText(1, 176)
local barHPText = barText(2, 76)
local setBarHP = bar(Color3.fromRGB(80, 220, 100), { LayoutOrder = 3, Size = UDim2.fromOffset(60, 8) }, hudBar)
local barMPText = barText(4, 68)
local setBarMP = bar(Color3.fromRGB(80, 150, 255), { LayoutOrder = 5, Size = UDim2.fromOffset(44, 8) }, hudBar)
barText(6, 30, { Text = "EXP" })
local setBarEXP = bar(Color3.fromRGB(240, 200, 60), { LayoutOrder = 7, Size = UDim2.fromOffset(44, 8) }, hudBar)
local barGold =
	barText(8, 52, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(255, 220, 120) })

-- 戦闘中は、HUD を属性ではなく「いま表示しているメッセージ時点の数値」で描く。
-- サーバーは結果をすぐ属性に反映するが、メッセージは1行ずつ時間をかけて出すため
local displayStats = nil -- 戦闘中だけテーブル。nil なら属性をそのまま使う

local function refreshHUD()
	local a = function(n)
		if displayStats and displayStats[n] ~= nil then
			return displayStats[n]
		end
		return player:GetAttribute(n) or 0
	end
	if player:GetAttribute("Level") == nil then
		return
	end
	-- エンディングを見たら名前に ★
	hudTitle.Text = ("%s%s   Lv %d"):format(
		player:GetAttribute("Cleared") and "★ " or "",
		player.DisplayName,
		a("Level")
	)
	hpText.Text = ("HP %d/%d"):format(a("HP"), a("MaxHP"))
	mpText.Text = ("MP %d/%d"):format(a("MP"), a("MaxMP"))
	expText.Text = ("EXP %d/%d"):format(a("Exp"), a("NextExp"))
	setHP(a("HP") / math.max(1, a("MaxHP")))
	setMP(a("MP") / math.max(1, a("MaxMP")))
	setEXP(a("Exp") / math.max(1, a("NextExp")))
	invText.Text = ("%dG   薬草×%d   攻%d 防%d"):format(
		a("Gold"),
		a("Herbs"),
		a("Atk") + a("EquipAtk"),
		a("Def") + a("EquipDef")
	)
	-- フィールド用の1行バー
	barTitle.Text = hudTitle.Text
	barHPText.Text = ("HP %d/%d"):format(a("HP"), a("MaxHP"))
	barMPText.Text = ("MP %d/%d"):format(a("MP"), a("MaxMP"))
	setBarHP(a("HP") / math.max(1, a("MaxHP")))
	setBarMP(a("MP") / math.max(1, a("MaxMP")))
	setBarEXP(a("Exp") / math.max(1, a("NextExp")))
	barGold.Text = ("%dG"):format(a("Gold"))
end
player.AttributeChanged:Connect(refreshHUD)
refreshHUD()

---------------------------------------------------------------- クエスト表示（HUD の下）
-- 1行バーの下、左寄せに置く（画面中央の正面を隠さないため）。位置は「画面サイズに合わせた配置」で決める
local questWin = window({
	Name = "Quest",
	Size = UDim2.fromOffset(300, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	AnchorPoint = Vector2.new(0, 0),
	Position = UDim2.new(0.5, 0, 0, 168),
	ZIndex = 10,
	Visible = false,
}, gui)
local questText = text(
	{ Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextSize = 18, TextWrapped = true, Text = "" },
	questWin
)

local function refreshQuest()
	local idx = player:GetAttribute("QuestIndex")
	if idx == nil then
		questWin.Visible = false
		return
	end
	local q = Quests[idx]
	local state = player:GetAttribute("QuestState")
	if not q then
		questText.Text = "クエスト：すべてクリア！"
	elseif state == "none" then
		questText.Text = "村長に話しかけよう"
	elseif state == "active" then
		questText.Text = ("クエスト：%s　%d/%d"):format(q.Title, player:GetAttribute("QuestCount") or 0, q.Count)
	else
		questText.Text = ("クエスト：%s\n達成！ 村長に報告しよう"):format(q.Title)
	end
	-- 戦闘画面が出ている間と、小さい画面でお店を開いている間は隠す（どちらも後で作るので、あれば見る）
	local battleFrame = gui:FindFirstChild("Battle")
	local shopFrame = gui:FindFirstChild("Shop")
	questWin.Visible = not (battleFrame and battleFrame.Visible) and not (compact and shopFrame and shopFrame.Visible)
end
for _, n in ipairs({ "QuestIndex", "QuestState", "QuestCount" }) do
	player:GetAttributeChangedSignal(n):Connect(refreshQuest)
end
refreshQuest()

---------------------------------------------------------------- バトル画面
local battle = make(
	"Frame",
	{ Name = "Battle", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, ZIndex = 5 },
	gui
)
-- 全滅したときに画面を真っ暗にする板（いちばん手前）
local blackout = make("Frame", {
	Name = "Blackout",
	Size = UDim2.new(1, 600, 1, 600),
	Position = UDim2.fromOffset(-300, -300),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 100,
	Visible = false,
}, gui)

-- 暗い背景（安全領域の外まではみ出させて、画面全体を覆う）
make("Frame", {
	Name = "Dim",
	Size = UDim2.new(1, 600, 1, 600),
	Position = UDim2.fromOffset(-300, -300),
	BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45,
	BorderSizePixel = 0,
	ZIndex = 0,
}, battle)

-- 敵の名前とHP（左上。戦闘中はチャット欄を隠すので空いている。上部中央は HUD が使う）
local enemyWin =
	window({ Name = "EnemyWin", Size = UDim2.fromOffset(320, 76), Position = UDim2.fromOffset(16, 16) }, battle)
local enemyName =
	text({ Size = UDim2.new(1, 0, 0, 30), TextSize = 26, TextXAlignment = Enum.TextXAlignment.Center }, enemyWin)
local setEnemyHP =
	bar(Color3.fromRGB(230, 70, 70), { Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 38) }, enemyWin)

battle:GetPropertyChangedSignal("Visible"):Connect(refreshQuest)

-- メッセージウィンドウ（下部左）
local msgWin =
	window({ Name = "Message", Size = UDim2.new(1, -300, 0, 210), Position = UDim2.new(0, 16, 1, -226) }, battle)
local msgText = text({
	Size = UDim2.fromScale(1, 1),
	TextYAlignment = Enum.TextYAlignment.Top,
	TextWrapped = true,
	TextSize = 24,
	LineHeight = 1.15,
	Text = "",
}, msgWin)

-- コマンドウィンドウ（下部右）
local cmdWin =
	window({ Name = "Commands", Size = UDim2.fromOffset(260, 210), Position = UDim2.new(1, -276, 1, -226) }, battle)
local cmdList = make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, cmdWin)

-- 戦闘中はチャット欄を隠す（戦闘が終われば戻す）
local function setChatVisible(visible)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, visible)
	end)
end

local buttons = {}
local busy = true
local closeShop -- 道具屋の画面を閉じる（後で定義）

local function setCommandsEnabled(on)
	busy = not on
	for _, b in ipairs(buttons) do
		b.TextTransparency = on and 0 or 0.6
	end
end

local function addCommand(order, label, cmd)
	local b = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 24,
		TextColor3 = WHITE,
		Text = "  " .. label,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
	}, cmdWin)
	b:SetAttribute("Label", label)
	local function lbl()
		return b:GetAttribute("Label")
	end
	b.MouseEnter:Connect(function()
		if not busy then
			b.Text = "▶ " .. lbl()
		end
	end)
	b.MouseLeave:Connect(function()
		b.Text = "  " .. lbl()
	end)
	b.Activated:Connect(function()
		if busy then
			return
		end
		setCommandsEnabled(false)
		b.Text = "  " .. lbl()
		BattleCommand:FireServer(cmd)
	end)
	table.insert(buttons, b)
	return b
end

addCommand(1, "戦う", "attack")
local fireBtn = addCommand(2, "ファイア", "fire")
local herbBtn = addCommand(3, "薬草", "herb")
addCommand(4, "防御", "defend")
local runBtn = addCommand(5, "逃げる", "run")

local function refreshHerbButton()
	local herbs = displayStats and displayStats.Herbs or player:GetAttribute("Herbs") or 0
	local label = ("薬草 ×%d"):format(herbs)
	herbBtn:SetAttribute("Label", label)
	herbBtn.Text = "  " .. label
end
player:GetAttributeChangedSignal("Herbs"):Connect(refreshHerbButton)
refreshHerbButton()

---------------------------------------------------------------- お知らせ（画面下に少しの間出る）
-- バトルと同じ「黒地に白枠」のウィンドウ。文字数に合わせて高さが伸びる
local noticeWin = window({
	Name = "Notice",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Size = UDim2.new(1, -32, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	Visible = false,
	ZIndex = 45, -- フェーズの一覧（40）より手前
}, gui)
-- 日本語は空白がなく単語の途中で折り返されるので、長いセリフは Config 側で改行を入れる（1行 25 文字まで）
make("UISizeConstraint", { MaxSize = Vector2.new(640, math.huge) }, noticeWin)
local noticeLabel = text({
	Size = UDim2.fromScale(1, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	TextSize = 24,
	LineHeight = 1.2,
	TextWrapped = true,
	Text = "",
}, noticeWin)
local noticeSeq = 0
local function showNotice(msg)
	noticeSeq += 1
	local my = noticeSeq
	noticeLabel.Text = msg
	-- 道具屋の画面が開いているときは、その上に出す（小さい画面では入りきらないので、お店に重ねる）
	local shop = gui:FindFirstChild("Shop")
	local above = (not compact and shop and shop.Visible) and (shop.AbsoluteSize.Y + 24) or (compact and 8 or 16)
	noticeWin.Position = UDim2.new(0.5, 0, 1, -above)
	noticeWin.Visible = true
	-- 長い文ほど長く表示する
	task.delay(math.max(3, (utf8.len(msg) or #msg) * 0.12), function()
		if noticeSeq == my then
			noticeWin.Visible = false
		end
	end)
end
Notice.OnClientEvent:Connect(showNotice)

---------------------------------------------------------------- 道具屋
local shopWin = window({
	Name = "Shop",
	Size = UDim2.fromOffset(420, 300),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -16),
	Visible = false,
	ZIndex = 15,
}, gui)
local shopTitle = text({ Size = UDim2.new(1, -40, 0, 30), TextSize = 24, Text = "道具屋" }, shopWin)
local shopClose = make("TextButton", {
	Size = UDim2.fromOffset(32, 30),
	Position = UDim2.new(1, -32, 0, 0),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 26,
	TextColor3 = WHITE,
	Text = "×",
}, shopWin)
local shopList = make(
	"Frame",
	{ Size = UDim2.new(1, 0, 1, -38), Position = UDim2.fromOffset(0, 38), BackgroundTransparency = 1 },
	shopWin
)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, shopList)

local shopkeeper = workspace:WaitForChild("Village"):WaitForChild("Shopkeeper")

closeShop = function()
	shopWin.Visible = false
end
shopClose.Activated:Connect(closeShop)

local function refreshShopTitle()
	shopTitle.Text = ("道具屋　　所持金 %dG"):format(player:GetAttribute("Gold") or 0)
end
player:GetAttributeChangedSignal("Gold"):Connect(refreshShopTitle)

ShopOpen.OnClientEvent:Connect(function(items)
	for _, c in ipairs(shopList:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end
	for i, item in ipairs(items) do
		local row = make("TextButton", {
			LayoutOrder = i,
			Size = UDim2.new(1, 0, 0, 52),
			BackgroundColor3 = Color3.fromRGB(35, 35, 70),
			AutoButtonColor = true,
			Text = "",
		}, shopList)
		make("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
		text(
			{ Size = UDim2.new(0.6, 0, 0, 26), Position = UDim2.fromOffset(10, 2), Text = item.Name, TextSize = 22 },
			row
		)
		text({
			Size = UDim2.new(0.6, 0, 0, 20),
			Position = UDim2.fromOffset(10, 28),
			Text = item.Desc,
			TextSize = 16,
			TextColor3 = Color3.fromRGB(190, 190, 220),
		}, row)
		text({
			Size = UDim2.fromScale(0.35, 1),
			Position = UDim2.fromScale(0.62, 0),
			Text = item.Price .. " G",
			TextSize = 22,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Color3.fromRGB(255, 220, 120),
		}, row)
		row.Activated:Connect(function()
			ShopBuy:FireServer(item.Id)
		end)
	end
	refreshShopTitle()
	shopWin.Visible = true
end)

-- 店から離れたら自動で閉じる
task.spawn(function()
	while true do
		task.wait(0.5)
		if shopWin.Visible then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root or (root.Position - shopkeeper:GetPivot().Position).Magnitude > 16 then
				closeShop()
			end
		end
	end
end)

---------------------------------------------------------------- 画面サイズに合わせた配置
-- 通常配置: PC・タブレット向け（ウィンドウは元の大きさ）
-- コンパクト配置: 高さ 560 未満または幅 1000 未満の画面（スマホ・小さいウィンドウ）
--   HUD・クエスト・敵・お知らせ・お店を縮小し、戦闘コマンドは指で押せる大きさのまま2列に並べる
local MARGIN = 8
local CMD_W = 320
local CMD_ROW_H = 44
local CMD_H = 16 + CMD_ROW_H * 3 + 4 * 2 -- 上下の余白 + 3行 + 行間
local cmdGrid = make("UIGridLayout", {
	CellSize = UDim2.new(0.5, -3, 0, CMD_ROW_H),
	CellPadding = UDim2.fromOffset(6, 4),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, nil)

local scales = {}
for _, w in ipairs({ hud, hudBar, questWin, enemyWin, noticeWin, shopWin }) do
	scales[w] = make("UIScale", { Scale = 1 }, w)
end

-- 小さい画面でお店を開いている間は HUD も隠す（もちきんはお店の見出しに出ている）
-- 戦闘中は詳しい HUD、フィールドでは1行バー。小さい画面でお店を開いている間はバーも隠す（もちきんはお店の見出しに出ている）
local function refreshFieldWindows()
	hud.Visible = battle.Visible
	hudBar.Visible = not battle.Visible and not (compact and shopWin.Visible)
	refreshQuest()
end
shopWin:GetPropertyChangedSignal("Visible"):Connect(refreshFieldWindows)
battle:GetPropertyChangedSignal("Visible"):Connect(refreshFieldWindows)

local function applyLayout()
	local size = gui.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	compact = size.Y < 560 or size.X < 1000
	if compact then
		-- 縮小率: 戦闘中に HUD（高さ144）がコマンド欄の上に収まり、幅も足りる範囲でなるべく大きく
		local s = math.clamp(math.min((size.Y - CMD_H - MARGIN * 3) / 144, size.X / 1100), 0.5, 0.8)
		scales[hud].Scale = s
		hud.Position = UDim2.new(0.5, 0, 0, MARGIN)
		-- 1行バーは画面の幅に収まる範囲で元の大きさ（スマホでも文字を小さくしすぎない）
		local barScale = math.min(1, (size.X - MARGIN * 2) / BAR_W)
		scales[hudBar].Scale = barScale
		hudBar.Position = UDim2.new(0.5, 0, 0, MARGIN)
		scales[questWin].Scale = s
		questWin.Position = UDim2.new(0.5, -BAR_W / 2 * barScale, 0, MARGIN + BAR_H * barScale + 4)
		scales[enemyWin].Scale = s
		enemyWin.Position = UDim2.fromOffset(MARGIN, MARGIN)
		scales[noticeWin].Scale = 0.8
		scales[shopWin].Scale = math.min(0.8, (size.Y - MARGIN * 2) / 300)
		shopWin.Position = UDim2.new(0.5, 0, 1, -MARGIN)
		cmdList.Parent = nil
		cmdGrid.Parent = cmdWin
		cmdWin.Size = UDim2.fromOffset(CMD_W, CMD_H)
		cmdWin.Position = UDim2.new(1, -MARGIN - CMD_W, 1, -MARGIN - CMD_H)
		msgWin.Size = UDim2.new(1, -(MARGIN * 3 + CMD_W), 0, CMD_H)
		msgWin.Position = UDim2.new(0, MARGIN, 1, -MARGIN - CMD_H)
		msgText.TextSize = 18
		for _, b in ipairs(buttons) do
			b.TextSize = 20
		end
	else
		for _, sc in pairs(scales) do
			sc.Scale = 1
		end
		hud.Position = UDim2.new(0.5, 0, 0, 16)
		hudBar.Position = UDim2.new(0.5, 0, 0, 16)
		questWin.Position = UDim2.new(0.5, -BAR_W / 2, 0, 16 + BAR_H + 6)
		enemyWin.Position = UDim2.fromOffset(16, 16)
		shopWin.Position = UDim2.new(0.5, 0, 1, -16)
		cmdGrid.Parent = nil
		cmdList.Parent = cmdWin
		-- コマンドは縦1列。タブレットでも押しやすいよう1行 40px
		cmdWin.Size = UDim2.fromOffset(260, 236)
		cmdWin.Position = UDim2.new(1, -276, 1, -252)
		msgWin.Size = UDim2.new(1, -300, 0, 236)
		msgWin.Position = UDim2.new(0, 16, 1, -252)
		msgText.TextSize = 24
		for _, b in ipairs(buttons) do
			b.TextSize = 24
			b.Size = UDim2.new(1, 0, 0, 40)
		end
	end
	refreshFieldWindows()
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyLayout)
applyLayout()

---------------------------------------------------------------- デバッグ：フェーズを選んで途中から始める（Studio のみ）
-- サーバーが RPG の属性 DebugEnabled を true にしたときだけ、画面右端に「フェーズ」ボタンを出す
local RPGFolder = ReplicatedStorage.RPG
local debugBtn = make("TextButton", {
	Name = "DebugButton",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(96, 40),
	BackgroundColor3 = Color3.fromRGB(90, 40, 40),
	Font = FONT,
	TextSize = 18,
	TextColor3 = WHITE,
	Text = "フェーズ",
	Visible = false,
	ZIndex = 30,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, debugBtn)
make("UIStroke", { Color = WHITE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, debugBtn)

-- 一覧は2列：左がフェーズ、右が「つよさ」（テスト用のステータス操作）。入りきらない列はスクロールする
local PANEL_W = 560
local ROW = 44
local debugPanel = window({
	Name = "DebugPanel",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -8, 0.5, 0),
	Size = UDim2.fromOffset(PANEL_W, 200),
	Visible = false,
	ZIndex = 40,
}, gui)
local debugClose = make("TextButton", {
	Name = "Close",
	Size = UDim2.fromOffset(40, 40),
	Position = UDim2.new(1, -40, 0, 0),
	BackgroundTransparency = 1,
	Font = FONT,
	TextSize = 26,
	TextColor3 = WHITE,
	Text = "×",
	ZIndex = 40,
}, debugPanel)

local function column(name, title, x, width)
	text({
		Name = name .. "Title",
		Size = UDim2.new(width, -48 * x, 0, 40),
		Position = UDim2.fromScale(x, 0),
		Text = title,
		TextSize = 18,
		TextColor3 = Color3.fromRGB(255, 220, 120),
		ZIndex = 40,
	}, debugPanel)
	local list = make("ScrollingFrame", {
		Name = name,
		Size = UDim2.new(width, -6, 1, -44),
		Position = UDim2.new(x, x > 0 and 6 or 0, 0, 44),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 40,
	}, debugPanel)
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	return list
end
local debugList = column("List", "どこから始める？", 0, 0.6)
local actionList = column("Actions", "強さ", 0.6, 0.4)

local function listButton(parent, order, name, label, color)
	local b = make("TextButton", {
		Name = name,
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, ROW - 4),
		BackgroundColor3 = color,
		Font = FONT,
		TextSize = 18,
		TextColor3 = WHITE,
		Text = "  " .. label,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		AutoButtonColor = true,
		ZIndex = 40,
	}, parent)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
	return b
end

local phases = DebugData.Phases
local actions = DebugData.Actions
local LIST_H = math.max(#phases, #actions) * ROW
local function refreshDebugButtons()
	for _, b in ipairs(debugList:GetChildren()) do
		if b:IsA("TextButton") then
			local current = player:GetAttribute("DebugPhase") == b.Name
			b.BackgroundColor3 = current and Color3.fromRGB(70, 70, 130) or Color3.fromRGB(35, 35, 70)
		end
	end
end
for i, ph in ipairs(phases) do
	listButton(debugList, i, ph.Id, ph.Name, Color3.fromRGB(35, 35, 70)).Activated:Connect(function()
		debugPanel.Visible = false
		DebugJump:FireServer(ph.Id)
	end)
end
for i, act in ipairs(actions) do
	listButton(actionList, i, act.Id, act.Name, Color3.fromRGB(70, 50, 30)).Activated:Connect(function()
		DebugAction:FireServer(act.Id) -- 続けて押せるよう、一覧は閉じない
	end)
end
player:GetAttributeChangedSignal("DebugPhase"):Connect(refreshDebugButtons)

-- 戦闘中は隠す。一覧の高さは画面に収まるようにする（入りきらなければスクロール）
local function refreshDebugUI()
	local enabled = RPGFolder:GetAttribute("DebugEnabled") == true
	debugBtn.Visible = enabled and not battle.Visible and not debugPanel.Visible
	if not enabled or battle.Visible then
		debugPanel.Visible = false
	end
	local maxH = math.max(120, gui.AbsoluteSize.Y - 16)
	local maxW = math.max(300, gui.AbsoluteSize.X - 16)
	debugPanel.Size = UDim2.fromOffset(math.min(PANEL_W, maxW), math.min(16 + 44 + LIST_H, maxH))
	-- スマホのスティックとジャンプボタンが一覧に重なるので、開いている間は隠す
	if not battle.Visible and gui.Enabled then -- 戦闘中とエンディング中は、それぞれの処理に任せる
		GuiService.TouchControlsEnabled = not debugPanel.Visible
	end
end
debugBtn.Activated:Connect(function()
	refreshDebugButtons()
	debugPanel.Visible = true
	refreshDebugUI()
end)
debugClose.Activated:Connect(function()
	debugPanel.Visible = false
	refreshDebugUI()
end)
RPGFolder:GetAttributeChangedSignal("DebugEnabled"):Connect(refreshDebugUI)
battle:GetPropertyChangedSignal("Visible"):Connect(refreshDebugUI)
debugPanel:GetPropertyChangedSignal("Visible"):Connect(refreshDebugUI)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshDebugUI)
refreshDebugUI()

---------------------------------------------------------------- 戦闘の演出
local enemyMaxHP = 1
local enemyStroke = enemyWin:FindFirstChildOfClass("UIStroke")
-- 画面全体を一瞬染める板（戦闘画面のいちばん上）
local flashPanel = make("Frame", {
	Name = "Flash",
	Size = UDim2.new(1, 600, 1, 600),
	Position = UDim2.fromOffset(-300, -300),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 50,
}, battle)

local function flash(color, alpha, duration)
	flashPanel.BackgroundColor3 = color
	flashPanel.BackgroundTransparency = alpha
	TweenService:Create(flashPanel, TweenInfo.new(duration), { BackgroundTransparency = 1 }):Play()
end

-- 部品を小刻みにゆらして元の位置に戻す
local shaking = {}
local function shake(objs, strength, duration)
	for _, o in ipairs(objs) do
		if not shaking[o] then
			shaking[o] = true
			task.spawn(function()
				local base = o.Position
				local t = os.clock()
				while os.clock() - t < duration do
					local k = math.floor(strength * (1 - (os.clock() - t) / duration))
					o.Position = base + UDim2.fromOffset(math.random(-k, k), math.random(-k, k))
					task.wait(0.03)
				end
				o.Position = base
				shaking[o] = nil
			end)
		end
	end
end

-- 数字をふわっと浮かせて消す。anchor の中心あたりに出す
local function popNumber(textValue, color, anchor)
	local pos = anchor.AbsolutePosition + anchor.AbsoluteSize / 2 - gui.AbsolutePosition
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(pos.X, pos.Y),
		Size = UDim2.fromOffset(160, 50),
		BackgroundTransparency = 1,
		Font = FONT,
		TextSize = 44,
		Text = textValue,
		TextColor3 = color,
		TextStrokeTransparency = 0,
		ZIndex = 60,
	}, gui)
	TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(pos.X, pos.Y - 60),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1, function()
		label:Destroy()
	end)
end

-- 敵ウィンドウの名前を点滅させる
local function blinkEnemy(times)
	task.spawn(function()
		for _ = 1, times do
			enemyName.TextTransparency = 0.8
			task.wait(0.06)
			enemyName.TextTransparency = 0
			task.wait(0.06)
		end
	end)
end

local FX = {}
function FX.hitEnemy(fx)
	blinkEnemy(3)
	shake({ enemyWin }, 8, 0.25)
	popNumber(tostring(fx.amount), WHITE, enemyWin)
end
function FX.fire(fx)
	flash(Color3.fromRGB(255, 120, 30), 0.35, 0.5)
	blinkEnemy(4)
	shake({ enemyWin }, 10, 0.35)
	popNumber(tostring(fx.amount), Color3.fromRGB(255, 170, 60), enemyWin)
end
function FX.hitPlayer(fx)
	local heavy = fx.heavy
	flash(Color3.fromRGB(200, 0, 0), heavy and 0.3 or 0.6, heavy and 0.5 or 0.3)
	shake({ msgWin, cmdWin, enemyWin, hud }, heavy and 18 or 8, heavy and 0.5 or 0.25)
	popNumber(tostring(fx.amount), Color3.fromRGB(255, 90, 90), hud)
end
function FX.heal(fx)
	flash(Color3.fromRGB(80, 255, 120), 0.75, 0.4)
	popNumber("+" .. fx.amount, Color3.fromRGB(120, 255, 140), hud)
end
function FX.charge()
	-- 敵ウィンドウの枠が赤く脈打つ
	task.spawn(function()
		for _ = 1, 3 do
			TweenService
				:Create(enemyStroke, TweenInfo.new(0.15), { Color = Color3.fromRGB(255, 80, 40), Thickness = 6 })
				:Play()
			task.wait(0.15)
			TweenService:Create(enemyStroke, TweenInfo.new(0.15), { Color = WHITE, Thickness = 3 }):Play()
			task.wait(0.15)
		end
	end)
	shake({ enemyWin }, 4, 0.9)
end
function FX.defeat(fx)
	if fx.boss then
		-- ボス：白く光って大きくゆれ、名前が点滅してからゆっくり消える
		gui:SetAttribute("Fx_bossDefeat", (gui:GetAttribute("Fx_bossDefeat") or 0) + 1)
		flash(Color3.new(1, 1, 1), 0.1, 1.2)
		shake({ msgWin, cmdWin, enemyWin, hud }, 20, 0.9)
		task.spawn(function()
			blinkEnemy(8)
			task.wait(1)
			TweenService:Create(enemyName, TweenInfo.new(1.2), { TextTransparency = 1 }):Play()
		end)
		return
	end
	TweenService:Create(enemyName, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
end

local function playFx(fx)
	local fn = fx and FX[fx.kind]
	if not fn then
		return
	end
	-- 検証用に、出した演出の回数を記録しておく
	gui:SetAttribute("Fx_" .. fx.kind, (gui:GetAttribute("Fx_" .. fx.kind) or 0) + 1)
	if fx.hp then
		setEnemyHP(fx.hp / enemyMaxHP)
	end
	fn(fx)
end

-- メッセージを一行ずつ表示（最新4行を残す）。行は文字列か { text, fx }
local lines = {}
local function pushLines(newLines)
	for _, l in ipairs(newLines) do
		local isTable = typeof(l) == "table"
		table.insert(lines, isTable and l.text or l)
		while #lines > 4 do
			table.remove(lines, 1)
		end
		msgText.Text = table.concat(lines, "\n")
		-- この行の時点の数値で HUD を描きなおす
		if isTable and l.st then
			displayStats = l.st
			refreshHUD()
			refreshHerbButton()
		end
		if isTable then
			playFx(l.fx)
		end
		task.wait(MESSAGE_DELAY)
	end
end

-- サーバーからのイベントは順番に処理する（メッセージが追い越さないように）
local queue = {}
local running = false
local function enqueue(fn)
	table.insert(queue, fn)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			local job = table.remove(queue, 1)
			if job then
				job()
			end
		end
		running = false
	end)
end

-- ボスを倒したあと、崩れ落ちるところをカメラで見せる（HUD は隠す）。約5秒
local currentBattleIsBoss = false
local function bossCinematic()
	local king = workspace:FindFirstChild("Enemies") and workspace.Enemies:FindFirstChild("GoblinKing")
	local camera = workspace.CurrentCamera
	if not king then
		return
	end
	gui:SetAttribute("Fx_bossCinematic", (gui:GetAttribute("Fx_bossCinematic") or 0) + 1)
	local target = king:GetPivot().Position
	-- ボスの正面（入口側 +Z）の斜め上から見下ろす
	local view = CFrame.lookAt(target + Vector3.new(12, 8, 30), target + Vector3.new(0, 3, 0))
	gui.Enabled = false
	camera.CameraType = Enum.CameraType.Scriptable
	TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { CFrame = view }):Play()
	task.wait(5)
	camera.CameraType = Enum.CameraType.Custom
	-- その間にエンディングが始まっていたら、元の画面は出さない（エンディング側が戻す）
	if not player:GetAttribute("InEnding") and not player.PlayerGui:FindFirstChild("Ending") then
		gui.Enabled = true
	end
end

BattleStart.OnClientEvent:Connect(function(info)
	enqueue(function()
		lines = {}
		msgText.Text = ""
		enemyName.Text = info.name
		enemyName.TextTransparency = 0
		displayStats = info.st
		refreshHUD()
		enemyMaxHP = info.maxHP
		enemyName.TextColor3 = info.boss and Color3.fromRGB(255, 120, 90) or WHITE
		currentBattleIsBoss = info.boss == true
		runBtn.TextColor3 = info.noRun and Color3.fromRGB(150, 150, 150) or WHITE
		setEnemyHP(info.hp / info.maxHP)
		fireBtn.Text = "  ファイア"
		refreshHerbButton()
		closeShop()
		setCommandsEnabled(false)
		battle.Visible = true
		setChatVisible(false)
		GuiService.TouchControlsEnabled = false -- スティックやジャンプボタンがコマンドに重ならないように
		pushLines({ info.boss and (info.name .. "が立ちはだかった！") or (info.name .. "が現れた！") })
		setCommandsEnabled(true)
	end)
end)

BattleUpdate.OnClientEvent:Connect(function(data)
	enqueue(function()
		pushLines(data.log)
		setEnemyHP(data.enemyHP / data.enemyMaxHP)
		if #data.log > 0 then
			setCommandsEnabled(true)
		end
	end)
end)

BattleEnd.OnClientEvent:Connect(function(data)
	enqueue(function()
		pushLines(data.log)
		task.wait(0.8)
		if data.result == "lose" then
			-- 全滅：画面を暗くして、サーバーが復活させる（全回復・スポーン地点へ）のを待ってから明るくする
			blackout.Visible = true
			TweenService:Create(blackout, TweenInfo.new(0.8), { BackgroundTransparency = 0 }):Play()
			task.wait(0.9)
			local t = os.clock()
			while player:GetAttribute("Downed") and os.clock() - t < 6 do
				task.wait(0.1)
			end
			battle.Visible = false
			displayStats = nil
			refreshHUD()
			refreshHerbButton()
			task.wait(0.3)
			local fade = TweenService:Create(blackout, TweenInfo.new(1), { BackgroundTransparency = 1 })
			fade:Play()
			fade.Completed:Connect(function()
				blackout.Visible = false
			end)
		end
		battle.Visible = false
		displayStats = nil
		refreshHUD()
		refreshHerbButton()
		setChatVisible(true)
		GuiService.TouchControlsEnabled = true
		setCommandsEnabled(false)
		if data.result == "win" and currentBattleIsBoss then
			bossCinematic()
		end
	end)
end)

---------------------------------------------------------------- エンディング
-- 画面を暗くして文章 → 記録 → おしまい →「つづける」の順に出す。
-- 「つづける」で元の画面に戻り、空に花火を上げる
local function fireworks()
	-- カメラの正面、少し上の空に上げる（どこを向いていても見えるように）
	local cam = workspace.CurrentCamera.CFrame
	local ahead = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z)
	ahead = ahead.Magnitude > 0.01 and ahead.Unit or Vector3.new(0, 0, -1)
	local center = cam.Position + ahead * 70
	local holder = Instance.new("Part")
	holder.Name = "Fireworks"
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.Transparency = 1
	holder.Size = Vector3.new(1, 1, 1)
	holder.Position = Vector3.new(center.X, 24, center.Z)
	holder.Parent = workspace
	local colors = {
		Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(255, 220, 90),
		Color3.fromRGB(110, 200, 255),
		Color3.fromRGB(150, 255, 140),
	}
	task.spawn(function()
		for i = 1, 10 do
			local att = Instance.new("Attachment")
			att.Position = Vector3.new(math.random(-25, 25), math.random(-5, 10), math.random(-10, 10))
			att.Parent = holder
			local p = Instance.new("ParticleEmitter")
			p.Color = ColorSequence.new(colors[(i - 1) % #colors + 1])
			p.LightEmission = 1
			p.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
			p.Lifetime = NumberRange.new(1.2, 1.8)
			p.Speed = NumberRange.new(18, 26)
			p.SpreadAngle = Vector2.new(180, 180)
			p.Drag = 2
			p.Acceleration = Vector3.new(0, -8, 0)
			p.Rate = 0
			p.Parent = att
			p:Emit(60)
			task.wait(0.6)
		end
		task.wait(3)
		holder:Destroy()
	end)
end

local function playEnding(stats)
	local E = Config.Ending
	-- サーバーがエンディングを取り消したら（デバッグでフェーズを切り替えたときなど）、途中でやめて元の画面に戻す
	if not player:GetAttribute("InEnding") then
		return
	end
	-- 小さい画面では文字を小さくする（元の画面を隠す前に大きさを測る）
	local small = gui.AbsoluteSize.Y < 500
	-- 元の画面とタッチ操作を隠す
	gui.Enabled = false
	setChatVisible(false)
	GuiService.TouchControlsEnabled = false

	local eg = make("ScreenGui", {
		Name = "Ending",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 10,
		ClipToDeviceSafeArea = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player.PlayerGui)
	local bg = make("Frame", {
		Name = "Black",
		Size = UDim2.new(1, 600, 1, 600),
		Position = UDim2.fromOffset(-300, -300),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, eg)
	-- 文章は画面の中央に縦に並べる
	local lineSize = small and 20 or 30
	local body = make("Frame", {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -32, 1, -32),
		BackgroundTransparency = 1,
	}, eg)
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, small and 4 or 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, body)

	local function abort()
		gui.Enabled = true
		setChatVisible(true)
		GuiService.TouchControlsEnabled = true
		eg:Destroy()
	end
	-- t 秒待つ。途中でエンディングが取り消されたら true を返す
	local function waitOrCancel(t)
		local t0 = os.clock()
		while os.clock() - t0 < t do
			if not player:GetAttribute("InEnding") then
				return true
			end
			task.wait(0.1)
		end
		return false
	end

	local order = 0
	local function addLine(textValue, size, color)
		order += 1
		local t = make("TextLabel", {
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, size + 8),
			BackgroundTransparency = 1,
			Font = FONT,
			TextSize = size,
			TextColor3 = color or WHITE,
			Text = textValue,
			TextTransparency = 1,
			TextWrapped = true,
		}, body)
		TweenService:Create(t, TweenInfo.new(1), { TextTransparency = 0 }):Play()
		return t
	end

	TweenService:Create(bg, TweenInfo.new(E.FadeTime), { BackgroundTransparency = 0 }):Play()
	if waitOrCancel(E.FadeTime + 0.5) then
		return abort()
	end
	for _, line in ipairs(Story.EndingLines) do
		addLine(line, lineSize)
		if waitOrCancel(line == "" and E.LineInterval / 2 or E.LineInterval) then
			return abort()
		end
	end
	if waitOrCancel(E.LineInterval / 2) then
		return abort()
	end
	addLine("", small and 2 or 10) -- 物語と記録のあいだを少しあける
	addLine(
		("Lv %d　　倒した魔物 %d 匹　　所持金 %d G"):format(
			stats.level or 0,
			stats.kills or 0,
			stats.gold or 0
		),
		small and 16 or 22,
		Color3.fromRGB(255, 220, 120)
	)
	if waitOrCancel(E.LineInterval) then
		return abort()
	end
	addLine("〜 おしまい 〜", small and 28 or 44)
	addLine("Thank you for playing!", small and 16 or 22, Color3.fromRGB(190, 190, 220))
	if waitOrCancel(E.LineInterval) then
		return abort()
	end

	order += 1
	local btn = make("TextButton", {
		Name = "Continue",
		LayoutOrder = order,
		Size = UDim2.fromOffset(220, 48),
		BackgroundColor3 = Color3.fromRGB(35, 35, 70),
		Font = FONT,
		TextSize = 24,
		TextColor3 = WHITE,
		Text = "続ける",
		AutoButtonColor = true,
	}, body)
	make("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
	make("UIStroke", { Color = WHITE, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, btn)
	eg:SetAttribute("Ready", true) -- 検証用：ボタンまで出た

	local clicked = false
	btn.Activated:Connect(function()
		clicked = true
	end)
	while not clicked do
		if not player:GetAttribute("InEnding") then
			return abort()
		end
		task.wait(0.1)
	end
	btn.Active = false
	for _, d in ipairs(body:GetChildren()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			TweenService:Create(d, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		end
	end
	btn.Visible = false
	gui.Enabled = true
	TweenService:Create(bg, TweenInfo.new(1.5), { BackgroundTransparency = 1 }):Play()
	EndingDone:FireServer()
	setChatVisible(true)
	GuiService.TouchControlsEnabled = true
	fireworks()
	task.wait(1.6)
	eg:Destroy()
	return
end

Ending.OnClientEvent:Connect(function(stats)
	-- むらおさの報告メッセージを読む時間を置いてから始める
	task.delay(Config.Ending.StartDelay, playEnding, stats)
end)
