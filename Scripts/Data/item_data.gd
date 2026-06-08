extends Resource
class_name ItemData

enum ItemType {
	NONE,
	AXE,
	CONSUMABLE
}

@export var ItemName : String
@export_multiline var Description : String

@export var Icon : Texture2D
@export var ItemModelPrefab : PackedScene

@export var SanityAmount : float = 0
@export var HealthAmount : float = 0
@export var ToxinAmount : float = 0
@export var HungerAmount : float = 0
@export var ThirstAmount : float = 0

@export var Stackable : bool = true
@export var MaxStack : int = 99

@export var Type : ItemType = ItemType.NONE
