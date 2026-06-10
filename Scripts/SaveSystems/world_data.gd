extends Resource
class_name WorldData

# World info
@export var world_seed: int = 0
@export var world_name: String = "Level 0"
@export var save_date: String = ""

# Biome regions
@export var biome_regions: Array = []  # Stores region data

# Formations
@export var formations: Dictionary = {}  # Stores formation data

# Player data (separate from player save)
@export var player_position: Vector3 = Vector3.ZERO
@export var player_rotation: Vector3 = Vector3.ZERO

# World settings used at generation time
@export var saved_biome_size: int = 80
@export var saved_biome_size_variation: int = 40
@export var saved_wall_density: float = 0.35
@export var saved_pillar_room_chance: float = 0.12
@export var saved_pitfall_room_chance: float = 0.08

func _init():
	save_date = Time.get_datetime_string_from_system()
