extends KinematicBody2D
# Paddle.gd
# オレンジのパドル（KinematicBody2D）
# 左右キー + マウス追従（Q3改善）

export var speed := 420.0
export var width := 150.0
export var height := 15.0
export var use_mouse := true   # Q3: 控え目改善でマウス対応

var velocity := Vector2.ZERO

onready var collision := $CollisionShape2D
onready var visual := $ColorRect

func _ready():
	# 形状設定
	var shape := RectangleShape2D.new()
	shape.extents = Vector2(width / 2.0, height / 2.0)
	collision.shape = shape

	if visual:
		visual.rect_size = Vector2(width, height)
		visual.rect_position = -Vector2(width / 2.0, height / 2.0)
		visual.color = Color(1.0, 0.6, 0.0)  # オレンジ
		# ColorRect は tscn から即表示

func _physics_process(delta):
	var input_x := 0.0

	# キーボード入力
	if Input.is_action_pressed("ui_left"):
		input_x -= 1.0
	if Input.is_action_pressed("ui_right"):
		input_x += 1.0

	# マウス追従（改善） - キーボード優先、LMB押下中のみマウスで操作
	if use_mouse and input_x == 0.0 and Input.is_mouse_button_pressed(BUTTON_LEFT):
		var mouse_x := get_global_mouse_position().x
		var target_x := mouse_x
		var diff := target_x - global_position.x
		# ある程度の閾値で反応（カクつき防止）
		if abs(diff) > 4.0:
			input_x = sign(diff)

	velocity.x = input_x * speed

	# 移動 + 画面端制限（後でPlayfield側からも制限可能）
	var _collision_info = move_and_collide(velocity * delta)

	# 画面端クリップ（簡易）
	var half_w := width / 2.0
	if global_position.x < half_w:
		global_position.x = half_w
	if global_position.x > 960.0 - half_w:
		global_position.x = 960.0 - half_w

func get_paddle_width() -> float:
	return width
