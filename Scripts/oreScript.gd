@tool
extends Area2D

@export var type: OreStats:
	set(value):
		type = value
		if Engine.is_editor_hint():
			restartProperties()

@onready var sprite = $Sprite2D

func _ready() -> void:
	if sprite:
		sprite.texture = type.icon

func restartProperties() -> void:
	if sprite:
		sprite.texture = type.icon

func _on_area_entered(area: Area2D) -> void:
	if area.name == "DeleteCursor":
		Input.set_default_cursor_shape(Input.CURSOR_DRAG)
		GameManager.ore_hovered = self

func _on_area_exited(area: Area2D) -> void:
	if area.name == "DeleteCursor":
		if Input.get_current_cursor_shape() == Input.CURSOR_DRAG:
			Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		if GameManager.ore_hovered == self:
			GameManager.ore_hovered = null
