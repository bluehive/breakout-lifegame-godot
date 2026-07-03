extends Node
# LifeLogic.gd
# Conwayのライフゲーム純粋ロジック（Godot 3.x 対応）
# ノードに依存しない関数群。Playfield などから利用する。

const WIDTH := 40
const HEIGHT := 30

# 初期セル配置（breakout-lifeofgame.rkt 準拠の4グライダー）
func init_cells() -> Dictionary:
	var cells := {}
	_add_glider(cells, 5, 4)     # 左上
	_add_glider(cells, 15, 5)    # 中央左
	_add_glider(cells, 25, 4)    # 中央右
	_add_glider(cells, 10, 12)   # 中央下側
	return cells

func _add_glider(cells: Dictionary, base_x: int, base_y: int) -> void:
	cells[Vector2(base_x, base_y)] = true
	cells[Vector2(base_x + 1, base_y + 1)] = true
	cells[Vector2(base_x - 1, base_y + 2)] = true
	cells[Vector2(base_x, base_y + 2)] = true
	cells[Vector2(base_x + 1, base_y + 2)] = true

# 指定セルが生存しているか
func is_alive(cells: Dictionary, cell: Vector2) -> bool:
	return cells.has(cell)

# 指定セルの8近傍を返す
func get_neighbors(cell: Vector2) -> Array:
	var x := int(cell.x)
	var y := int(cell.y)
	return [
		Vector2(x-1, y-1), Vector2(x  , y-1), Vector2(x+1, y-1),
		Vector2(x-1, y  ),                     Vector2(x+1, y  ),
		Vector2(x-1, y+1), Vector2(x  , y+1), Vector2(x+1, y+1)
	]

# 近傍の生存数
func count_alive_neighbors(cells: Dictionary, cell: Vector2) -> int:
	var count := 0
	for n in get_neighbors(cell):
		if cells.has(n):
			count += 1
	return count

# 次の世代を計算（ライフゲームのコアルール）
func next_generation(cells: Dictionary) -> Dictionary:
	# 候補セルを集める（現在生存 + その近傍）
	var candidates := {}
	for cell in cells.keys():
		candidates[cell] = true
		for n in get_neighbors(cell):
			candidates[n] = true

	var next_cells := {}
	for c in candidates.keys():
		var count := count_alive_neighbors(cells, c)
		var currently_alive := cells.has(c)

		if currently_alive:
			# 過疎 or 過密で死滅、それ以外は生存
			if count == 2 or count == 3:
				next_cells[c] = true
		else:
			# 誕生
			if count == 3:
				next_cells[c] = true

	return next_cells

# グリッド範囲内か（描画・判定用）
func is_in_bounds(cell: Vector2) -> bool:
	return cell.x >= 0 and cell.x < WIDTH and cell.y >= 0 and cell.y < HEIGHT
