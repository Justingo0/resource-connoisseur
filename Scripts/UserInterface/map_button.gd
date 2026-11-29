extends Button

func _pressed() -> void:
	#$"../ReturnToLevel".visible = true
	#GameManager.time_scale = 0.0
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property($"../SettingsMenu", "offset_transform_position_ratio", Vector2(0,0), 0.3)
	tween.play()
