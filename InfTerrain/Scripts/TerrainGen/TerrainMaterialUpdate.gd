# Updates terrain material with camera position.
# Used to control distance fade.

extends Camera

onready var simple_PCG: SimplePCGTerrain = \
	get_tree().root.get_node("Spatial").get_node("SimplePCGTerrain")
onready var material: Material = simple_PCG.materials[0]
onready var globals: Node = get_node_or_null("/root/Globals") as Globals


func _ready():
	assert(globals, "Need Globals autoloaded.")
	call_deferred("_wait_for_refs") # Wait a frame for all nodes to register with Global.gd.


func _wait_for_refs():
	var ref: Node = globals.get_value_or_null("simple_pcg_terrain")
	far = ref.terrain_config.farDistFade


func _process(delta):
	material.set_shader_param("cameraPos", global_transform.origin)
