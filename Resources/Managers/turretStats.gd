extends blockStats

class_name turretStats

@export var topSprite:Texture2D
@export var baseSprite:Texture2D

@export var inventory_size:Array
@export var inventory:Array
@export var input:Dictionary

@export var range:int
@export var reloadSpeed:float
@export var spread:float
@export var shotCount:int
@export var shotInterval:float
@export var firepoints:Array[Vector2]
@export var laser:bool
@export var shotgun:bool

@export var damage:int
@export var curvature:float
@export var projectileSpeed:int
@export var projectileLifetime:float
@export var projectilePierce:int
@export var splashRadius:int
@export var splashDamage:int
@export var widthMultiplier:float
@export var knockAmount:int

@export var firingNoise:AudioStreamMP3
@export_range(-80, 24, 1) var volume:float
