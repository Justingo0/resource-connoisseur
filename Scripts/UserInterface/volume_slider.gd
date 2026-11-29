extends HSlider

@onready var percent = $Percentage

@export_enum("Master", "Sound", "Music") var sound_group:String = "Master"

func _ready() -> void:
	percent.text = str(int(value*100)) + "%"

func _value_changed(slider_value: float) -> void:
	percent.text = str(int(slider_value*100)) + "%"
	if sound_group == "Master":
		var bus_idx := AudioServer.get_bus_index("Master")
		var db := linear_to_db(slider_value)
		AudioServer.set_bus_volume_db(bus_idx, db)
		AudioServer.set_bus_mute(bus_idx, slider_value <= 0.001)
	if sound_group == "Sound":
		var bus_idx := AudioServer.get_bus_index("Sounds")
		var db := linear_to_db(slider_value)
		AudioServer.set_bus_volume_db(bus_idx, db)
		AudioServer.set_bus_mute(bus_idx, slider_value <= 0.001)
