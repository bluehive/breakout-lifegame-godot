extends Area2D
# LifeCell.gd
# ライフゲームの1セルを表す物理ノード（Area2D）
# ボールが当たったら Playfield に通知して破壊される

signal hit(cell_position)

export var cell_size: int = 24

var grid_position: Vector2 = Vector2.ZERO   # 論理グリッド座標 (例: Vector2(5,4))

onready var collision_shape := $CollisionShape2D
onready var visual := $ColorRect

func _ready():
	# 衝突形状を設定（中央基準）
	var shape := RectangleShape2D.new()
	shape.extents = Vector2(cell_size / 2.0, cell_size / 2.0)
	collision_shape.shape = shape

	# 見た目（黒い四角）
	if visual:
		visual.rect_size = Vector2(cell_size, cell_size)
		visual.rect_position = -Vector2(cell_size / 2.0, cell_size / 2.0)
		visual.color = Color.black

	connect("body_entered", self, "_on_body_entered")

func setup(grid_pos: Vector2, world_pos: Vector2):
	grid_position = grid_pos
	global_position = world_pos

func _on_body_entered(body: Node):
	if body.is_in_group("ball"):
		emit_signal("hit", grid_position)
		# 自分自身は Playfield 側で削除する
