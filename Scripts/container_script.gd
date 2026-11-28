extends Area2D

@onready var death_particle = $DeathParticle

@export var max_health:int
@export var health = 2000

signal inventory_changed(value:int)

@export var inventory = {}:
	set(new_val):
		inventory = new_val
		GameManager.core_inventory = inventory
		#print("no way broski")
@export var inventory_size:int

@export var max_destroy_time:float
@export var destroy_time:float = 0.0

@export var held:bool

func _ready() -> void:
	GameManager.core_inventory = inventory
	max_health = health

func get_disabled() -> bool:
	if destroy_time == max_destroy_time and held == false:
		return false
	return true

func take_damage(damage: int) -> void:
	health -= damage
	if health < 1:
		GameManager.screen_shake.emit(0.8, 15)
		death_particle.emitting = true
		remove_child(death_particle)
		get_tree().current_scene.add_child(death_particle)
		death_particle.global_position = global_position
		queue_free()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		GameManager.time_scale = 0.0
		GameManager.core_destroyed.emit()
