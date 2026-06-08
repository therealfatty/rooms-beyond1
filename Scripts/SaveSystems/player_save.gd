extends Resource
class_name PlayerSave

@export var PlayerName : String = "New Player"

@export var Health : float = 100
@export var Hunger : float = 100
@export var Thirst : float = 100
@export var Sanity : float = 100

@export var Position : Vector3

@export var InventoryItems : Array[String] = []
@export var InventoryStacks : Array[int] = []
@export var EquippedSlot : int = -1
