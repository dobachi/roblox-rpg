# RPG フレームワーク設計

長いシナリオを作っていくために、ゲームの「仕組み（フレームワーク）」と「中身（データ）」を分ける。
シナリオを書く人は、データ（NPC・会話・クエスト・アイテム・敵・マップ）を足すだけで新しい場面を作れるようにする。

## 1. 既存の仕組みを使うか、自作するか（2026-11-28 調査）

| 候補 | 内容 | 判断 |
|---|---|---|
| Roblox 向け RPG フレームワーク各種（[Roblox-RPG-Framework](https://github.com/businesstafsm-wq/Roblox-RPG-Framework)、[voidmeld/play](https://github.com/voidmeld/play)、[openluau-toolkit](https://github.com/Domo-Interactive/openluau-toolkit) など） | 戦闘・インベントリ・クエスト・会話をまとめたもの | 使わない。どれも作成から数週間・スター 0〜1 で実績がない。多くは MMORPG／アクション向けで、ターン制 JRPG とは前提が違う |
| [Knit](https://github.com/Sleitnick/Knit) | サービス／コントローラーの構成用フレームワーク | 使わない。2024 年にアーカイブ（保守終了） |
| [Nevermore](https://github.com/Quenty/NevermoreEngine) | 大規模な汎用ライブラリ群 | 使わない。保守は続いているが巨大で、RPG 固有の部品はない。導入と学習のコストが大きい |
| [Dialogue Maker](https://github.com/DialogueMaker/plugin) | 会話を作るプラグイン | 使わない。会話を Studio 上のインスタンスで作る方式で、「コードを正本にして Rojo で同期する」方針と合わない |
| [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) | セーブ（セッションロック付き） | **公開するときに採用を検討する**。実績があり、複数サーバーでの二重読み込みを防げる。今の SaveService と同じ窓口（Load / Save）の裏側を差し替える |

結論：**ターン制 JRPG 向けの軽いフレームワークを自作する**。実績のある汎用部品（ProfileStore など）は、必要になった時点で部品単位で取り込む。

## 2. 層の分け方

```
データ（中身）   src/shared/Data/      … NPC・会話・クエスト・アイテム・技・敵・ショップ・フェーズ・エンディングの文章
                                         シナリオを書くときに触るのはここだけ
フレームワーク   src/shared/Lib/       … 純粋な計算（ステータス・ダメージ・条件判定・所持品）。単体テストする
                 src/server/Services/ … サーバーの部品（プレイヤー・戦闘・敵・会話・イベント・クエスト・ショップ…）
                 src/client/UI/       … 画面の部品（ウィンドウ・HUD・戦闘画面・会話窓・メニュー…）
組み立て         src/server/Main.server.luau / src/client/Main.client.luau … 部品を読み込んで起動するだけ
```

- サーバーの部品は `Services` という登録簿を通して互いを呼ぶ（循環 require を避ける）
- RemoteEvent の一覧は `default.project.json` で定義し、名前の一覧は `Lib/Remotes` から取る
- 計算と判定は `Lib` の純粋関数にして、単体テスト（`ServerStorage.UnitTest`）で確かめる

## 3. 基本部品

| 分類 | 部品 | 役割 |
|---|---|---|
| 土台 | Services（登録簿）・PlayerData・SaveService | 部品の呼び出し、プレイヤーの状態（属性）、保存 |
| 物語 | Flags | シナリオの進み具合（「村長と話した」「橋が直った」など）。保存される |
| 物語 | Conditions | 「フラグが立っている」「クエストが報告待ち」「レベル 5 以上」などの判定 |
| 物語 | Dialogue（会話） | 名前付きの会話窓、ページ送り、はい／いいえの選択、条件による分岐 |
| 物語 | Events（イベント） | 会話や場面から実行する命令の列（フラグを立てる・アイテムを渡す・回復・クエスト受注／報告・お店・宿屋・エンディング・移動…） |
| 物語 | NPC | 位置・見た目・名前・会話をデータで定義して配置する |
| 物語 | Quests | 目標（敵を倒す・話す・フラグ）と報酬をデータで定義 |
| 戦闘 | BattleCalc・Battle | ダメージ計算（純粋関数）と戦闘の進行 |
| 戦闘 | Skills・Items・Inventory | 呪文・道具をデータで定義。所持品は個数で持つ |
| 戦闘 | Enemies | 敵の能力・見た目・行動パターン（ためる、など）をデータで定義 |
| 世界 | Areas・Map | 地域ごとの配置データと、組み立て部品（木・家・柱・道…）。地域間の移動 |
| 世界 | Shops・Inns | 品ぞろえ・値段をデータで定義 |
| 画面 | UIKit・Layout・HUD・BattleUI・MessageWindow・Notice・Ending・DebugPanel | 画面部品と配置 |
| 開発 | Debug（フェーズ・強さ）・TestHook・単体テスト・シナリオ検証 | 途中から遊ぶ、検証する |

## 4. 進め方（段階）

各段階はゴールをすべて満たしてから次へ進む。ゴールの詳細と結果は `docs/PLAN.md` に書く。

1. **段階 R：構成の整理（動きは変えない）**
   今の RPGServer（約 900 行）と RPGClient（約 900 行）を部品に分け、データを `Data/` に移す。今までの検証がすべてそのまま PASS すること
2. **段階 B：物語の基本部品**
   Flags・Conditions・会話（会話窓とページ送り・選択肢）・イベント・データで定義する NPC。村長・道具屋・宿屋をデータに置き換える
3. **段階 S：戦闘と世界の基本部品**
   技と道具（戦闘コマンドの「呪文」「道具」メニュー）・所持品・敵の定義と行動パターン・地域と移動
