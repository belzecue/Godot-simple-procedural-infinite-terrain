extends Spatial


# Export Vars
export (float, 0.1, 1.0) var mouse_sensitivity_y: float = 0.5


func _unhandled_input(event):
	# Mouse rotation
	if event is InputEventMouseMotion:
		rotate_x(-event.relative.y * mouse_sensitivity_y * 0.01)
