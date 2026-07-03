extends Node2D
# Playfield.gd
# ゲーム全体の状態管理・セル生成・ライフゲーム進行・物理オブジェクト管理
# Godot 3.x + 物理ノード方式（Q2決定）

const CELL_SIZE := 24
const SCREEN_WIDTH := 960
const SCREEN_HEIGHT := 720
const LIFE_UPDATE_INTERVAL := 20   # 20フレームごとに世代交代

onready var life_logic := preload("res://scripts/LifeLogic.gd").new()

var cells: Dictionary = {}           # 論理状態: Vector2 -> true
var cell_nodes: Dictionary = {}      # Vector2 -> LifeCellノード参照

var score := 0
var lives := 3
var game_over := false
var paused := false
var frame_counter := 0

var paddle: KinematicBody2D
var ball: KinematicBody2D

signal score_changed(new_score)
signal lives_changed(new_lives)
signal game_over_changed(is_over)

onready var hud := $HUD   # 後で接続（Main側でも可）

func _ready():
	randomize()
	# Paddle と Ball をシーンから取得（Mainで配置想定）
	paddle = get_node_or_null("Paddle")
	ball = get_node_or_null("Ball")

	if paddle:
		paddle.add_to_group("paddle")

	# HUD接続
	if hud:
		connect_hud(hud)

	init_game()

func init_game():
	score = 0
	lives = 3
	game_over = false
	frame_counter = 0

	cells = life_logic.init_cells()
	_clear_all_cell_nodes()
	_spawn_cells_from_logic()

	if ball:
		ball.reset_to_paddle(paddle.global_position if paddle else Vector2(SCREEN_WIDTH / 2.0, SCREEN_HEIGHT - 80), 150)
	if paddle:
		paddle.global_position = Vector2(SCREEN_WIDTH / 2.0, SCREEN_HEIGHT - 50 - 7.5)

	emit_signal("score_changed", score)
	emit_signal("lives_changed", lives)
	emit_signal("game_over_changed", false)

func _clear_all_cell_nodes():
	for node in cell_nodes.values():
		if is_instance_valid(node):
			node.queue_free()
	cell_nodes.clear()

func _spawn_cells_from_logic():
	for cell_pos in cells.keys():
		if life_logic.is_in_bounds(cell_pos):
			_spawn_single_cell(cell_pos)

func _spawn_single_cell(grid_pos: Vector2):
	if cell_nodes.has(grid_pos):
		return

	var world_pos := _grid_to_world(grid_pos)
	var cell_scene := preload("res://scenes/LifeCell.tscn")
	var new_cell = cell_scene.instance()
	new_cell.setup(grid_pos, world_pos)
	new_cell.connect("hit", self, "_on_cell_hit")
	add_child(new_cell)
	cell_nodes[grid_pos] = new_cell

func _grid_to_world(grid_pos: Vector2) -> Vector2:
	# セルの中心座標
	return Vector2(
		grid_pos.x * CELL_SIZE + CELL_SIZE / 2.0,
		grid_pos.y * CELL_SIZE + CELL_SIZE / 2.0
	)

func _world_to_grid(world_pos: Vector2) -> Vector2:
	return Vector2(
		int(world_pos.x / CELL_SIZE),
		int(world_pos.y / CELL_SIZE)
	)

func _on_cell_hit(grid_pos: Vector2):
	if game_over or not cells.has(grid_pos):
		return

	# スコア加算
	score += 10
	emit_signal("score_changed", score)
	play_hit_sound()

	# ボールの反射処理（Area検知なので手動で実施）
	# 元のRacket版に近い中心判定
	if ball and ball.active:
		_reflect_ball_on_cell(grid_pos)

	# 論理セル削除
	cells.erase(grid_pos)

	# ノード削除
	if cell_nodes.has(grid_pos):
		var node = cell_nodes[grid_pos]
		cell_nodes.erase(grid_pos)
		if is_instance_valid(node):
			node.queue_free()

