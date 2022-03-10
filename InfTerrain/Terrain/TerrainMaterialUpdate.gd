# Updates terrain material with camera position.
# Used to control distance fade.

extends Camera


onready var material: Material = \
	get_tree().root.get_node("Spatial").get_node("SimplePCGTerrain").materials[0]


func _ready() -> void:
	# Register self with Global BB
	GlobalBB.player_camera = self


func _process(delta):
	material.set_shader_param("cameraPos", GlobalBB.player_camera_pos)
