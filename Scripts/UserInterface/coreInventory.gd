extends Panel

@onready var template = $Template
@onready var inventory = $Inventory
var currentInventory = {}

func _ready() -> void:
	GameManager.on_inventory_changed.connect(updateInventory)
	updateInventory(67)

func _process(delta: float) -> void:
	pass

func updateInventory(_arbitraryvalue) -> void:
	var newInventory = GameManager.core_inventory.duplicate()
	for item in newInventory:
		if not item in currentInventory:
			var item_type = load("res://Resources/Data/Items/Raw%s.tres" % [item] if OreStats.isOre(item) else "res://Resources/Data/Items/%s.tres" % [item])
			var newTemplate = template.duplicate()
			newTemplate.visible = true
			newTemplate.name = item
			newTemplate.get_node("Amount").text = str(newInventory[item]) + "x"
			
			newTemplate.get_node("TextureRect").texture = item_type.icon
			inventory.add_child(newTemplate)
		else:
			inventory.get_node(item).get_node("Amount").text = str(newInventory[item]) + "x"
	for item in currentInventory:
		if not newInventory.has(item):
			inventory.get_node(item).queue_free()
	currentInventory = newInventory.duplicate()

func _on_toggle_pressed() -> void:
	var tween = create_tween().set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "offset_transform_position", Vector2(0, 55) if offset_transform_position == Vector2.ZERO else Vector2.ZERO, 0.2)
	tween.play()
	$Toggle/TextureRect.flip_v = not $Toggle/TextureRect.flip_v
