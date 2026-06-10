extends Node3D
class_name Level0Generator

@onready var biome: Label = $Text/Biome

@export var carpet_prefab: PackedScene = preload("res://Scenes/Blocks/level_0_carpet.tscn")
@export var ceiling_prefab: PackedScene = preload("res://Scenes/Blocks/level_0_ceiling.tscn")
@export var wall_prefab: PackedScene = preload("res://Scenes/Blocks/level_0_wall.tscn")
@export var player_prefab: PackedScene = preload("res://Scenes/Player/player.tscn")
@export var tile_size: float = 2.0
@export var render_distance: int = 15
@export var random_seed: int = 0
@export var ceiling_height: float = 3.0

# Room generation settings
@export_category("Room Settings")
@export var room_width: int = 10
@export var room_height: int = 10
@export var corridor_width: int = 3
@export var render_room_distance: int = 5

# Biome light prefabs
@export_category("Biome Prefabs")
@export var yellow_halls_light: PackedScene = preload("res://Scenes/Blocks/level_0_light.tscn")
@export var redrooms_light: PackedScene = preload("res://Scenes/Blocks/level_0_light_red_rooms.tscn")
@export var blackout_zone_light: PackedScene = preload("res://Scenes/Blocks/level_0_light_blackout_zone.tscn")

enum RoomType {
	START,
	HALLWAY,
	REDROOM,
	BLACKOUT,
	LOOP,
	DEAD_END,
	SECRET,
	MONITOR
}

var room_colors: Dictionary = {
	RoomType.START: "Start Room",
	RoomType.HALLWAY: "Yellow Hallway",
	RoomType.REDROOM: "Red Room",
	RoomType.BLACKOUT: "Blackout Zone",
	RoomType.LOOP: "Looping Corridor",
	RoomType.DEAD_END: "Dead End",
	RoomType.SECRET: "???",
	RoomType.MONITOR: "Surveillance"
}

var room_light_prefabs: Dictionary = {
	RoomType.START: preload("res://Scenes/Blocks/level_0_light.tscn"),
	RoomType.HALLWAY: preload("res://Scenes/Blocks/level_0_light.tscn"),
	RoomType.REDROOM: preload("res://Scenes/Blocks/level_0_light_red_rooms.tscn"),
	RoomType.BLACKOUT: preload("res://Scenes/Blocks/level_0_light_blackout_zone.tscn"),
	RoomType.LOOP: preload("res://Scenes/Blocks/level_0_light.tscn"),
	RoomType.DEAD_END: preload("res://Scenes/Blocks/level_0_light.tscn"),
	RoomType.SECRET: preload("res://Scenes/Blocks/level_0_light_blackout_zone.tscn"),
	RoomType.MONITOR: preload("res://Scenes/Blocks/level_0_light_red_rooms.tscn")
}

var tiles: Dictionary = {}
var ceilings: Dictionary = {}
var lights: Dictionary = {}
var walls: Dictionary = {}

var last_player_room_x: int = 0
var last_player_room_z: int = 0
var player_ref: Node3D = null
var spawned_player: CharacterBody3D = null

var world_seed: int = 0
var room_grid: Dictionary = {}
var door_grid: Dictionary = {}

# Store all pre-determined room data
var pregenerated_rooms: Dictionary = {}

# Loading flags
var generation_complete: bool = false
var tiles_generated: bool = false

func _ready():
	# Initialize seed FIRST - before any generation
	if random_seed != 0:
		world_seed = random_seed
		seed(world_seed)
	else:
		world_seed = randi()
		seed(world_seed)
	
	print("World Seed: ", world_seed)
	print("Pre-generating entire world layout...")
	
	validate_prefabs()
	
	# Pre-generate EVERYTHING based on seed
	pregenerate_all_rooms()
	
	# Generate initial tiles around spawn
	generate_initial_tiles()
	
	# Wait a tiny bit for physics to stabilize, then spawn player
	await get_tree().create_timer(0.5).timeout
	spawn_player_safe()
	await get_tree().process_frame
	find_player()
	
	print("Generation complete! Player spawned safely.")

func generate_initial_tiles():
	print("Generating initial tiles around spawn...")
	
	# Generate tiles around the start room (room 0,0)
	var center_room_x = 0
	var center_room_z = 0
	
	for room_x in range(center_room_x - render_room_distance, center_room_x + render_room_distance + 1):
		for room_z in range(center_room_z - render_room_distance, center_room_z + render_room_distance + 1):
			var room_key = "%d,%d" % [room_x, room_z]
			if pregenerated_rooms.has(room_key):
				generate_room_from_precalculated(room_key)
	
	tiles_generated = true
	print("Initial tiles generated!")

