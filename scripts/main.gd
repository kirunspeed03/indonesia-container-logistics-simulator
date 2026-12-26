extends Node3D

var truck: Node3D
var speed := 0.0
var steering := 0.0
var job_step := 0
var job_label: Label
var speed_label: Label
const MAX_SPEED := 18.0

func _ready() -> void:
	_build_world()
	_build_ui()
	_update_job()

func _build_world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -25, 0)
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(180, 180)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.34, 0.25)
	ground.material_override = mat
	add_child(ground)
	for x in range(-3, 4):
		for z in range(-3, 4):
			var box := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(8, 0.2, 8)
			box.mesh = mesh
			box.position = Vector3(x * 10, 0.1, z * 10)
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color(0.38, 0.40, 0.42)
			box.material_override = bm
			add_child(box)
	truck = Node3D.new()
	add_child(truck)
	_make_box(truck, Vector3(2.2, 1.1, 3.2), Vector3(0, 1.1, 0), Color(0.82, 0.12, 0.08))
	_make_box(truck, Vector3(2.0, 1.4, 1.5), Vector3(0, 2.1, 0.5), Color(0.88, 0.88, 0.84))
	_make_box(truck, Vector3(2.4, 0.6, 7.5), Vector3(0, 1.0, -6.0), Color(0.16, 0.18, 0.2))
	_make_box(truck, Vector3(2.35, 2.5, 6.0), Vector3(0, 2.5, -6.0), Color(0.08, 0.28, 0.58))
	var cam := Camera3D.new()
	cam.position = Vector3(0, 7, 13)
	cam.rotation_degrees = Vector3(-18, 0, 0)
	truck.add_child(cam)
	cam.current = true
	for i in range(8):
		var c := Node3D.new()
		add_child(c)
		_make_box(c, Vector3(6, 2.6, 2.5), Vector3(0, 1.3, 0), [Color(0.75,0.2,0.1),Color(0.1,0.35,0.7),Color(0.8,0.65,0.1)][i%3])
		c.position = Vector3(-28 + (i%4)*18, 0, -24 - int(i/4)*14)

func _make_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = pos
	var s := StandardMaterial3D.new()
	s.albedo_color = color
	m.material_override = s
	parent.add_child(m)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 16)
	panel.custom_minimum_size = Vector2(290, 86)
	layer.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	job_label = Label.new()
	col.add_child(job_label)
	speed_label = Label.new()
	col.add_child(speed_label)
	var controls := HBoxContainer.new()
	controls.anchor_top = 1
	controls.anchor_bottom = 1
	controls.offset_top = -90
	controls.offset_bottom = -20
	controls.offset_left = 12
	controls.offset_right = -12
	layer.add_child(controls)
	_add_button(controls, "KIRI", "left")
	_add_button(controls, "REM", "brake")
	_add_button(controls, "GAS", "gas")
	_add_button(controls, "KANAN", "right")
	_add_button(controls, "AKSI", "action")

func _add_button(parent: HBoxContainer, title: String, action: String) -> void:
	var b := Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(70, 64)
	b.pressed.connect(func(): _button_action(action))
	parent.add_child(b)

func _button_action(action: String) -> void:
	match action:
		"left": steering = -1.0
		"right": steering = 1.0
		"gas": speed = minf(speed + 2.0, MAX_SPEED)
		"brake": speed = maxf(speed - 4.0, 0.0)
		"action":
			job_step = (job_step + 1) % 4
			_update_job()
	if action == "left" or action == "right":
		await get_tree().create_timer(0.25).timeout
		steering = 0.0

func _update_job() -> void:
	var steps := ["JOB: Kantor - ambil SPK", "JOB: Cari kontainer di yard", "JOB: Antar ke gudang", "JOB: Selesai - tekan AKSI untuk job baru"]
	job_label.text = steps[job_step]

func _process(delta: float) -> void:
	if truck:
		truck.position.z -= speed * delta
		truck.rotation.y = lerpf(truck.rotation.y, steering * 0.22, delta * 3.0)
		speed = move_toward(speed, 0.0, delta * 0.5)
	if speed_label:
		speed_label.text = "Kecepatan: %d km/jam" % int(speed * 5.0)
