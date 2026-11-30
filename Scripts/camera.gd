extends Camera2D

signal on_object_placed(obj_type:PackedScene)
signal on_object_deleted
signal on_action_started(action:String)
signal on_action_finised(action:String)

@onready var build_cursor = $BuildCursor
@onready var delete_cursor = $DeleteCursor
@onready var mine_cursor = $DeleteCursor/MineCursor

@onready var player = %Player
@onready var build_menu = %BuildMenu

@onready var inventory_display = $"../../CanvasLayer/InventoryDisplay"
@onready var item_container = $"../../CanvasLayer/InventoryDisplay/ItemContainer"
@onready var item_template = $"../../CanvasLayer/InventoryDisplay/Template"
@onready var item_health_bar = $"../../CanvasLayer/InventoryDisplay/HealthBar"

@export var use_build_costs:bool = true

var dissolve_shader = preload("res://Assets/Shader/dissolve_shader.tres")
var construct_shader = preload("res://Assets/Shader/construct_shader.tres")

var mouse_starting_pos := Vector2.ZERO
var starting_cam_pos := Vector2.ZERO
var dragging := false

var building_mode := false
var building := false
var building_object:PackedScene:
	set(new_object):
		building_object = new_object
		set_build_cursor(building_object)
	get:
		return building_object
@export var building_object_type:blockStats

var last_object_built = null
var building_objects := []
var deleting_objects := []

var predicted_loss := {}

var current_objects := []
var interacting_object = null

var hovering_object = null
#var object_iteration := 0

enum actions {placing, deleting, moving}
var current_action
var object_action

var speed := 1.0

# PRIVATE SETTINGS
var GRID_SIZE = 64

var ZOOM_SPEED = 0.1
@export var MIN_ZOOM = 0.5
@export var MAX_ZOOM = 2.5

func _ready() -> void:
	set_build_cursor(building_object)
	inventory_display.visible = false
	
	GameManager.time_scale = 1.0
	GameManager.core_inventory = {}
	GameManager.conveyor_frame = 0
	
	GameManager.screen_shake.connect(screen_shake)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if ((event.button_index == MOUSE_BUTTON_LEFT and not building_mode) or event.button_index == MOUSE_BUTTON_MIDDLE) and event.is_pressed():
			mouse_starting_pos = get_global_mouse_position()
			starting_cam_pos = position
			dragging = true
			current_action = actions.moving
		if ((event.button_index == MOUSE_BUTTON_LEFT and not building_mode) or event.button_index == MOUSE_BUTTON_MIDDLE) and event.is_released():
			dragging = false
			current_action = null
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			var zoom_value = clamp(zoom + Vector2(ZOOM_SPEED, ZOOM_SPEED), Vector2(MIN_ZOOM, MIN_ZOOM), Vector2(MAX_ZOOM, MAX_ZOOM))
			create_tween().tween_property(self,  "zoom", zoom_value, 0.06)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var zoom_value = clamp(zoom - Vector2(ZOOM_SPEED, ZOOM_SPEED), Vector2(MIN_ZOOM, MIN_ZOOM), Vector2(MAX_ZOOM, MAX_ZOOM))
			create_tween().tween_property(self,  "zoom", zoom_value, 0.06)
	elif event is InputEventMouseMotion:
		if dragging:
			pass
			#var viewport_size = get_viewport().get_visible_rect().size
			#position = (starting_cam_pos + (mouse_starting_pos - get_global_mouse_position()))#.clamp(Vector2(limit_left+viewport_size.x, limit_top+viewport_size.y), Vector2(limit_right-viewport_size.x, limit_bottom-viewport_size.y))
	
	if event.is_action_pressed("Place"):
		if object_action == actions.deleting and current_objects.size() > 0: return
		speed = 1.0
		current_action = actions.placing
		building = true
	if event.is_action_pressed("Delete"):
		building_object = null
		predicted_loss = {}
		if object_action == actions.placing and not current_objects.is_empty(): return
		if not building_objects.is_empty():
			for object in building_objects:
				object.queue_free()
			building_objects.clear()
			current_action = null
			return
		if (delete_cursor.get_overlapping_areas()+delete_cursor.get_overlapping_bodies()).is_empty():
			return
		current_action = actions.deleting
		building = true
		
		#building_object = null
		#build_cursor.modulate = Color.from_rgba8(255, 255, 255, 107)
		#
		#if object_action == actions.placing:
			#return
		#elif object_action == null and not current_objects.is_empty():
			#for object in current_objects:
				#object.queue_free()
			#current_objects.clear()
		#
		#current_action = actions.deleting
		#building = true

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Pause"):
		if GameManager.time_scale == 0.0: return
		if current_objects.is_empty(): return
		speed = 1.0 if speed == 0.0 else 0.0
	if event.is_action_pressed("Cancel"):
		if current_objects.is_empty(): return
		if object_action == actions.placing:
			for object in current_objects:
				object.queue_free()
		elif object_action == actions.deleting:
			for object in current_objects:
				object.destroy_time = object.max_destroy_time
				object.material = null
				object.modulate = Color.WHITE
				continue
		on_action_finised.emit("placing")
		$Building.stop()
		current_objects.clear()
	if event.is_action_released("Place"):
		if object_action == actions.deleting and current_objects.size() > 0: return
		
		build_cursor.modulate = Color.from_rgba8(255, 255, 255, 107)
		
		current_objects.append_array(building_objects)
		object_action = actions.placing
		if not current_objects.is_empty():
			on_action_started.emit("placing")
			if $Building.playing != true:
				$Building.play()
		
		#var inv = %Home.inventory.duplicate()
		#for key in predicted_loss:
			#inv[key] -= predicted_loss[key] - building_object_type.buildCosts[key]
			#predicted_loss[key] -= building_object_type.buildCosts[key]
			#if inv[key] <= 0:
				#inv.erase(key)
		#%Home.inventory = inv
		
		building = false
		current_action = null
		last_object_built = null
		building_objects.clear()
	if event.is_action_released("Delete"):
		if object_action == actions.placing and not current_objects.is_empty(): return
		
		current_objects.append_array(deleting_objects)
		object_action = actions.deleting
		if not current_objects.is_empty():
			on_action_started.emit("deleting")
			
		
		building = false
		current_action = null
		deleting_objects.clear()

