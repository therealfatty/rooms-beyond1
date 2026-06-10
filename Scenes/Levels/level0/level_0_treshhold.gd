extends Node3D

const PLAYER = preload("res://Scenes/Player/player.tscn")

@export var StartRoom : PackedScene
@export var RoomScenes : Array[PackedScene]

const ROOM_COUNT := 20

var player_instance

const ROOM_RENDER_DISTANCE := 1
var spawned_rooms : Array[Room] = []
var occupied_cells = {}

func _ready():

	var start_room : Room = StartRoom.instantiate()

	add_child(start_room)

	start_room.GridPosition = Vector2i.ZERO

	occupied_cells[Vector2i.ZERO] = true

	spawned_rooms.append(start_room)

	for i in range(ROOM_COUNT):
		SpawnNextRoom()

	await get_tree().process_frame

	SpawnPlayer()

func _process(_delta):

	if player_instance == null:
		return

	UpdateRoomVisibility()

func SpawnNextRoom():

	var previous_room = spawned_rooms.back()

	var available_exits = previous_room.GetUnusedExits()

	if available_exits.is_empty():
		return

	var exit_direction = available_exits.pick_random()

	var directions = {
		"North": Vector2i(0, -1),
		"South": Vector2i(0, 1),
		"East": Vector2i(1, 0),
		"West": Vector2i(-1, 0)
	}

	var opposite = {
		"North":"South",
		"South":"North",
		"East":"West",
		"West":"East"
	}

	var target_cell = (
		previous_room.GridPosition
		+ directions[exit_direction]
	)

	if occupied_cells.has(target_cell):
		return

	var new_room : Room = RoomScenes.pick_random().instantiate()

	add_child(new_room)

	var exit_marker = previous_room.GetMarker(exit_direction)

	var entrance_marker = new_room.GetMarker(
		opposite[exit_direction]
	)

	new_room.global_position = (
		exit_marker.global_position
		- entrance_marker.position
	)

	new_room.GridPosition = target_cell

	occupied_cells[target_cell] = true

	previous_room.UsedExits.append(exit_direction)

	new_room.UsedExits.append(
		opposite[exit_direction]
	)

	spawned_rooms.append(new_room)

func GetCurrentRoom() -> Room:

	var closest_room : Room = null
	var closest_distance := INF

	for room in spawned_rooms:

		var distance = player_instance.global_position.distance_to(
			room.global_position
		)

		if distance < closest_distance:

			closest_distance = distance
			closest_room = room

	return closest_room

func SpawnPlayer():

	player_instance = PLAYER.instantiate()

	add_child(player_instance)

	player_instance.global_position = Vector3.ZERO

func UpdateRoomVisibility():

	var current_room : Room = GetCurrentRoom()

	if current_room == null:
		return

	for room in spawned_rooms:

		var dx = abs(
			room.GridPosition.x
			- current_room.GridPosition.x
		)

		var dy = abs(
			room.GridPosition.y
			- current_room.GridPosition.y
		)

		var should_show = (
			dx <= ROOM_RENDER_DISTANCE
			and dy <= ROOM_RENDER_DISTANCE
		)

		room.visible = should_show
