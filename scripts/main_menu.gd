extends Control

func _ready() -> void:
	$Center/VBox/StartButton.pressed.connect(_on_start)
	$Center/VBox/QuitButton.pressed.connect(func() -> void: get_tree().quit())
	$Center/VBox/StartButton.grab_focus()

func _on_start() -> void:
	GameState.new_run()
	get_tree().change_scene_to_file("res://scenes/game.tscn")