func _reflect_ball_on_cell(grid_pos: Vector2):
	var ball_center = ball.global_position
	var cell_world = _grid_to_world(grid_pos)
	var dx : float = ball_center.x - cell_world.x
	var dy : float = ball_center.y - cell_world.y

	if abs(dx) > abs(dy):
		ball.velocity.x = -ball.velocity.x
	else:
		ball.velocity.y = -ball.velocity.y

	# 貫通防止のため少し押し戻す
	ball.global_position += ball.velocity.normalized() * 2.0

func _process(_delta):
	if game_over or paused:
		return

	# パドル追従（ボールが inactive の場合）
	if ball and not ball.is_active() and paddle:
		ball.global_position.x = paddle.global_position.x
		ball.global_position.y = paddle.global_position.y - ball.get_size()/2.0 - 2

	# スペースで発射（_unhandled_input が効かない場合の保険）
	if Input.is_key_pressed(KEY_SPACE) and ball and not ball.is_active() and not game_over:
		ball.launch()

	# ボールが画面下に落ちたかチェック
	if ball and ball.active and ball.global_position.y > SCREEN_HEIGHT + 30:
		ball.active = false
		_on_ball_lost()

	# 定期的にライフゲーム進行
	frame_counter += 1
	if frame_counter >= LIFE_UPDATE_INTERVAL:
		frame_counter = 0
		_evolve_life()

	# 全セル破壊チェック
	if cells.empty():
		_respawn_stage()

func _evolve_life():
	var next_cells = life_logic.next_generation(cells)

	# 削除されたセル
	for old_pos in cells.keys():
		if not next_cells.has(old_pos):
			if cell_nodes.has(old_pos):
				var n = cell_nodes[old_pos]
				cell_nodes.erase(old_pos)
				if is_instance_valid(n):
					n.queue_free()

	# 新規誕生セル
	for new_pos in next_cells.keys():
		if not cells.has(new_pos):
			_spawn_single_cell(new_pos)

	cells = next_cells

func _respawn_stage():
	# ステージクリア → 初期パターン再生成
	cells = life_logic.init_cells()
	_clear_all_cell_nodes()
	_spawn_cells_from_logic()
	if ball:
		ball.reset_to_paddle(paddle.global_position if paddle else Vector2(SCREEN_WIDTH/2.0, 500), 150)

func _unhandled_input(event):
	if game_over:
		if event is InputEventKey and event.pressed and event.scancode == KEY_SPACE:
			init_game()
		return

	if event is InputEventKey and event.pressed:
		if event.scancode == KEY_SPACE:
			if ball and not ball.is_active():
				ball.launch()

		if event.scancode == KEY_P:
			paused = not paused
			if hud and hud.has_method("show_pause"):
				hud.show_pause(paused)

func lose_life():
	lives -= 1
	emit_signal("lives_changed", lives)

	if lives <= 0:
		game_over = true
		emit_signal("game_over_changed", true)
	else:
		if ball:
			ball.reset_to_paddle(paddle.global_position if paddle else Vector2(SCREEN_WIDTH/2.0, 500), 150)

func _on_ball_lost():
	if not game_over:
		lose_life()

# 将来のHUD接続用
func connect_hud(hud_node):
	if hud_node:
		connect("score_changed", hud_node, "update_score")
		connect("lives_changed", hud_node, "update_lives")
		connect("game_over_changed", hud_node, "show_game_over")

# --- 音再生（Q3: 控え目な改善） ---
func play_hit_sound():
	var player := get_node_or_null("AudioPlayers/HitSound")
	if player and player.stream:
		player.play()

func play_paddle_sound():
	var player := get_node_or_null("AudioPlayers/PaddleSound")
	if player and player.stream:
		player.play()

func play_wall_sound():
	var player := get_node_or_null("AudioPlayers/WallSound")
	if player and player.stream:
		player.play()
