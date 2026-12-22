class_name AudioBus
#Volume and mute of a sound bus by its name: Master, Music or Sfx

static func volume(bus: String) -> float:
	return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus))

static func set_volume(decibels: float, bus: String) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), decibels)

static func enabled(bus: String) -> bool:
	return not AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))

static func set_enabled(on: bool, bus: String) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(bus), not on)

#the slider shows the volume of the bus and changes it
static func connect_slider(slider: Slider, bus: String) -> void:
	slider.value = volume(bus)
	slider.value_changed.connect(set_volume.bind(bus))
