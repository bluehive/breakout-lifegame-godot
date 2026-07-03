extends CanvasLayer
# HUD.gd
# スコア・ライフ表示 + ゲームオーバーUI（Q3改善）

onready var score_label := $ScoreLabel
onready var lives_label := $LivesLabel
onready var game_over_label := $GameOverLabel
onready var pause_label := $PauseLabel

func _ready():
	if score_label:
		score_label.text = "SCORE: 0"
		score_label.add_color_override("font_color", Color.black)
	if lives_label:
		lives_label.text = "LIVES: 3"
		lives_label.add_color_override("font_color", Color.black)
	if game_over_label:
		game_over_label.visible = false
		game_over_label.text = "GAME OVER\nPress SPACE to Restart"
		game_over_label.add_color_override("font_color", Color.red)
	if pause_label:
		pause_label.visible = false
		pause_label.text = "PAUSED (P to resume)"
		pause_label.add_color_override("font_color", Color.black)

func update_score(new_score: int):
	if score_label:
		score_label.text = "SCORE: %d" % new_score
		score_label.add_color_override("font_color", Color.black)

func update_lives(new_lives: int):
	if lives_label:
		lives_label.text = "LIVES: %d" % new_lives
		lives_label.add_color_override("font_color", Color.black)

func show_game_over(is_over: bool):
	if game_over_label:
		game_over_label.visible = is_over
		game_over_label.add_color_override("font_color", Color.red)

func show_pause(is_paused: bool):
	if pause_label:
		pause_label.visible = is_paused
		pause_label.add_color_override("font_color", Color.black)