func validate_prefabs():
	if carpet_prefab == null:
		print("ERROR: carpet_prefab is not assigned!")
	if ceiling_prefab == null:
		print("ERROR: ceiling_prefab is not assigned!")
	if wall_prefab == null:
		print("ERROR: wall_prefab is not assigned!")
	if player_prefab == null:
		print("ERROR: player_prefab is not assigned!")

func pregenerate_all_rooms():
	# Generate the entire grid deterministically
	var total_range = render_room_distance + 10  # Generate extra for smooth loading
	
	for x in range(-total_range, total_range + 1):
		for z in range(-total_range, total_range + 1):
			var room_key = "%d,%d" % [x, z]
			
			# Determine room type deterministically
			if x == 0 and z == 0:
				room_grid[room_key] = RoomType.START
			else:
				# Use seeded random based on coordinates
				var rand_val = get_deterministic_float(x, z, 0)
				var parity = (x + z) % 2
				var room_type: RoomType
				
				if parity == 0:
					if rand_val < 0.4:
						room_type = RoomType.HALLWAY
					elif rand_val < 0.6:
						room_type = RoomType.REDROOM
					elif rand_val < 0.75:
						room_type = RoomType.BLACKOUT
					elif rand_val < 0.85:
						room_type = RoomType.LOOP
					elif rand_val < 0.95:
						room_type = RoomType.MONITOR
					else:
						room_type = RoomType.DEAD_END
				else:
					if rand_val < 0.1:
						room_type = RoomType.SECRET
					elif rand_val < 0.3:
						room_type = RoomType.BLACKOUT
					elif rand_val < 0.6:
						room_type = RoomType.REDROOM
					else:
						room_type = RoomType.HALLWAY
				
				room_grid[room_key] = room_type
	
	# Generate all doors based on room types
	for x in range(-total_range, total_range + 1):
		for z in range(-total_range, total_range + 1):
			generate_doors_for_room_deterministic(x, z)
	
	# Pre-calculate all tile data for each room
	for x in range(-total_range, total_range + 1):
		for z in range(-total_range, total_range + 1):
			var room_key = "%d,%d" % [x, z]
			if room_grid.has(room_key):
				precalculate_room_data(x, z)
	
	print("All rooms pre-generated!")

func get_deterministic_float(x: int, z: int, offset: int) -> float:
	var hash_val = hash(world_seed + x * 10007 + z * 10009 + offset)
	var current_seed = randi()
	seed(hash_val)
	var result = randf()
	seed(current_seed)
	return result

func get_deterministic_bool(x: int, z: int, offset: int, probability: float) -> bool:
	var hash_val = hash(world_seed + x * 10007 + z * 10009 + offset)
	var current_seed = randi()
	seed(hash_val)
	var result = randf() < probability
	seed(current_seed)
	return result

func generate_doors_for_room_deterministic(room_x: int, room_z: int):
	var room_key = "%d,%d" % [room_x, room_z]
	var room_type = room_grid[room_key]
	
	var directions = ["right", "left", "down", "up"]
	
	for dir in directions:
		var neighbor_x = room_x
		var neighbor_z = room_z
		
		match dir:
			"right":
				neighbor_x += 1
			"left":
				neighbor_x -= 1
			"down":
				neighbor_z += 1
			"up":
				neighbor_z -= 1
		
		var neighbor_key = "%d,%d" % [neighbor_x, neighbor_z]
		
		if room_grid.has(neighbor_key):
			var should_have_door = true
			
			match room_type:
				RoomType.DEAD_END:
					var door_count = 0
					for d in directions:
						var check_key = "%d,%d_%s" % [room_x, room_z, d]
						if door_grid.has(check_key):
							door_count += 1
					if door_count >= 1:
						should_have_door = false
				RoomType.SECRET:
					should_have_door = get_deterministic_bool(room_x, room_z, 100 + room_x * 10 + room_z, 0.25)
				RoomType.MONITOR:
					should_have_door = get_deterministic_bool(room_x, room_z, 200 + room_x * 10 + room_z, 0.7)
				_:
					should_have_door = true
			
			if should_have_door:
				var door_key = "%s_%s" % [room_key, dir]
				door_grid[door_key] = {
					"open": true,
					"room_from": room_key,
					"room_to": neighbor_key,
					"direction": dir
				}

