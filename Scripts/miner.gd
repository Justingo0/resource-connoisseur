extends Area2D

@onready var driller_anim = $Drill/AnimationPlayer
@onready var death_particle = $DeathParticle

@export var max_health:int
@export var health = 200 

@export var type:minerStats

var oreCount = 0
var mineTime = 0
var time = 0
@export var held:bool = false
@export var conveyors = []:
	set(newValue):
		conveyors = newValue
		#print(conveyors)
	get:
		return conveyors

@export var max_destroy_time:float
@export var destroy_time:float = 0.0:
	set(new_val):
		destroy_time = new_val
		if destroy_time == max_destroy_time:
			if not has_node("Drill"): return
			$Drill.visible = true
		else:
			if not has_node("Drill"): return
			$Drill.visible = false
	get:
		return destroy_time

var conveyorInterval = 0
var resources = 0
var resourcesUnderneath = []
var resourceInterval = 0
@onready var ore_item = preload("res://Scenes/ore_item.tscn")
var minerSelf = self

var last_generated_item = null
var selected_conveyor = null

func _ready() -> void:
	max_health = health
	driller_anim.speed_scale = 0
	$Drill.visible = true
	if !held:
		driller_anim.play("new_animation")

func get_disabled() -> bool:
	if destroy_time == max_destroy_time and held == false:
		return false
	return true

func _process(delta: float) -> void:
	time += delta*GameManager.time_scale
	if oreCount > 0 and time > mineTime:
		resources = min(resources + 1, 10)
		if resources > 0:
			output()
		time = 0
	if last_generated_item and selected_conveyor and (selected_conveyor.item == null): #or selected_conveyor.item_incoming == last_generated_item):
		last_generated_item.global_position = last_generated_item.global_position.move_toward(selected_conveyor.global_position, 400*delta*GameManager.time_scale)
		if last_generated_item.global_position == selected_conveyor.global_position:
			selected_conveyor.item = last_generated_item
			selected_conveyor.item_incoming = null
			last_generated_item = null
			selected_conveyor = null

func _on_area_2d_area_entered(area: Area2D) -> void:
	if area.is_in_group("Conveyor") or area.is_in_group("Container") and area.held == false:
		conveyors.append(area)
		conveyors = conveyors

func _on_area_2d_area_exited(area: Area2D) -> void:
	if area.is_in_group("Conveyor") or area.is_in_group("Container") and area in conveyors:
		conveyors.erase(area)
		conveyors = conveyors

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("Ore"):
		resourcesUnderneath.append(area.type.name)
		oreCount += 1
		#print(resourcesUnderneath)
		mineTime = int(4.0/oreCount)
		driller_anim.speed_scale = oreCount

func _on_area_exited(area: Area2D) -> void:
	if area.is_in_group("Ore"):
		resourcesUnderneath.erase(area.type.name)
		oreCount -= 1
		#print(resourcesUnderneath)
		if oreCount > 0: mineTime = int(4.0/oreCount)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if last_generated_item:
			last_generated_item.queue_free()
			selected_conveyor.item_incoming = null

func output():
	if not conveyors.is_empty() and resources > 0:
		selected_conveyor = conveyors[conveyorInterval%conveyors.size()]
		var itemType = resourcesUnderneath[conveyorInterval%resourcesUnderneath.size()]
		if selected_conveyor.is_in_group("Conveyor"):
			if selected_conveyor.item != null: #or selected_conveyor.item_incoming != null:
				for i in conveyors.size():
					conveyorInterval += 1
					selected_conveyor = conveyors[conveyorInterval%conveyors.size()]
					if selected_conveyor.is_in_group("Container"): continue
					if selected_conveyor.item == null: return #or selected_conveyor.item_incoming == null: return
			if (selected_conveyor.item == null) and selected_conveyor.held == false and !held:
				if last_generated_item:
					last_generated_item.queue_free()
					last_generated_item = null
				last_generated_item = ore_item.instantiate()
				
				last_generated_item.itemType = itemType
				get_tree().current_scene.add_child(last_generated_item)
				conveyorInterval += 1
				resources -= 1
				
				selected_conveyor.item_incoming = last_generated_item
				
				var starting_pos = global_position
				if (selected_conveyor.global_position.y - global_position.y) == 64.0 or (selected_conveyor.global_position.y - global_position.y) == -128:
					#print((selected_conveyor.global_position.y - global_position.y), " - ", (selected_conveyor.global_position.y - global_position.y) > 0.0, " - From Bottom or Top")
					starting_pos.x = selected_conveyor.global_position.x
					if (selected_conveyor.global_position.y - global_position.y) == -128:
						starting_pos.y -= 64
				else:
					#print((selected_conveyor.global_position.y - global_position.y), " - ", (selected_conveyor.global_position.y - global_position.y) > 0.0, " - From Left or Right")
					starting_pos.y = selected_conveyor.global_position.y
					if (selected_conveyor.global_position.x - global_position.x) == -128:
						starting_pos.x -= 64
				
				last_generated_item.global_position = starting_pos #- (64 * global_position.direction_to(selected_conveyor.global_position))
		elif selected_conveyor.is_in_group("Container"):
			conveyorInterval += 1
			if "inputItem" in selected_conveyor and not itemType in selected_conveyor.inputItem.keys()[0]:
				if "inputItem" in selected_conveyor and selected_conveyor.inputItem.size() >= 2 and not itemType in selected_conveyor.inputItem.keys()[1]:
					return
				elif "inputItem" in selected_conveyor and selected_conveyor.inputItem.size() == 1:
					return
			
			var size = 0
			for value in selected_conveyor.inventory.values():
				size += value
			if size >= selected_conveyor.inventory_size:
				if "inputItem" in selected_conveyor and selected_conveyor.inputItem.size() == 2 and itemType == selected_conveyor.inputItem.keys()[1]:
					var size_2 = 0
					for value in selected_conveyor.inventory_2.values():
						size_2 += value
					if size_2 >= selected_conveyor.inventory_size: return
				else:
					return
			resources -= 1
			
			if "inputItem" in selected_conveyor and selected_conveyor.inputItem.size() == 2 and itemType == selected_conveyor.inputItem.keys()[1]:
				if not (itemType in selected_conveyor.inventory_2.keys()):
					selected_conveyor.inventory_2[itemType] = 0
				selected_conveyor.inventory_2[itemType] += 1
				selected_conveyor.inventory_2 = selected_conveyor.inventory_2
				return
			
			if not (itemType in selected_conveyor.inventory.keys()):
				selected_conveyor.inventory[itemType] = 0
			selected_conveyor.inventory[itemType] += 1
			selected_conveyor.inventory = selected_conveyor.inventory

func take_damage(damage: int) -> void:
	health -= damage
	if health < 1:
		GameManager.screen_shake.emit(0.1, 6)
		death_particle.emitting = true
		remove_child(death_particle)
		get_tree().current_scene.add_child(death_particle)
		death_particle.global_position = global_position
		queue_free()
