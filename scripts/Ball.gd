extends KinematicBody2D
# Ball.gd
# 赤いボール（KinematicBody2D）
# 発射・反射・壁処理を担当

export var ball_size := 16.0
export var initial_speed := 7.0   # 元のゲームに近い値（ピクセル単位）

var velocity := Vector2.ZERO
var active := false

onready var collision := $CollisionShape2D
onready var visual := $ColorRect

func _ready():
	var shape := RectangleShape2D.new()
	shape.extents = Vector2(ball_size / 2.0, ball_size / 2.0)
	collision.shape = shape

	if visual:
		visual.rect_size = Vector2(ball_size, ball_size)
		visual.rect_position = -Vector2(ball_size / 2.0, ball_size / 2.0)
		visual.color = Color.red
		# ColorRect は tscn から即表示

	add_to_group("ball")

func reset_to_paddle(paddle_pos: Vector2, _paddle_width: float):
	active = false
	velocity = Vector2.ZERO
	var half_ball = ball_size / 2.0
	global_position = Vector2(paddle_pos.x, paddle_pos.y - half_ball - 2)

func launch():
	if active:
		return
	active = true
	# 元のRacket版に近い初速：左右ランダム + 上方向
	var vx : float = 5.0 if randf() > 0.5 else -5.0
	velocity = Vector2(vx, -7.0)
	# 追従スナップを避けるための微小デタッチ
	global_position.y -= 4

func _physics_process(delta):
	if not active:
		return

	var collision_info = move_and_collide(velocity * delta * 55.0)

	if collision_info:
		var normal : Vector2 = collision_info.normal
		velocity = velocity.bounce(normal)

		var collider = collision_info.collider
		if collider and collider.is_in_group("paddle"):
			_apply_paddle_angle(collider)

	# 画面端の強制反射（壁）
	var half = ball_size / 2.0
	if global_position.x < half:
		global_position.x = half
		velocity.x = abs(velocity.x)
	if global_position.x > 960.0 - half:
		global_position.x = 960.0 - half
		velocity.x = -abs(velocity.x)
	if global_position.y < half:
		global_position.y = half
		velocity.y = abs(velocity.y)

func _apply_paddle_angle(paddle):
	var hit_pos = global_position.x - paddle.global_position.x
	var relative : float = hit_pos / (paddle.get_paddle_width() * 0.5)   # -1.0 ~ +1.0
	velocity.x = clamp(relative * 7.0, -8.0, 8.0)
	# Yは常に上方向に
	if velocity.y > 0:
		velocity.y = -abs(velocity.y)

func is_active() -> bool:
	return active

func get_size() -> float:
	return ball_size
