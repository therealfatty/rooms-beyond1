extends Node3D
class_name Room

@export var RoomID : int

@onready var NorthMarker = $NorthMarker
@onready var SouthMarker = $SouthMarker
@onready var EastMarker = $EastMarker
@onready var WestMarker = $WestMarker

var UsedExits := []

var GridPosition : Vector2i

func GetUnusedExits():

	var exits = []

	if !UsedExits.has("North"):
		exits.append("North")

	if !UsedExits.has("South"):
		exits.append("South")

	if !UsedExits.has("East"):
		exits.append("East")

	if !UsedExits.has("West"):
		exits.append("West")

	return exits

func GetMarker(direction:String):

	match direction:
		"North":
			return NorthMarker
		"South":
			return SouthMarker
		"East":
			return EastMarker
		"West":
			return WestMarker

	return null
