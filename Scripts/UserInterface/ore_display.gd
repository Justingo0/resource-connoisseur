extends Label

func _process(delta: float) -> void:
	var ore = GameManager.ore_hovered
	if ore:
		visible = true
		text = ore.type.name
		$Icon.texture = ore.type.icon
	else:
		visible = false
