-- 起動時にマップを組み立てる（すでにあるフォルダは作らない）。中身は Map モジュールを参照
local Map = require(script.Parent:WaitForChild("Map"))
local built = Map.Build(workspace)
if #built > 0 then
	print("[MapBuilder] 作成: " .. table.concat(built, ", "))
end
