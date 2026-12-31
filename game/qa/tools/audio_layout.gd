extends Node
## Writes res://audio/bus_layout.tres from AudioMixer.construct(). Run after changing buses: tools/gd tool res://qa/tools/audio_layout.gd
func run() -> void:
	AudioMixer.construct(); var l := AudioServer.generate_bus_layout(); print("SAVE ", error_string(ResourceSaver.save(l, "res://audio/bus_layout.tres")), " buses ", AudioServer.bus_count)
