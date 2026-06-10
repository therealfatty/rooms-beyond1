extends StaticBody3D
class_name BreakableBlock

@export var BlockHighlightMesh : MeshInstance3D
@export var Health : int = 3

func GainFocus():
	if BlockHighlightMesh:
		BlockHighlightMesh.visible = true

func LoseFocus():
	if BlockHighlightMesh:
		BlockHighlightMesh.visible = false

func Damage(amount : int):
	Health -= amount

	print("Block health:", Health)

	if Health <= 0:
		queue_free()