func precalculate_room_data(room_x: int, room_z: int):
	var room_key = "%d,%d" % [room_x, room_z]
	var room_type = room_grid[room_key]
	var room_spacing_x = (room_width + corridor_width) * tile_size
	var room_spacing_z = (room_height + corridor_width) * tile_size
	var room_start_x = room_x * room_spacing_x
	var room_start_z = room_z * room_spacing_z
	
	var room_data = {
		"room_type": room_type,
		"start_x": room_start_x,
		"start_z": room_start_z,
		"walls": [],
		"lights": [],
		"wall_positions": {}  # Store for quick collision checking
	}
	
	# Pre-calculate wall placements
	var wall_probability = 1.0
	match room_type:
		RoomType.BLACKOUT:
			wall_probability = 0.3
		RoomType.DEAD_END:
			wall_probability = 0.8
		RoomType.SECRET:
			wall_probability = 0.2
		_:
			wall_probability = 0.5
	
	# Check walls on all sides
	for x in range(room_width):
		var world_x = room_start_x + (x * tile_size) + (corridor_width * tile_size / 2)
		
		# Bottom wall (up direction)
		var should_place_bottom = true
		if has_door_at_deterministic(room_x, room_z, "up", x, 0):
			should_place_bottom = false
		
		if should_place_bottom and get_deterministic_bool(room_x, room_z, x * 1000, wall_probability):
			var world_z = room_start_z + (corridor_width * tile_size / 2)
			var wall_pos = Vector3(world_x, 0, world_z)
			room_data["walls"].append(wall_pos)
			room_data["wall_positions"]["%d,%d" % [int(world_x / tile_size), int(world_z / tile_size)]] = true
		
		# Top wall (down direction)
		var should_place_top = true
		if has_door_at_deterministic(room_x, room_z, "down", x, room_height - 1):
			should_place_top = false
		
		if should_place_top and get_deterministic_bool(room_x, room_z, x * 1000 + 1, wall_probability):
			var world_z = room_start_z + ((room_height - 1) * tile_size) + (corridor_width * tile_size / 2)
			var wall_pos = Vector3(world_x, 0, world_z)
			room_data["walls"].append(wall_pos)
			room_data["wall_positions"]["%d,%d" % [int(world_x / tile_size), int(world_z / tile_size)]] = true
	
	for z in range(room_height):
		var world_z = room_start_z + (z * tile_size) + (corridor_width * tile_size / 2)
		
		# Left wall
		var should_place_left = true
		if has_door_at_deterministic(room_x, room_z, "left", 0, z):
			should_place_left = false
		
		if should_place_left and get_deterministic_bool(room_x, room_z, z * 1000 + 2, wall_probability):
			var world_x = room_start_x + (corridor_width * tile_size / 2)
			var wall_pos = Vector3(world_x, 0, world_z)
			room_data["walls"].append(wall_pos)
			room_data["wall_positions"]["%d,%d" % [int(world_x / tile_size), int(world_z / tile_size)]] = true
		
		# Right wall
		var should_place_right = true
		if has_door_at_deterministic(room_x, room_z, "right", room_width - 1, z):
			should_place_right = false
		
		if should_place_right and get_deterministic_bool(room_x, room_z, z * 1000 + 3, wall_probability):
			var world_x = room_start_x + ((room_width - 1) * tile_size) + (corridor_width * tile_size / 2)
			var wall_pos = Vector3(world_x, 0, world_z)
			room_data["walls"].append(wall_pos)
			room_data["wall_positions"]["%d,%d" % [int(world_x / tile_size), int(world_z / tile_size)]] = true
	
	# Pre-calculate light placements
	var light_chance = 1.0
	match room_type:
		RoomType.BLACKOUT:
			light_chance = 0.2
		RoomType.SECRET:
			light_chance = 0.3
		RoomType.MONITOR:
			light_chance = 0.6
		RoomType.DEAD_END:
			light_chance = 0.4
		_:
			light_chance = 0.9
	
	for x in range(room_width):
		for z in range(room_height):
			if (x % 3 == 0 and z % 3 == 0) and get_deterministic_bool(room_x, room_z, x * 10000 + z, light_chance):
				var world_x = room_start_x + (x * tile_size) + (corridor_width * tile_size / 2)
				var world_z = room_start_z + (z * tile_size) + (corridor_width * tile_size / 2)
				room_data["lights"].append(Vector3(world_x, ceiling_height, world_z))
	
	pregenerated_rooms[room_key] = room_data