func _physics_process(delta: float) -> void:
	if GameManager.time_scale <= 0.0:
		keyboard_movement(delta)
	else:
		position = Vector2.ZERO
	
	if building:
		if current_action == actions.placing:
			place(building_object)
		elif current_action == actions.deleting:
			delete()
	
	if hovering_object:
		if "health" in hovering_object and "max_health" in hovering_object:
			item_health_bar.max_value = hovering_object.max_health
			item_health_bar.value = hovering_object.health
		if hovering_object.is_in_group("Conveyor"):
			if hovering_object.item != null:
				update_inventory_display({hovering_object.item.itemType:1})
			else:
				update_inventory_display({})
		elif hovering_object.is_in_group("Container"):
			var common = hovering_object.inventory.duplicate()
			if "inventory_2" in hovering_object and not hovering_object.inventory_2.is_empty():
				common[hovering_object.inventory_2.keys()[0]] = hovering_object.inventory_2.values()[0]
			update_inventory_display(common)
	
	inventory_display.position = inventory_display.get_global_mouse_position()
	build_cursor.global_position = get_global_mouse_position().snapped(Vector2(GRID_SIZE, GRID_SIZE))
	delete_cursor.global_position = get_global_mouse_position().snapped(Vector2(GRID_SIZE, GRID_SIZE))
	
	if not current_objects.is_empty():
		#print("Has Current Objects")
		var object = current_objects[0]
		if not object:
			return
		interacting_object = object
		#print("Object exist")
		if object_action == actions.deleting:
			#print("Deleting ", current_objects)
			if "destroy_time" in object:
				object.destroy_time = max(object.destroy_time - delta*GameManager.time_scale*speed, 0)
				if not object.material:
					object.material = dissolve_shader.duplicate()
				object.material.set_shader_parameter("dissolve_progress", 1-object.destroy_time/object.max_destroy_time)
				if object.destroy_time == 0.0:
					if use_build_costs:
						var inv = %Home.inventory.duplicate()
						for cost in object.type.buildCosts.keys():
							if not inv.has(cost):
								inv[cost] = 0
							inv[cost] += object.type.buildCosts[cost]
						%Home.inventory = inv
					object.queue_free()
					current_objects.erase(object)
					if current_objects.is_empty():
						on_action_finised.emit("deleting")
						predicted_loss = {}
						$Building.stop()
			else:
				if use_build_costs:
					var inv = %Home.inventory.duplicate()
					for cost in object.type.buildCosts.keys():
						if not inv.has(cost):
							inv[cost] = 0
						inv[cost] += object.type.buildCosts[cost]
					%Home.inventory = inv
				object.queue_free()
				current_objects.erase(object)
				if current_objects.is_empty():
					on_action_finised.emit("deleting")
					predicted_loss = {}
					$Building.stop()
		elif object_action == actions.placing:
			if "destroy_time" in object:
				object.destroy_time = min(object.destroy_time + delta*GameManager.time_scale*speed, object.max_destroy_time)
				if not object.material:
					object.material = construct_shader.duplicate()
				object.material.set_shader_parameter("dissolve_progress", 1-object.destroy_time/object.max_destroy_time)
				if object.destroy_time == object.max_destroy_time:
					#object.held = false
					if use_build_costs:
						var inv = %Home.inventory.duplicate()
						for cost in object.type.buildCosts.keys():
							inv[cost] -= object.type.buildCosts[cost]
							if inv[cost] <= 0:
								inv.erase(cost)
						%Home.inventory = inv
					object.modulate = Color.from_rgba8(255, 255, 255, 255)
					object.material = null
					current_objects.erase(object)
					if current_objects.is_empty():
						on_action_finised.emit("placing")
						predicted_loss = {}
						$Building.stop()
			else:
				if use_build_costs:
					var inv = %Home.inventory.duplicate()
					for cost in object.type.buildCosts.keys():
						inv[cost] -= object.type.buildCosts[cost]
						if inv[cost] <= 0:
							inv.erase(cost)
					%Home.inventory = inv
				object.modulate = Color.from_rgba8(255, 255, 255, 255)
				object.material = null
				current_objects.erase(object)
				if current_objects.is_empty():
					on_action_finised.emit("placing")
					predicted_loss = {}
					$Building.stop()

