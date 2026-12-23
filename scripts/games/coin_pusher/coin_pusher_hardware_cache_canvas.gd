extends "res://scripts/ui/game_surface_canvas.gd"

# Retains cabinet hardware drawing commands.

var hardware_renderer: RefCounted
var hardware_state: Dictionary = {}


func _ready() -> void:
	set_process(false)
	set_physics_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	# The parent surface owns input regions.
	hit_regions = []
	ink.begin(self, Rect2(Vector2.ZERO, size))
	if hardware_renderer != null and hardware_renderer.has_method("draw_hardware_cache_layer"):
		hardware_renderer.call("draw_hardware_cache_layer", self, hardware_state)
	ink.finish()
	hit_regions = []
