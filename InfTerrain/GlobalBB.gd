# Global blackboard

extends Node

var player_camera: Camera
var player_camera_pos: Vector3


func _process(delta) -> void:
	# Get player camera position in worldspace
	player_camera_pos = player_camera.global_transform.origin