func keyboard_movement(delta):
	var moveVector = Input.get_vector("leftButton", "rightButton", "upButton", "downButton")
	#var viewport_size = get_viewport().get_visible_rect().size
	position += moveVector * 500 * delta

func set_build_cursor(object:PackedScene):
	for child in build_cursor.get_children():
		child.queue_free()
	
	if not object:
		building_mode = false
		return
	building_mode = true
	
	var highlight = object.instantiate() as Area2D
	if "held" in highlight:
		highlight.held = true
	if "type" in highlight:
		highlight.type = building_object_type
	highlight.collision_layer = 0
	highlight.collision_mask = 1
	build_cursor.add_child(highlight)
	highlight.position = Vector2.ZERO
	
	if "held" in highlight:
		highlight.held = true

func place(object:PackedScene):
	if not building_object:
		var overlapping = mine_cursor.get_overlapping_areas()+mine_cursor.get_overlapping_bodies()
		if not overlapping.is_empty():
			var selectingOre = overlapping[0]
			if selectingOre and selectingOre.is_in_group("Ore"):
				player.give_action(player.actions.mining, selectingOre)
			else:
				player.give_action(player.actions.default, null)
		else:
			player.give_action(player.actions.default, null)
	if not object or not building_mode or dragging: return
	player.give_action(player.actions.default, null)
	if build_cursor.get_child(0).has_overlapping_areas() or build_cursor.get_child(0).has_overlapping_bodies() and not build_cursor.get_child(0).is_in_group("OverwriteSelf"):
		if last_object_built and last_object_built.is_in_group("Rotate") and build_cursor.global_position != last_object_built.global_position:
			var direction = last_object_built.global_position.direction_to(get_global_mouse_position())
			if abs(direction.x) > abs(direction.y):
				direction = Vector2(sign(direction.x), 0)
			else:
				direction = Vector2(0, sign(direction.y))
			last_object_built.rotation = deg_to_rad(rad_to_deg(direction.angle()) + 90)
		return
	
	#if not deleting_objects.is_empty():
		#for deleting_obj in deleting_objects:
			#if not deleting_obj: continue
			#deleting_obj.destroy_time = deleting_obj.max_destroy_time
			#deleting_obj.material = null
		#deleting_objects.clear()
	if use_build_costs:
		var inv = %Home.inventory
		var buildCost = building_object_type.buildCosts
		if predicted_loss.is_empty():
			predicted_loss = buildCost.duplicate()
			#print(predicted_loss)
		if not inv.has_all(predicted_loss.keys()):
			build_menu.send_announcement.emit("Insufficient Resources!")
			return
		for key in predicted_loss:
			#print(inv, predicted_loss)
			if inv[key] < predicted_loss[key]:
				build_menu.send_announcement.emit("Insufficient Resources!")
				return
		
		var combined = {}
		for key in buildCost:
			combined[key] = predicted_loss[key] + buildCost[key]
		predicted_loss = combined
	
	var placed_object = object.instantiate()
	if placed_object.is_in_group("OverwriteSelf"):
		var deleting = delete_cursor.get_overlapping_areas()+delete_cursor.get_overlapping_bodies()
		if not deleting.is_empty():
			deleting[0].queue_free()
	
	$Placing.play()
	
	if "type" in placed_object:
		placed_object.type = building_object_type
	
	get_tree().current_scene.add_child(placed_object)
	#placed_object.held = true
	placed_object.destroy_time = 0
	placed_object.global_position = build_cursor.global_position
	#placed_object.material = construct_shader.duplicate()
	placed_object.modulate = Color.from_rgba8(255, 255, 255, 140)
	building_objects.append(placed_object)
	
	on_object_placed.emit(object)
	
	if last_object_built and last_object_built.is_in_group("Rotate"):
		var direction = last_object_built.global_position.direction_to(placed_object.global_position)
		if abs(direction.x) > abs(direction.y):
			direction = Vector2(sign(direction.x), 0)
		else:
			direction = Vector2(0, sign(direction.y))
		last_object_built.rotation = deg_to_rad(rad_to_deg(direction.angle()) + 90)
		placed_object.rotation = deg_to_rad(rad_to_deg(direction.angle()) + 90)
	last_object_built = placed_object
	
	#current_action = actions.placing

