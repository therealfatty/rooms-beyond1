extends AudioStreamPlayer3D

var player_ref: Node3D = null
var is_playing_state: bool = false

func _ready():
	# Find player
	await get_tree().process_frame
	find_player()
	
	# Setup audio
	max_distance = 10.0  # Max distance to hear sound
	volume_db = -15.0    # Adjust as needed
	
	# Start playing initially
	play()
	is_playing_state = true

func _process(_delta):
	if player_ref == null:
		find_player()
		return
	
	# Calculate distance to player
	var distance = global_position.distance_to(player_ref.global_position)
	
	# Stop playing if too far
	if distance > max_distance + 5.0:
		if is_playing_state:
			stop()
			is_playing_state = false
	else:
		if not is_playing_state:
			play()
			is_playing_state = true

func find_player():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		player_ref = players[0]

func set_volume_by_distance(distance: float):
	# Optional: fade volume based on distance
	var volume = -10.0 - (distance / max_distance) * 20.0
	volume_db = clamp(volume, -30.0, -5.0)
