# Updates terrain material with camera position.
# Used to control distance fade.

extends Camera

onready var simple_PCG: SimplePCGTerrain = \
	get_tree().root.get_node("Spatial").get_node("SimplePCGTerrain")
onready var material: Material = simple_PCG.materials[0]


func _process(delta):
	material.set("shader_param/cameraPos", global_transform.origin)