func delete():
	if dragging: return
	var objects = delete_cursor.get_overlapping_areas()+delete_cursor.get_overlapping_bodies()
	if not objects.is_empty():
		var deleting_object = objects[0]
		if deleting_object and deleting_object.is_in_group("Block") and deleting_object.held == false and not deleting_object.is_in_group("Unbreakable"):
			if deleting_object in deleting_objects or deleting_object in current_objects: return
			if $Building.playing != true:
				$Building.play()
			deleting_object.destroy_time = deleting_object.max_destroy_time
			deleting_object.material = dissolve_shader.duplicate()
			deleting_objects.append(deleting_object)
			on_object_deleted.emit()
	
	#current_action = actions.deleting

func update_inventory_display(items:Dictionary):
	item_container.visible = true
	var item_keys = items.keys()
	for child in item_container.get_children():
		child.queue_free()
	#for item in item_keys:
		#var amount = items[item]
		#var index = item_keys.find(item)
		#var item_display = item_container.get_child(index)
		#
	for item in item_keys:
		#var index = item_container.get_children().find(item_display)
		var amount = items[item]
		var item_temp = item_template.duplicate()
		
		item_container.add_child(item_temp)
		item_temp.texture = load("res://Resources/Data/Items/Raw"+item+".tres" if OreStats.isOre(item) else "res://Resources/Data/Items/"+item+".tres").icon
		item_temp.get_child(0).text = str(amount) + "x"
		#if item_display.name in item_keys:
			#item_display.visible = true
			#item_display.get_child(0).text = "x" + str(items[item_display.name])
			#item_display.texture = load("res://Resources/Data/Ores/"+item_display.name+".tres").icon

func update_inventory_health(block:Area2D):
	if block:
		if "max_health" in block:
			item_health_bar.visible = true
			item_health_bar.max_value = block.max_health
			item_health_bar.value = block.health
	else:
		item_health_bar.visible = false

func _on_delete_cursor_area_entered(area: Area2D) -> void:
	if area.is_in_group("Block") and area.held == false:
		hovering_object = area
		
		if hovering_object.has_method("highlight"):
			hovering_object.highlight(true)
		if area.is_in_group("Conveyor") or area.is_in_group("Container"):
			if area.is_in_group("Conveyor"):
				if area.item != null:
					update_inventory_display({area.item.itemType:1})
				else:
					update_inventory_display({})
			elif area.is_in_group("Container"):
				var common = area.inventory.duplicate()
				if "inventory_2" in area and not area.inventory_2.is_empty():
					common[area.inventory_2.keys()[0]] = area.inventory_2.values()[0]
				update_inventory_display(common)
		else:
			update_inventory_display({})
		update_inventory_health(area)
		inventory_display.visible = true

func _on_delete_cursor_area_exited(area: Area2D) -> void:
	if area.is_in_group("Block") and hovering_object == area:
		if area.has_method("highlight"):
			area.highlight(false)
		hovering_object = null
		inventory_display.visible = false
		item_container.visible = false

func screen_shake(period:float, magnitude:float):
	var initial_position = offset
	var elapsed_time:float = 0.0
	while elapsed_time < period:
		var random_offset = Vector2(randf_range(-magnitude, magnitude), randf_range(-magnitude, magnitude))
		offset = initial_position + random_offset
		elapsed_time += get_process_delta_time()
		await get_tree().process_frame
		offset = initial_position
