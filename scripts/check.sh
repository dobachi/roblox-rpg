#!/bin/bash
# コードの検査をまとめて行う。すべて通れば終了コード 0、どれか失敗すれば 1。
#   1. 書式（StyLua）  2. 静的チェック（Selene）  3. Rojo の構成（rojo build）
#   4. 基本部品にゲーム固有の名前が無い（framework/tools/framework_names.py）  5. 型チェック（luau-lsp）
# 使い方: scripts/check.sh        （このリポジトリのどこからでもよい）
#         scripts/check.sh --fix  （先に書式を自動で直してから検査する）
set -u
cd "$(dirname "$0")/.." || exit 1
if [ ! -f framework/README.md ]; then
	echo "基本部品（framework/）がありません。git submodule update --init を実行してください"
	exit 1
fi
export PATH="$HOME/.rokit/bin:$PATH"

fails=()
step() { # step <名前> <コマンド...>
	local name="$1"
	shift
	if "$@" >/tmp/rpg-check-$$.log 2>&1; then
		echo "PASS  $name"
	else
		echo "FAIL  $name"
		sed 's/^/      /' /tmp/rpg-check-$$.log | tail -40
		fails+=("$name")
	fi
}

if [ "${1:-}" = "--fix" ]; then
	stylua src tests && stylua src tests # 1回で収まりきらない書式があるので2回かける
fi

# 型チェックに使う Roblox の型定義（なければ取ってくる）とソースマップ
if [ ! -f .luau-lsp/globalTypes.d.luau ]; then
	mkdir -p .luau-lsp
	curl -fsSL -o .luau-lsp/globalTypes.d.luau \
		https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi

step "書式（stylua --check）" stylua --check src tests
step "静的チェック: src（selene）" selene src
step "静的チェック: tests（selene）" bash -c "cd tests && selene ."
step "Rojo の構成（rojo build）" rojo build default.project.json -o /tmp/rpg-check-$$.rbxlx
step "基本部品の検査（framework/tools/check.sh）" bash framework/tools/check.sh
step "基本部品にゲーム固有の名前が無い" python3 framework/tools/framework_names.py framework/src src/game scripts/framework-exceptions.txt
step "型チェック（luau-lsp）" bash -c "rojo sourcemap default.project.json -o sourcemap.json && \
	luau-lsp analyze --definitions=.luau-lsp/globalTypes.d.luau --sourcemap=sourcemap.json src framework/src"

rm -f /tmp/rpg-check-$$.log /tmp/rpg-check-$$.rbxlx
if [ ${#fails[@]} -eq 0 ]; then
	echo "すべて PASS"
	exit 0
fi
echo "FAIL: ${fails[*]}"
exit 1
