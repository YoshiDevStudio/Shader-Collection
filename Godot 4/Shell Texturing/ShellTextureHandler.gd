extends Node3D

@export var shellShader : ShaderMaterial
@export var shellScene : PackedScene
@export var shellMesh : Mesh

@export var shellSpacing : float = 0.01
@export var shellCount : int = 1

@export var shellColor : Color;
@export var density : float = 200;
@export var colorAttenuation : float = 0.5;
@export var thickness : float = 2

@export var curvature : float = 2;
@export var displacementStrength : float = 0;
@export var shellDirection : Vector3

@export var noiseBias : float = 0.1;
var prevShellCount : int
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	processShellCount(shellCount, 0)
	prevShellCount = shellCount


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_accept"):
		processShellCount(shellCount, prevShellCount)
		prevShellCount = shellCount

func processShellCount(newCount, oldCount):
	
	if newCount > oldCount:
		var newShellsToBeAdded = newCount - oldCount
		for i in range(0, newShellsToBeAdded):
			var shell = shellScene.instantiate()
			shell.mesh = shellMesh;
			add_child(shell)
		#create more shells
		print("creating shells")
	elif newCount < oldCount:
		#destroy shells
		var amountOfShellsToDestroy = oldCount - newCount
		for i in range(0, amountOfShellsToDestroy):
			var index : int = get_child_count() - i - 1
			get_children()[index].queue_free()
		#space shells
		print("deleting shells")
	var i : int = 0
	for child in get_children():
		i += 1
		var shader = ShaderMaterial.new()
		shader.shader = load("res://Scenes/Shell Texturing/ShellTexture.gdshader")
		shader.set_shader_parameter("shellColor", shellColor)
		shader.set_shader_parameter("density", density)
		shader.set_shader_parameter("colorAttenuation", colorAttenuation)
		shader.set_shader_parameter("thickness", thickness)
		
		shader.set_shader_parameter("curvature", curvature)
		shader.set_shader_parameter("displacementStrength", displacementStrength)
		shader.set_shader_parameter("shellDirection", shellDirection)
		
		shader.set_shader_parameter("noiseBias", noiseBias)
		
		shader.set_shader_parameter("planeHeight", i * shellSpacing)
		shader.set_shader_parameter("shellCount", shellCount)
		shader.set_shader_parameter("shellIndex", i)
		
		child.set_surface_override_material(0, shader)