func has_door_at_deterministic(room_x: int, room_z: int, wall_side: String, tile_x: int, tile_z: int) -> bool:
	var door_key = "%d,%d_%s" % [room_x, room_z, wall_side]
	if not door_grid.has(door_key):
		return false
	
	var room_width_half = room_width / 2
	var room_height_half = room_height / 2
	
	match wall_side:
		"right":
			return tile_x == room_width - 1 and abs(tile_z - room_height_half) <= 1
		"left":
			return tile_x == 0 and abs(tile_z - room_height_half) <= 1
		"down":
			return tile_z == room_height - 1 and abs(tile_x - room_width_half) <= 1
		"up":
			return tile_z == 0 and abs(tile_x - room_width_half) <= 1
	
	return false

func is_position_safe(x: float, z: float) -> bool:
	# Check if there's a wall at this position
	var tile_x = int(x / tile_size)
	var tile_z = int(z / tile_size)
	var wall_key = "%d,%d" % [tile_x, tile_z]
	
	# Check all nearby rooms for walls at this position
	for room_key in pregenerated_rooms.keys():
		var room_data = pregenerated_rooms[room_key]
		if room_data["wall_positions"].has(wall_key):
			return false  # Wall found, not safe
	
	# Also check surrounding tiles to make sure player has space
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var check_x = tile_x + dx
			var check_z = tile_z + dz
			var check_key = "%d,%d" % [check_x, check_z]
			for room_key in pregenerated_rooms.keys():
				var room_data = pregenerated_rooms[room_key]
				if room_data["wall_positions"].has(check_key):
					return false  # Too close to a wall
	
	return true

func find_safe_spawn_position() -> Vector3:
	# Calculate the center of the start room (room 0,0)
	# This is where the carpet actually exists
	var room_spacing = (room_width + corridor_width) * tile_size
	var start_center_x = (room_width / 2) * tile_size + (corridor_width * tile_size / 2)
	var start_center_z = (room_height / 2) * tile_size + (corridor_width * tile_size / 2)
	
	var spawn_x = start_center_x
	var spawn_z = start_center_z
	
	print("Start room center position: (", spawn_x, ", ", spawn_z, ")")
	
	# Check if that position is safe (no walls)
	if is_position_safe(spawn_x, spawn_z):
		return Vector3(spawn_x, 1.7, spawn_z)
	
	# If not safe, search outward in a spiral pattern
	print("Center not safe, searching for safe spawn location...")
	
	for radius in range(1, 20):
		for angle in range(0, 360, 45):
			var rad = deg_to_rad(angle)
			var check_x = spawn_x + cos(rad) * radius * tile_size
			var check_z = spawn_z + sin(rad) * radius * tile_size
			
			if is_position_safe(check_x, check_z):
				print("Found safe spawn at: ", check_x, ", ", check_z)
				return Vector3(check_x, 1.7, check_z)
	
	# Fallback - return center of start room
	print("WARNING: Could not find safe spawn, using start room center")
	return Vector3(spawn_x, 1.7, spawn_z)

func spawn_player_safe():
	if player_prefab == null:
		print("ERROR: No player prefab assigned! Player will not spawn.")
		return
	
	var existing_player = get_tree().get_first_node_in_group("player")
	if existing_player:
		existing_player.queue_free()
	
	spawned_player = player_prefab.instantiate()
	spawned_player.add_to_group("player")
	
	# Find a safe spawn position (center of start room)
	var safe_position = find_safe_spawn_position()
	
	# Double-check there's a floor below (carpet)
	var space_state = get_world_3d().direct_space_state
	var floor_check = PhysicsRayQueryParameters3D.create(
		safe_position + Vector3(0, -0.5, 0),  # Just above feet
		safe_position + Vector3(0, -1.0, 0)   # Below feet
	)
	var floor_result = space_state.intersect_ray(floor_check)
	
	if floor_result.is_empty():
		print("WARNING: No floor detected at spawn position! Attempting to find floor...")
		# Try to find the floor by raycasting downward
		var floor_search = PhysicsRayQueryParameters3D.create(
			safe_position,
			safe_position + Vector3(0, -10, 0)
		)
		var found_floor = space_state.intersect_ray(floor_search)
		if found_floor:
			safe_position.y = found_floor.position.y + 1.7
			print("Adjusted spawn height to: ", safe_position.y)
	
	spawned_player.global_position = safe_position
	
	print("Player spawned safely at: ", safe_position)
	
	add_child(spawned_player)
	
	# Ensure camera is active
	if spawned_player.has_node("Head/Camera3D"):
		var camera = spawned_player.get_node("Head/Camera3D")
		camera.current = true

