# Based on MIT-licensed code: Copyright (c) 2021 Alex Karev (SandEbru)
# https://github.com/alex-karev/godot-simple-procedural-terrain
# https://github.com/belzecue/godot-simple-procedural-terrain/blob/main/LICENSE

# Procedural 3d terrain with tilemaps
extends Spatial
class_name SimplePCGTerrain

# Signals


# Generator
export(NodePath) var threadPoolNode
export(NodePath) var generatorNode
export(NodePath) var playerNode
# Chunk System
export(Resource) var terrain_config: Resource
var chunkLoadRadius: int = 0
#export var chunkSize: Vector2 = Vector2(50,50)
#export var mapUpdateTime: float = 0.1
# Grid size (for 1 chunk)
var gridSize: Vector2 = Vector2(51,51)
# Enabling/Disabling marching squares
export var marchingSquares: bool = true
# Physics
export var addCollision: bool = true
# Material
export(Array, Material) var materials
# Tilesheet
export var tilesheetSize: Vector2 = Vector2(2,2)
export var tileMargin: Vector2 = Vector2(0.01,0.01)
# Additional
export var offset: Vector3 = Vector3(-0.5,0,-0.5)

# Generator
var threadPool: WorkerThreadPool
var generator
var generatorHasValueFunc:bool = false
var generatorHasHeightFunc:bool = false
var player

# Chunk loading
var loadedChunks = {} # vector2 (pos) = meshInstance
var inProgressChunks = {} # vector2 (pos) = null
# Second thread
#var thread: 
#var threadTime = 0.0
#var threadActive = true
onready var mutex: Mutex = Mutex.new()
#onready var threadTimeMutex: Mutex = Mutex.new()




# Connect to generator and start mesh generation
func _ready():
	# Signals
	#connect("chunk_spawned", self, "chunk_spawned")
	#connect("chunk_removed", self, "chunk_removed")
	
	# Load terrain config.
	assert(terrain_config, "No terrain config!")
	terrain_config = terrain_config as TerrainConfig
	chunkLoadRadius = terrain_config.chunkLoadRadius
	gridSize = terrain_config.gridSize
	var mat: Material = materials[0] as Material
	mat.set_shader_param("distance_fade_max", terrain_config.nearDistFade)
	mat.set_shader_param("distance_fade_min", terrain_config.farDistFade)
	
	if threadPoolNode:
		threadPool = get_node(threadPoolNode) as WorkerThreadPool
	# Find generator
	if generatorNode:
		generator = get_node(generatorNode)
		# Check if generator has value and height functions
		if generator.has_method("get_value"):
			generatorHasValueFunc = true
		if generator.has_method("get_height"):
			generatorHasHeightFunc = true
	# Find player
	if playerNode:
		player = get_node(playerNode)
	# Create thread
	#thread = Thread.new()
	#thread.start(self, "map_update", 0)








# Remove chunk
func remove_chunk(chunkIndex: Vector2):
	# Free nodes
	var chunk = loadedChunks[chunkIndex]
	chunk.call_deferred("queue_free")
	# Emit signal
	#emit_signal("chunk_removed", chunkIndex)
	# Remove from array
	loadedChunks.erase(chunkIndex)
	

#
# Chunk System
#

# Update map at mapUpdateTime rate
func map_update(_i):
	mutex.lock()
	# Get player position
	var playerPosition = translation
	if player:
		playerPosition = player.translation
	# Define current chunk
	var currentChunk = Vector2.ZERO
	currentChunk.x = floor(playerPosition.x/gridSize.x)
	currentChunk.y = floor(playerPosition.z/gridSize.y)
	# Define needed chunks
	var neededChunks = {}
	neededChunks[currentChunk] = null
	if chunkLoadRadius != 0:
		for ring in range(1, chunkLoadRadius+1):
			for x in range(ring*2+1):
				neededChunks[Vector2(x-ring,-ring)+currentChunk] = null
				neededChunks[Vector2(x-ring,ring)+currentChunk] = null
			for y in range(1,ring*2):
				neededChunks[Vector2(ring,y-ring)+currentChunk] = null
				neededChunks[Vector2(-ring,y-ring)+currentChunk] = null
	# Generate needed chunks
	for chunkIndex in neededChunks:
		if not chunkIndex in loadedChunks and not chunkIndex in inProgressChunks:
			inProgressChunks[chunkIndex] = null
			var params = GenerateChunkParams.new(
				chunkIndex,
				generator,
				materials[0],
				gridSize,
				tilesheetSize,
				tileMargin,
				offset,
				marchingSquares,
				generatorHasValueFunc,
				generatorHasHeightFunc
			)
			var result: Array = GenerateChunk.exec(params)
			loadedChunks[chunkIndex] = result[0]
			call_deferred("add_child", loadedChunks[chunkIndex])
			# Add collision
			if addCollision:
				call_deferred("add_collision_node", result[1], loadedChunks[chunkIndex])
			inProgressChunks.erase(chunkIndex)
			break
	# Remove unneeded chunks
	for chunkIndex in loadedChunks:
		if not chunkIndex in neededChunks:
			remove_chunk(chunkIndex)
			break

	mutex.unlock()


func add_collision_node(vertices: PoolVector3Array, meshInstance: MeshInstance) -> void:
	var concaveShape = ConcavePolygonShape.new()
	concaveShape.set_faces(vertices)
	var collisionShape = CollisionShape.new()
	collisionShape.shape = concaveShape
	var staticBody = StaticBody.new()
	staticBody.add_child(collisionShape)
	meshInstance.add_child(staticBody)


func _physics_process(delta):
	if threadPool.work_queue.size() < threadPool.default_worker_thread_count:
		threadPool.add_work(self, "map_update")



"""
# These need to be mutexed
threadActive
threadTime

# The rest are only read from the second thread and untouched
# by the main thread after initialisaton, so don't require any mutex.
mapUpdateTime
player
gridSize
chunkLoadRadius
loadedChunks
tilesheetSize
tileMargin
materials
materialFilters
materialValues
marchingSquares
generatorHasValueFunc
generatorHasHeightFunc
cornerVectors
cell
offset
addCollision
"""
