extends Area2D

@onready var despawn = $Despawn

@export var enemyBullet:bool
@export var widthMultiplier:float
@export var knockAmount:int
@export var range:int
var oneShot = false
@export var laser:bool
@export var projectileSpeed:int
@export var projectileLifetime:float
@export var projectilePierce:int
@export var damage:int
@export var splashRadius:int
@export var splashDamage:int
var forwardDirection:Vector2

func _ready() -> void:
	despawn.wait_time = projectileLifetime
	despawn.start()

func _physics_process(delta: float) -> void:
	if GameManager.time_scale == 0:
		despawn.paused = true
	else:
		despawn.paused = false
	forwardDirection = Vector2.from_angle(rotation)
	if laser == true:
		scale.x = projectileSpeed * projectileLifetime / 20
		if !oneShot:
			scale.y *= widthMultiplier
			global_position += forwardDirection * range * 32
			oneShot = true
	else:
		global_position += forwardDirection * projectileSpeed * delta * GameManager.time_scale

func _on_area_entered(area: Area2D) -> void:
	if(enemyBullet and area.is_in_group("Block")):
		area.take_damage(damage)
		projectilePierce -= 1
		if projectilePierce < 0:
			queue_free()

func _on_body_entered(body: Node2D) -> void:
	if(!enemyBullet and body.is_in_group("Enemy")):
		body.take_damage(damage)
		body.knockback(forwardDirection, knockAmount)
		projectilePierce -= 1
		if projectilePierce < 0:
			queue_free()

func _on_despawn_timeout() -> void:
	queue_free()
