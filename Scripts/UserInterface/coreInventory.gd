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
	var newInventory = GameManager.core_inventory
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
			
	currentInventory = newInventory
