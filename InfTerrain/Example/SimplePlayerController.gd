extends KinematicBody

export var mouse_sensitivity: float = 0.005
export var speed: float = 20.0
export var smoothing: float = 10.0
export var gravity: float = 8.0
export var spawnHeight: float = 10.0
export var deathHeight: float = -20.0
var dir := Vector3.ZERO

# Assigned nodes.
onready var physics_body: KinematicBody = self
onready var visual_body: Spatial = $Camera
onready var visual_body_target: Spatial = $CamHead
onready var meshInstance: MeshInstance = $MeshInstance

# Variables.
var visual_body_transform_old: Transform


func _init():
	if Engine.physics_jitter_fix != 0: Engine.physics_jitter_fix = 0


func _ready():
	set_physics_process(false)
	remove_child(visual_body)
	call_deferred("moveCamera")
	global_transform.origin.y = spawnHeight
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func moveCamera():
	get_parent().add_child(visual_body)
	#visual_body.set_as_toplevel(true)
	set_physics_process(true)


# Controls
func _unhandled_input(event):
	if Input.is_action_just_pressed("ui_toggle_mesh"):
		meshInstance.visible = not meshInstance.visible
	
	# WASD
	#axis = Vector2.ZERO
	dir = Vector3.ZERO
	var basis: Basis = transform.basis
	if Input.is_action_pressed("ui_up"):
		dir += -basis.z
	if Input.is_action_pressed("ui_down"):
		dir += basis.z
	if Input.is_action_pressed("ui_left"):
		dir += -basis.x
	if Input.is_action_pressed("ui_right"):
		dir += basis.x
	
	# Mouse rotation
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)


# Movement
func _physics_process(delta):
	# Store last position
	visual_body_transform_old = visual_body_target.global_transform 
	var velocity = dir.normalized() *speed + Vector3.DOWN*gravity
	move_and_slide(velocity, Vector3.UP)
	# Fix endless fall
	if global_transform.origin.y < deathHeight:
		global_transform.origin.y = spawnHeight


func _process(delta):
	# Interpolate movement for visual body.
#	visual_body.global_transform = visual_body_transform_old.interpolate_with(
#		visual_body_target.global_transform,
#		Engine.get_physics_interpolation_fraction()
#	)
	
	var gpif: float = Engine.get_physics_interpolation_fraction()
	var new_transform: Transform = visual_body_transform_old.interpolate_with(
		visual_body_target.global_transform,
		gpif
	)
	
	var origin_diff: Vector3 = new_transform.origin - visual_body.global_transform.origin
	
	# Compensate for frame delay by extrapolating new origin
	new_transform.origin += origin_diff * (1.0 - gpif)
	
	visual_body.global_transform = visual_body.global_transform.interpolate_with(
		new_transform,
		delta * smoothing
	)
	
