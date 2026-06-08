extends Control
class_name InventorySlot

signal OnItemEquiped(SlotID)
signal OnItemDropped(fromSlotID, toSlotID, amount)
signal OnItemUsed(SlotID)
signal OnItemHovered(SlotID)
signal OnItemUnhovered

@export var EquippedHighlight : Panel
@export var IconSlot : TextureRect
@export var stack : Label

var InventorySlotID : int = -1
var SlotFilled : bool = false

var SlotData : ItemData
var StackCount : int = 0

func _gui_input(event: InputEvent) -> void:

	if event is InputEventMouseButton:

		if event.button_index == MOUSE_BUTTON_LEFT and event.double_click:
			OnItemEquiped.emit(InventorySlotID)

		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			OnItemUsed.emit(InventorySlotID)

func FillSlot(data : ItemData, equipped : bool, amount : int = 1):
	SlotData = data
	EquippedHighlight.visible = equipped

	if SlotData != null:
		SlotFilled = true
		StackCount = amount

		IconSlot.texture = data.Icon

		if StackCount > 1:
			stack.text = str(StackCount)
		else:
			stack.text = ""
	else:
		SlotFilled = false
		StackCount = 0

		IconSlot.texture = null
		stack.text = ""

func _get_drag_data(_at_position: Vector2) -> Variant:
	if SlotFilled:
		var preview : TextureRect = TextureRect.new()
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.size = IconSlot.size
		preview.pivot_offset = IconSlot.size / 2.0
		preview.rotation = 2.0
		preview.texture = IconSlot.texture
		set_drag_preview(preview)

		var amount := 1
		if Input.is_key_pressed(KEY_SHIFT):
			amount = StackCount

		return {
			"Type": "Item",
			"ID": InventorySlotID,
			"Amount": amount
		}

	return false

func _on_mouse_entered() -> void:
	OnItemHovered.emit(InventorySlotID)

func _on_mouse_exited() -> void:
	OnItemUnhovered.emit()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return typeof(data) == TYPE_DICTIONARY and data["Type"] == "Item"
	

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	OnItemDropped.emit(
		data["ID"],
		InventorySlotID,
		data["Amount"]
	)