func update_biome_label():
	if player_ref == null or biome == null:
		return
	
	var current_room_x = int(player_ref.global_position.x / ((room_width + corridor_width) * tile_size))
	var current_room_z = int(player_ref.global_position.z / ((room_height + corridor_width) * tile_size))
	var room_key = "%d,%d" % [current_room_x, current_room_z]
	
	if room_grid.has(room_key):
		var room_type = room_grid[room_key]
		biome.text = room_colors[room_type]
	else:
		biome.text = "???"

func find_player():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player_ref = players[0]

func update_tiles():
	if player_ref == null:
		return
	
	var center_room_x = int(player_ref.global_position.x / ((room_width + corridor_width) * tile_size))
	var center_room_z = int(player_ref.global_position.z / ((room_height + corridor_width) * tile_size))
	
	# Clear far tiles
	var to_remove = []
	for key in tiles.keys():
		var coords = key.split(",")
		var tile_x = int(coords[0])
		var tile_z = int(coords[1])
		
		var room_x = int(tile_x / (room_width + corridor_width))
		var room_z = int(tile_z / (room_height + corridor_width))
		
		if abs(room_x - center_room_x) > render_room_distance or abs(room_z - center_room_z) > render_room_distance:
			to_remove.append(key)
	
	for key in to_remove:
		if tiles.has(key) and is_instance_valid(tiles[key]):
			tiles[key].queue_free()
			tiles.erase(key)
		if ceilings.has(key) and is_instance_valid(ceilings[key]):
			ceilings[key].queue_free()
			ceilings.erase(key)
		if lights.has(key) and is_instance_valid(lights[key]):
			lights[key].queue_free()
			lights.erase(key)
		if walls.has(key) and is_instance_valid(walls[key]):
			walls[key].queue_free()
			walls.erase(key)
	
	# Generate new tiles from pre-calculated data
	for room_x in range(center_room_x - render_room_distance, center_room_x + render_room_distance + 1):
		for room_z in range(center_room_z - render_room_distance, center_room_z + render_room_distance + 1):
			var room_key = "%d,%d" % [room_x, room_z]
			if pregenerated_rooms.has(room_key):
				generate_room_from_precalculated(room_key)

func generate_room_from_precalculated(room_key: String):
	var room_data = pregenerated_rooms[room_key]
	var room_type = room_data["room_type"]
	var room_start_x = room_data["start_x"]
	var room_start_z = room_data["start_z"]
	
	# Generate floor and ceiling tiles for the entire room
	for x in range(room_width):
		for z in range(room_height):
			var world_x = room_start_x + (x * tile_size) + (corridor_width * tile_size / 2)
			var world_z = room_start_z + (z * tile_size) + (corridor_width * tile_size / 2)
			var tile_key = "%d,%d" % [int(world_x / tile_size), int(world_z / tile_size)]
			
			if not tiles.has(tile_key):
				var carpet = carpet_prefab.instantiate()
				carpet.position = Vector3(world_x, 0, world_z)
				add_child(carpet)
				tiles[tile_key] = carpet
			
			if not ceilings.has(tile_key):
				var ceiling = ceiling_prefab.instantiate()
				ceiling.position = Vector3(world_x, ceiling_height, world_z)
				add_child(ceiling)
				ceilings[tile_key] = ceiling
	
	# Generate pre-calculated walls
	for wall_pos in room_data["walls"]:
		var wall_key = "%d,%d" % [int(wall_pos.x / tile_size), int(wall_pos.z / tile_size)]
		if not walls.has(wall_key):
			var wall = wall_prefab.instantiate()
			wall.position = wall_pos
			add_child(wall)
			walls[wall_key] = wall
	
	# Generate pre-calculated lights
	for light_pos in room_data["lights"]:
		var light_key = "%d,%d" % [int(light_pos.x / tile_size), int(light_pos.z / tile_size)]
		if not lights.has(light_key):
			var light_prefab = room_light_prefabs.get(room_type, yellow_halls_light)
			var light = light_prefab.instantiate()
			light.position = light_pos
			add_child(light)
			lights[light_key] = light

func get_spawn_point() -> Vector3:
	# Return the center of the start room
	var start_center_x = (room_width / 2) * tile_size + (corridor_width * tile_size / 2)
	var start_center_z = (room_height / 2) * tile_size + (corridor_width * tile_size / 2)
	return Vector3(start_center_x, 1.7, start_center_z)

func get_player() -> CharacterBody3D:
	return spawned_player

func get_world_seed() -> int:
	return world_seed
