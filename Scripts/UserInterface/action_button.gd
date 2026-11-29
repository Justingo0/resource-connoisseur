extends Button

var tween:Tween

func _ready() -> void:
	mouse_entered.connect(hover)
	mouse_exited.connect(exit)
	button_down.connect(mouse_down)
	button_up.connect(exit)

func _pressed() -> void:
	call_deferred(str(name).to_lower())

func play():
	GameManager.next_scene = "res://Scenes/level_selector.tscn"
	get_tree().change_scene_to_file("res://Scenes/loading_screen.tscn")

func settings():
	$"../..".visible = false
	$"../../../Settings".visible = true

func quit():
	get_tree().quit()

func hover():
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "offset_transform_scale", Vector2(1.1,1.1), 0.1)
	tween.play()

func exit():
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "offset_transform_scale", Vector2(1,1), 0.1)
	tween.play()

func mouse_down():
	if tween and tween.is_valid():
		tween.kill()
	tween = create_tween()
	tween.tween_property(self, "offset_transform_scale", Vector2(0.9,0.9), 0.1)
	tween.play()
