extends Node

signal on_inventory_changed(eh:bool)
signal core_destroyed
signal game_won

signal screen_shake(duration:float, magnitude:float)

# Loaded Values
static var times_logged:int = 0
static var saved_keybinds:Dictionary = {"leftButton":"A", "rightButton":"D", "upButton":"W", "downButton":"S", "Pause":"C", "Cancel":"X"}

# Game Values
static var tutorial_mode:bool = false
static var peacful_mode:bool = false

static var enemy_count:int = 0

static var time_scale:float = 1
static var conveyor_frame:int = 0

static var levels_completed:int = 0
static var next_scene:String

static var ore_hovered:Area2D

var audio_streamer

@export var core_inventory:Dictionary = {}:
	set(new_val):
		core_inventory = new_val
		on_inventory_changed.emit(true)

func _ready() -> void:
	times_logged += 1
	audio_streamer = AudioStreamPlayer2D.new()
	audio_streamer.stream = load("res://Assets/Sounds/ButtonPress.mp3")
	audio_streamer.bus = &"Sounds"
	add_child(audio_streamer)
	get_tree().node_added.connect(_on_node_added)
	_connect_existing_buttons(get_tree().root)

func _connect_existing_buttons(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_connect_existing_buttons(child)

func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		if not node.pressed.is_connected(_play_hover_sound):
			node.pressed.connect(_play_hover_sound)

func _play_hover_sound() -> void:
	audio_streamer.play()
