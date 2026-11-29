extends Button

func _pressed() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(get_parent(), "offset_transform_position_ratio", Vector2(-1,0), 0.2)
	tween.play()
