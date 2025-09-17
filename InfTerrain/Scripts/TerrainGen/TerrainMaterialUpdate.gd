# Updates terrain material with camera position.
# Used to control distance fade.

extends Camera

onready var simple_PCG: SimplePCGTerrain = \
	get_tree().root.get_node("Spatial").get_node("SimplePCGTerrain")
onready var material: Material = simple_PCG.materials[0]


func _ready():
	call_deferred("_wait_for_globals") # Wait a frame for all nodes to register with Global.gd.


func _wait_for_globals():
	var _value = Globals.get_ref_or_null("simple_pcg_terrain").terrain_config.farDistFade
	if _value: far = _value


func _process(delta):
	material.set_shader_param("cameraPos", global_transform.origin)
