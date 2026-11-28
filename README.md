# roblox-rpg

Roblox のターン制RPG（王道ファンタジー）。

## 構成

| パス | Studio 上の場所 | 内容 |
|---|---|---|
| `src/shared/Config.luau` | `ReplicatedStorage.RPG.Config` | 敵・ステータス・お店の数値設定 |
| `src/server/RPGServer.server.luau` | `ServerScriptService.RPGServer` | 戦闘計算・経験値・お店・宿屋（サーバー側） |
| `src/client/RPGClient.client.luau` | `StarterPlayer.StarterPlayerScripts.RPGClient` | HUD・戦闘画面・お店の画面 |
| `default.project.json` | — | Rojo のマッピング（RemoteEvent もここで定義） |
| `place.rbxlx` | — | マップ（地形・村・敵の配置）を含むプレイス本体 |

スクリプトの正本は `src/`。マップ（Workspace）は `place.rbxlx` で管理する。

## 開発の流れ

1. Studio で `place.rbxlx` を開く
2. WSL で `rojo serve` を起動
3. Studio の Rojo プラグインで Connect
4. `src/` のファイルを編集すると Studio に即反映される
5. マップを変えたら Studio で保存（Ctrl+S）し、`place.rbxlx` もコミットする

## Rojo

[Rojo](https://github.com/rojo-rbx/rojo) は、ローカルのファイルを Roblox Studio に同期するツール。
このリポジトリでは **スクリプトだけ** を Rojo で同期し、マップは `place.rbxlx` で管理する。

### 使っているバージョン

- Rojo CLI / プラグインとも **7.7.1**（CLI とプラグインのバージョンはそろえる）

### インストール（Windows + WSL2 の場合）

CLI は WSL に、プラグインは Windows 側の Studio に入れる。

```bash
# CLI（WSL）
cd /tmp
gh release download v7.7.1 --repo rojo-rbx/rojo -p 'rojo-7.7.1-linux-x86_64.zip' --clobber
unzip -o rojo-7.7.1-linux-x86_64.zip rojo
install -m 755 rojo ~/.local/bin/rojo
rojo --version   # Rojo 7.7.1

# Studio プラグイン（Windows の Plugins フォルダに置く）
gh release download v7.7.1 --repo rojo-rbx/rojo -p 'Rojo.rbxm' --clobber
mkdir -p "/mnt/c/Users/<Windowsユーザー名>/AppData/Local/Roblox/Plugins"
cp Rojo.rbxm "/mnt/c/Users/<Windowsユーザー名>/AppData/Local/Roblox/Plugins/"
```

プラグインを置いたら Studio を再起動する。ツールバーに **Rojo** タブが出ればOK。

### 接続

```bash
rojo serve          # このディレクトリで実行。localhost:34872 で待ち受ける
```

Studio の **Rojo** タブ → パネルを開き、`localhost` / `34872` のまま **Connect** → 差分確認が出たら **Accept**。
WSL2 の localhost 転送により、Windows 側の Studio から WSL の `rojo serve` に届く。

### 同期の範囲（`default.project.json`）

| ファイル / 定義 | Studio 上の場所 |
|---|---|
| `src/shared/Config.luau` | `ReplicatedStorage.RPG.Config`（ModuleScript） |
| `src/server/RPGServer.server.luau` | `ServerScriptService.RPGServer`（Script） |
| `src/client/RPGClient.client.luau` | `StarterPlayer.StarterPlayerScripts.RPGClient`（LocalScript） |
| RemoteEvent 7個（JSON 内で定義） | `ReplicatedStorage.RPG.Remotes` |

- ファイル名の `.server.luau` / `.client.luau` で Script / LocalScript が決まる
- Workspace（敵・村・木など）は同期対象外。Studio で編集して保存する

### 注意

- **接続中は Studio 上でスクリプトを直接編集しない**。`src/` が正本で、同期で上書きされる
- 新しいスクリプトを追加したら、`default.project.json` にも対応を追加する（`src/` 直下に置くだけでは同期されない）
- 設定の確認は `rojo build -o /tmp/check.rbxlx` でできる（エラーが出なければマッピングは正しい）
