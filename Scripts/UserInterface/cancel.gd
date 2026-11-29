extends Button

@export var show_node:Control
@export var hide_node:Control

func _pressed() -> void:
	show_node.visible = true
	hide_node.visible = false
