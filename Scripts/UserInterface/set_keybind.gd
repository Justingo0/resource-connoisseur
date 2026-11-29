extends HBoxContainer

@onready var input_button = $Input

@export var action_name:String

var listening:bool

var previous_key:String

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if listening:
			listening = false
			$"../../Cancel".visible = true
			if event.keycode == KEY_ESCAPE:
				input_button.text = previous_key
				return
			
			InputMap.action_erase_events(action_name)
			var new_event = InputEventKey.new()
			new_event.keycode = event.keycode
			InputMap.action_add_event(action_name, new_event)
			
			var key_name = OS.get_keycode_string(event.keycode)
			previous_key = key_name
			GameManager.saved_keybinds[action_name] = key_name
			input_button.text = key_name

func _ready() -> void:
	input_button.text = GameManager.saved_keybinds[action_name]
	previous_key = input_button.text
	input_button.pressed.connect(func():
		listening = true
		input_button.text = "?"
		$"../../Cancel".visible = false)
	input_button.focus_exited.connect(func():
		listening = false
		input_button.text = previous_key
		if $"../../Cancel".visible == false:
			$"../../Cancel".visible = true)
