extends StaticBody3D
class_name BreakableBlock

@export var ItemHighlightMesh : MeshInstance3D
@export var Health : int = 3

func GainFocus():
	ItemHighlightMesh.visible = true

func LoseFocus():
	ItemHighlightMesh.visible = false

func Damage(amount : int):
	Health -= amount

	print("Block health:", Health)

	if Health <= 0:
		queue_free()
