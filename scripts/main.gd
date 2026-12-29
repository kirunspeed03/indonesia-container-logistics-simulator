extends Node3D

# Indonesia Container Logistics Simulator - playable vertical slice
# Procedural 3D assets are used so the project remains offline and self-contained.

const MAX_FORWARD_SPEED := 25.0
const MAX_REVERSE_SPEED := 7.0
const ACCELERATION := 8.5
const BRAKING := 17.0
const ROLLING_DRAG := 1.8

var truck: Node3D
var trailer: Node3D
var trailer_pivot: Node3D
var camera: Camera3D
var speed := 0.0
var steer_input := 0.0
var throttle_input := 0.0
var brake_input := 0.0
var camera_far := true
var mission_step := 0
var cargo_loaded := false
var money := 125750000
var fuel := 78.0
var job_label: Label
var speed_label: Label
var gear_label: Label
var money_label: Label
var fuel_label: Label
var destination_label: Label
var hint_label: Label
var minimap_dot: ColorRect
var minimap_goal_dot: ColorRect
var action_button: Button
var horn_label: Label
var world_markers: Array[Vector3] = []
var wheel_nodes: Array[MeshInstance3D] = []
var container_node: Node3D
var mission_names := [
	"Terima SPK di Garasi Giovindo",
	"Menuju Container Yard Pelindo",
	"Antar kontainer ke Gudang CPB",
	"Pekerjaan selesai"
]

func _ready() -> void:
	_build_environment()
	_build_vehicle()
	_build_camera()
	_build_hud()
	_update_hud()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _process(delta: float) -> void:
	_drive_vehicle(delta)
	_update_camera(delta)
	_animate_wheels(delta)
	_animate_trailer_articulation(delta)
	_update_hud()

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.12, 0.42, 0.78)
	sky_mat.sky_horizon_color = Color(0.62, 0.79, 0.91)
	sky_mat.ground_bottom_color = Color(0.18, 0.22, 0.20)
	sky_mat.ground_horizon_color = Color(0.55, 0.62, 0.58)
	env.sky.sky_material = sky_mat
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.78, 0.86)
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.66, 0.75, 0.80)
	env.fog_density = 0.0009
	env.fog_sun_scatter = 0.12
	world_env.environment = env
	add_child(world_env)
	# Keep a simple fallback clear color if the mobile device cannot render the procedural sky.
	RenderingServer.set_default_clear_color(Color(0.42, 0.68, 0.82, 1.0))

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.08
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 110.0
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.2
	add_child(sun)

	var ground := _add_box(self, Vector3(260, 0.3, 260), Vector3(0, -0.25, -45), Color(0.34, 0.37, 0.38))
	ground.material_override = _make_concrete_material()
	var road_surface := _add_box(self, Vector3(18, 0.16, 190), Vector3(0, 0.0, -45), Color(0.20, 0.21, 0.22))
	road_surface.material_override = _make_asphalt_material()
	# Road shoulders and lane markings
	_add_box(self, Vector3(0.22, 0.025, 185), Vector3(-8.2, 0.10, -45), Color(0.92, 0.88, 0.72))
	_add_box(self, Vector3(0.22, 0.025, 185), Vector3(8.2, 0.10, -45), Color(0.92, 0.88, 0.72))
	for z in range(-135, 50, 10):
		_add_box(self, Vector3(0.16, 0.03, 4.5), Vector3(0, 0.11, float(z)), Color(0.95, 0.91, 0.72))

	_build_office()
	_build_port_yard()
	_build_warehouse()
	_build_roadside()

	# Port concrete expansion joints, drainage channels, worn tyre paths and loading-bay safety zones.
	for x in [-31.0, -20.0, -9.0, 9.0, 20.0, 31.0]:
		_add_box(self, Vector3(0.045, 0.018, 50.0), Vector3(x, 0.085, -48), Color(0.24, 0.27, 0.28))
	for z in [-92.0, -82.0, -42.0, -32.0]:
		_add_box(self, Vector3(70.0, 0.018, 0.045), Vector3(0, 0.085, z), Color(0.25, 0.28, 0.29))
	for x in [-16.0, 16.0]:
		_add_box(self, Vector3(0.18, 0.035, 44.0), Vector3(x, 0.12, -48), Color(0.92, 0.68, 0.12))
		for z in range(-66, -28, 4):
			_add_box(self, Vector3(0.34, 0.04, 1.7), Vector3(x, 0.14, float(z)), Color(0.94, 0.76, 0.18))
	# Drain grates near quay edge and warehouse approach.
	for z in [-86.0, -58.0, -36.0]:
		_add_box(self, Vector3(0.8, 0.025, 4.0), Vector3(30.0, 0.12, z), Color(0.16, 0.18, 0.19))
		for grate in range(8):
			_add_box(self, Vector3(0.84, 0.03, 0.045), Vector3(30.0, 0.145, z - 1.7 + float(grate) * 0.48), Color(0.48, 0.50, 0.50))

func _build_office() -> void:
	_add_box(self, Vector3(17, 4.8, 9), Vector3(-13, 2.4, 19), Color(0.83, 0.84, 0.82))
	_add_box(self, Vector3(17.4, 0.35, 9.4), Vector3(-13, 4.95, 19), Color(0.10, 0.19, 0.30))
	_add_box(self, Vector3(7.5, 2.1, 0.18), Vector3(-13, 3.1, 14.38), Color(0.07, 0.27, 0.48))
	_add_label(self, "GIOVINDO BERKAT ABADI", Vector3(-13, 4.0, 14.2), 0.55, Color.WHITE)
	_add_label(self, "EMKL  |  JASA ANGKUTAN PETI KEMAS", Vector3(-13, 3.35, 14.18), 0.25, Color(0.95, 0.82, 0.40))
	_add_box(self, Vector3(22, 0.12, 14), Vector3(-13, 0.05, 29), Color(0.30, 0.31, 0.31))
	_add_label(self, "GARASI & KANTOR OPERASIONAL", Vector3(-13, 0.3, 35), 0.45, Color(1.0, 0.83, 0.22))
	world_markers.append(Vector3(0, 0, 20))

func _build_port_yard() -> void:
	_add_box(self, Vector3(76, 0.14, 52), Vector3(0, 0.0, -48), Color(0.34, 0.36, 0.37))
	# Quay edge, painted safety lines and harbor water
	var sea_surface := _add_box(self, Vector3(30, 0.22, 42), Vector3(48, -0.10, -72), Color(0.035, 0.27, 0.39))
	sea_surface.material_override = _make_water_material()
	# Quay furniture, rubber fenders and mooring bollards
	for z in [-88.0, -76.0, -64.0, -52.0]:
		_add_box(self, Vector3(0.75, 0.65, 0.75), Vector3(33.8, 0.35, z), Color(0.18, 0.20, 0.21))
		_add_box(self, Vector3(0.95, 0.18, 0.95), Vector3(33.8, 0.72, z), Color(0.78, 0.68, 0.43))
		_add_box(self, Vector3(0.32, 1.15, 0.32), Vector3(34.8, 0.65, z), Color(0.12, 0.14, 0.16))
	# Painted quay edge reflectors
	for z in range(-90, -48, 4):
		_add_box(self, Vector3(0.16, 0.22, 0.65), Vector3(37.5, 0.25, float(z)), Color(1.0, 0.72, 0.12))
	_add_box(self, Vector3(0.45, 0.08, 52), Vector3(37.8, 0.16, -48), Color(0.95, 0.72, 0.12))
	_add_box(self, Vector3(0.45, 0.08, 52), Vector3(4.5, 0.16, -48), Color(0.95, 0.72, 0.12))
	for z in range(-68, -25, 6):
		_add_box(self, Vector3(0.16, 0.035, 1.8), Vector3(-7.5, 0.12, float(z)), Color(0.92, 0.88, 0.72))
	# Stacked shipping containers along both sides of the yard
	var colors := [Color(0.035, 0.18, 0.42), Color(0.68, 0.25, 0.07), Color(0.10, 0.36, 0.32)]
	for i in range(6):
		var x := -27.0 + float(i % 3) * 5.0
		var z := -65.0 + float(i / 3) * 9.0
		_make_container(self, Vector3(x, 0.0, z), colors[i % colors.size()], "MERATUS")
	for i in range(4):
		var x := 20.0 + float(i % 2) * 5.0
		var z := -63.0 + float(i / 2) * 10.0
		_make_container(self, Vector3(x, 0.0, z), colors[(i + 1) % colors.size()], "MAERSK" if i % 2 == 0 else "ONE")
	_build_rtg(Vector3(4, 0, -50))
	_build_reach_stacker(Vector3(-18, 0, -43))
	_build_port_gate(Vector3(0, 0, -20))
	_build_yard_lights()
	_build_ship(Vector3(45, 0, -75))
	_add_box(self, Vector3(5.5, 0.12, 5.5), Vector3(0, 0.14, -47), Color(0.12, 0.50, 0.20))
	_add_label(self, "AREA PENGAMBILAN KONTAINER", Vector3(0, 0.5, -42), 0.55, Color.WHITE)
	# Terminal identity and operational wayfinding signs.
	_add_box(self, Vector3(18.0, 3.4, 0.32), Vector3(0, 7.4, -20.8), Color(0.035, 0.16, 0.29))
	_add_label(self, "PELINDO", Vector3(0, 8.15, -20.55), 0.95, Color.WHITE)
	_add_label(self, "TERMINAL PETI KEMAS SEMARANG", Vector3(0, 7.05, -20.52), 0.38, Color(1.0, 0.82, 0.24))
	_add_label(self, "CONTAINER YARD  |  AREA PENUMPUKAN", Vector3(-18, 0.65, -40), 0.38, Color(1.0, 0.88, 0.48))
	_add_label(self, "JALUR TRUK  |  TRUCK LANE", Vector3(12, 0.45, -30), 0.32, Color.WHITE)
	_add_label(self, "AREA OPERASIONAL RTG", Vector3(8, 12.9, -49.0), 0.34, Color(1.0, 0.86, 0.35))
	# Numbered container blocks and truck wayfinding signs across the yard.
	_add_box(self, Vector3(8.0, 2.4, 0.22), Vector3(-22.0, 3.8, -54.0), Color(0.035, 0.16, 0.29))
	_add_label(self, "BLOK M  |  MERATUS", Vector3(-22.0, 4.35, -53.82), 0.34, Color.WHITE)
	_add_box(self, Vector3(8.0, 2.4, 0.22), Vector3(22.0, 3.8, -54.0), Color(0.035, 0.16, 0.29))
	_add_label(self, "BLOK A  |  MAERSK / ONE", Vector3(22.0, 4.35, -53.82), 0.30, Color.WHITE)
	_add_label(self, "IN GATE  ->", Vector3(-8.5, 0.55, -24.0), 0.34, Color(1.0, 0.88, 0.42))
	_add_label(self, "<- OUT GATE", Vector3(8.5, 0.55, -24.0), 0.34, Color(1.0, 0.88, 0.42))
	_add_label(self, "BATAS KECEPATAN 20 KM/JAM", Vector3(-29.0, 2.1, -36.0), 0.28, Color(1.0, 0.72, 0.18))
	_add_label(self, "AREA STACKING KONTAINER  |  HATI-HATI ALAT BERAT", Vector3(0.0, 0.55, -91.0), 0.28, Color.WHITE)
	world_markers.append(Vector3(0, 0, -47))

func _build_warehouse() -> void:
	_add_box(self, Vector3(30, 0.18, 22), Vector3(0, 0.0, -116), Color(0.36, 0.37, 0.38))
	_add_box(self, Vector3(24, 7.5, 14), Vector3(0, 3.8, -128), Color(0.69, 0.70, 0.68))
	_add_box(self, Vector3(25, 0.5, 15), Vector3(0, 7.7, -128), Color(0.12, 0.18, 0.23))
	# Corrugated warehouse roof, ridge cap and translucent clerestory strip.
	for x_roof in range(-12, 13):
		_add_box(self, Vector3(0.055, 0.075, 14.8), Vector3(float(x_roof), 8.0, -128), Color(0.19, 0.25, 0.29))
	_add_box(self, Vector3(0.34, 0.16, 15.2), Vector3(0, 8.08, -128), Color(0.28, 0.34, 0.37))
	_add_box(self, Vector3(17.0, 0.42, 0.12), Vector3(0, 7.25, -120.72), Color(0.16, 0.24, 0.29))
	for x_window in [-9.0, -4.5, 4.5, 9.0]:
		_add_box(self, Vector3(2.4, 0.82, 0.08), Vector3(x_window, 6.65, -120.70), Color(0.10, 0.22, 0.30))
		_add_box(self, Vector3(2.22, 0.64, 0.035), Vector3(x_window, 6.65, -120.64), Color(0.30, 0.52, 0.61))
		_add_box(self, Vector3(0.06, 0.78, 0.045), Vector3(x_window, 6.65, -120.60), Color(0.72, 0.76, 0.75))
	_add_box(self, Vector3(9, 5.2, 0.2), Vector3(0, 2.8, -120.85), Color(0.16, 0.20, 0.23))
	_add_box(self, Vector3(10, 0.3, 0.25), Vector3(0, 5.55, -120.7), Color(0.83, 0.47, 0.12))
	# Dedicated high-level company signboard, separated from the dock shutters.
	_add_box(self, Vector3(15.8, 1.02, 0.20), Vector3(0, 7.02, -120.48), Color(0.035, 0.12, 0.20))
	_add_box(self, Vector3(15.8, 0.07, 0.24), Vector3(0, 7.56, -120.42), Color(0.92, 0.67, 0.16))
	_add_label(self, "PT CIPTA PADANG BERLIAN", Vector3(0, 7.20, -120.32), 0.36, Color.WHITE)
	_add_label(self, "GUDANG PENERIMAAN KONTAINER", Vector3(0, 6.84, -120.32), 0.19, Color(1.0, 0.83, 0.30))
	_add_label(self, "GUDANG PENERIMAAN & BONGKAR", Vector3(0, 1.0, -120.35), 0.30, Color(1.0, 0.85, 0.35))
	# Warehouse steel roof trusses and side columns
	for x in [-11.0, -5.5, 5.5, 11.0]:
		_add_box(self, Vector3(0.28, 7.5, 0.28), Vector3(x, 3.8, -128), Color(0.22, 0.25, 0.27))
	# Three recessed loading bays, dock bumpers, roller shutters and safety frames.
	for x in [-7.0, 0.0, 7.0]:
		_add_box(self, Vector3(5.4, 4.5, 0.18), Vector3(x, 2.85, -120.78), Color(0.12, 0.16, 0.19))
		_add_box(self, Vector3(4.9, 4.0, 0.10), Vector3(x, 2.82, -120.64), Color(0.42, 0.47, 0.49))
		for y in range(1, 5):
			_add_box(self, Vector3(4.8, 0.045, 0.045), Vector3(x, 0.95 + float(y) * 0.78, -120.55), Color(0.24, 0.28, 0.30))
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(0.22, 4.7, 0.24), Vector3(x + side * 2.75, 2.9, -120.55), Color(0.92, 0.66, 0.12))
			_add_box(self, Vector3(0.48, 0.72, 0.38), Vector3(x + side * 2.8, 0.52, -120.25), Color(0.18, 0.20, 0.21))
		_add_box(self, Vector3(5.8, 0.22, 0.34), Vector3(x, 5.18, -120.42), Color(0.86, 0.56, 0.12))
		_add_box(self, Vector3(5.4, 0.12, 0.12), Vector3(x, 5.55, -120.38), Color(0.20, 0.23, 0.25))
	# Individual dock identifiers, wheel guides and high-visibility safety bollards.
	for dock_index in range(3):
		var dock_x := -7.0 + float(dock_index) * 7.0
		_add_box(self, Vector3(1.55, 0.78, 0.16), Vector3(dock_x, 5.85, -120.18), Color(0.035, 0.16, 0.29))
		_add_label(self, "DOCK 0" + str(dock_index + 1), Vector3(dock_x, 5.72, -120.05), 0.22, Color.WHITE)
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(0.18, 0.42, 0.20), Vector3(dock_x + side * 3.05, 0.30, -117.0), Color(0.94, 0.66, 0.10))
			_add_box(self, Vector3(0.22, 0.08, 0.22), Vector3(dock_x + side * 3.05, 0.54, -117.0), Color(0.18, 0.20, 0.21))
		_add_box(self, Vector3(0.28, 0.18, 3.4), Vector3(dock_x - 2.65, 0.18, -115.5), Color(0.90, 0.78, 0.24))
		_add_box(self, Vector3(0.28, 0.18, 3.4), Vector3(dock_x + 2.65, 0.18, -115.5), Color(0.90, 0.78, 0.24))
	# Clearly marked truck stop line and pedestrian crossing in front of receiving docks.
	_add_box(self, Vector3(25.0, 0.035, 0.18), Vector3(0, 0.13, -111.2), Color(0.96, 0.83, 0.18))
	for stripe_x in [-8.0, -6.0, -4.0, -2.0, 0.0, 2.0, 4.0, 6.0, 8.0]:
		_add_box(self, Vector3(0.85, 0.035, 2.0), Vector3(stripe_x, 0.14, -109.5), Color(0.91, 0.92, 0.86))
	# Truck alignment arrows guide drivers toward each loading dock.
	for arrow_x in [-7.0, 0.0, 7.0]:
		_add_box(self, Vector3(0.16, 0.04, 2.0), Vector3(arrow_x, 0.15, -114.0), Color(0.95, 0.84, 0.24))
		_add_box(self, Vector3(1.0, 0.04, 0.16), Vector3(arrow_x, 0.15, -114.8), Color(0.95, 0.84, 0.24))
	# Dock apron, roof drainage and external wall lighting.
	_add_box(self, Vector3(31.0, 0.16, 8.0), Vector3(0, 0.02, -116.0), Color(0.29, 0.31, 0.32))
	for x in [-10.0, -5.0, 5.0, 10.0]:
		_add_box(self, Vector3(0.16, 0.16, 0.42), Vector3(x, 6.0, -120.35), Color(0.92, 0.82, 0.54))
		_add_box(self, Vector3(0.34, 0.20, 0.20), Vector3(x, 5.72, -120.22), Color(1.0, 0.82, 0.46))
	# Rainwater downpipes on both warehouse corners.
	for x in [-11.8, 11.8]:
		_add_box(self, Vector3(0.10, 6.6, 0.10), Vector3(x, 3.45, -120.9), Color(0.28, 0.31, 0.32))
	_add_label(self, "WAJIB LAPOR KE PETUGAS GUDANG", Vector3(0, 0.95, -112.0), 0.25, Color.WHITE)
	_add_label(self, "WAJIB KENAKAN APD  |  BATAS KECEPATAN 10 KM/JAM", Vector3(0, 0.65, -112.0), 0.25, Color(1.0, 0.78, 0.20))
	world_markers.append(Vector3(0, 0, -116))

func _build_roadside() -> void:
	for z in [-10.0, -30.0, -88.0, -102.0]:
		_add_box(self, Vector3(0.4, 3.8, 0.4), Vector3(-10.5, 1.9, z), Color(0.30, 0.32, 0.34))
		_add_box(self, Vector3(0.4, 3.8, 0.4), Vector3(10.5, 1.9, z), Color(0.30, 0.32, 0.34))
	_add_label(self, "PELABUHAN SEMARANG - TERMINAL PETI KEMAS", Vector3(0, 5.5, -25), 0.58, Color(0.95, 0.92, 0.78))

func _build_vehicle() -> void:
	truck = Node3D.new()
	truck.name = "truck"
	truck.position = Vector3(0, 0, 22)
	add_child(truck)

	# White Isuzu Giga-style tractor cab, bumper, grille and glazing
	_add_box(truck, Vector3(2.45, 0.58, 2.65), Vector3(0, 1.05, -0.15), Color(0.12, 0.14, 0.16))
	# Cab front details: grille slats, windshield wipers and bumper trim
	for y in [1.82, 1.96, 2.10]:
		_add_box(truck, Vector3(0.92, 0.035, 0.035), Vector3(0, y, -1.515), Color(0.48, 0.53, 0.56))
	_add_box(truck, Vector3(2.28, 0.09, 0.10), Vector3(0, 1.20, -1.58), Color(0.58, 0.61, 0.62))
	_add_box(truck, Vector3(0.62, 0.035, 0.045), Vector3(-0.42, 2.00, -1.515), Color(0.10, 0.12, 0.14))
	_add_box(truck, Vector3(0.62, 0.035, 0.045), Vector3(0.42, 2.00, -1.515), Color(0.10, 0.12, 0.14))
	_add_cab_shell(truck)
	_add_box(truck, Vector3(2.08, 0.76, 0.10), Vector3(0, 2.38, -1.45), Color(0.10, 0.22, 0.30))
	_add_quad(truck, Vector3(-1.02, 1.96, -1.515), Vector3(1.02, 1.96, -1.515), Vector3(0.94, 2.78, -1.245), Vector3(-0.94, 2.78, -1.245), Color(0.055, 0.16, 0.22))
	_add_box(truck, Vector3(2.38, 0.32, 0.18), Vector3(0, 1.35, -1.52), Color(0.17, 0.19, 0.21))
	_add_box(truck, Vector3(1.30, 0.18, 0.12), Vector3(0, 1.78, -1.57), Color(0.09, 0.11, 0.13))
	_add_box(truck, Vector3(0.42, 0.22, 0.08), Vector3(-0.82, 1.55, -1.58), Color(1.0, 0.88, 0.55))
	_add_box(truck, Vector3(0.42, 0.22, 0.08), Vector3(0.82, 1.55, -1.58), Color(1.0, 0.88, 0.55))
	_add_box(truck, Vector3(0.12, 0.85, 0.16), Vector3(-1.24, 2.25, -0.35), Color(0.12, 0.13, 0.14))
	_add_box(truck, Vector3(0.12, 0.85, 0.16), Vector3(1.24, 2.25, -0.35), Color(0.12, 0.13, 0.14))
	_add_box(truck, Vector3(0.16, 0.12, 1.0), Vector3(-1.45, 2.95, -0.4), Color(0.16, 0.17, 0.18))
	_add_box(truck, Vector3(0.16, 0.12, 1.0), Vector3(1.45, 2.95, -0.4), Color(0.16, 0.17, 0.18))
	_add_box(truck, Vector3(0.32, 0.14, 0.32), Vector3(-1.18, 1.05, -1.1), Color(0.95, 0.88, 0.64))
	_add_box(truck, Vector3(0.32, 0.14, 0.32), Vector3(1.18, 1.05, -1.1), Color(0.95, 0.88, 0.64))
	_add_label(truck, "ISUZU", Vector3(0, 1.92, -1.62), 0.34, Color(0.10, 0.13, 0.16))
	_add_label(truck, "GIGA  GVR", Vector3(0, 1.68, -1.62), 0.20, Color(0.18, 0.20, 0.22))
	# Company identity on both cab doors, matching the Giovindo logistics fleet reference.
	for side in [-1.0, 1.0]:
		_add_label(truck, "GIOVINDO", Vector3(side * 1.276, 2.18, 0.08), 0.23, Color(0.06, 0.20, 0.34), side)
		_add_label(truck, "BERKAT ABADI", Vector3(side * 1.276, 1.98, 0.08), 0.13, Color(0.22, 0.24, 0.25), side)
	# Side windows, mirrors, steps, fuel tank, exhaust and door details
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.07, 0.72, 0.78), Vector3(side * 1.19, 2.38, -0.42), Color(0.08, 0.20, 0.29))
		_add_box(truck, Vector3(0.16, 0.58, 0.18), Vector3(side * 1.42, 2.35, -0.92), Color(0.12, 0.14, 0.16))
		_add_box(truck, Vector3(0.22, 0.12, 0.70), Vector3(side * 1.32, 0.82, 0.25), Color(0.55, 0.58, 0.58))
		_add_box(truck, Vector3(0.42, 0.48, 1.15), Vector3(side * 0.94, 0.92, 2.05), Color(0.55, 0.58, 0.59))
		_add_box(truck, Vector3(0.08, 1.45, 0.10), Vector3(side * 0.82, 1.92, 3.65), Color(0.22, 0.24, 0.25))
	_add_box(truck, Vector3(0.12, 0.12, 0.58), Vector3(0, 3.02, 0.15), Color(0.25, 0.27, 0.28))
	_add_box(truck, Vector3(0.10, 0.10, 0.10), Vector3(0, 3.12, 0.15), Color(0.65, 0.67, 0.68))
	# Cab detailing: door handles, lower access steps, mirrors and exhaust stack.
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.045, 0.07, 0.22), Vector3(side * 1.205, 1.95, 0.22), Color(0.16, 0.18, 0.19))
		_add_box(truck, Vector3(0.10, 0.11, 0.56), Vector3(side * 1.28, 0.58, -0.62), Color(0.36, 0.39, 0.41))
		_add_box(truck, Vector3(0.10, 0.11, 0.56), Vector3(side * 1.28, 0.42, -0.62), Color(0.20, 0.22, 0.24))
		_add_box(truck, Vector3(0.08, 0.08, 0.36), Vector3(side * 1.28, 0.26, -0.62), Color(0.55, 0.57, 0.58))
	var exhaust := MeshInstance3D.new()
	var exhaust_mesh := CylinderMesh.new()
	exhaust_mesh.top_radius = 0.09
	exhaust_mesh.bottom_radius = 0.12
	exhaust_mesh.height = 1.65
	exhaust_mesh.radial_segments = 20
	exhaust.mesh = exhaust_mesh
	exhaust.position = Vector3(-1.02, 1.75, 2.65)
	var exhaust_mat := StandardMaterial3D.new()
	exhaust_mat.albedo_color = Color(0.20, 0.22, 0.23)
	exhaust_mat.metallic = 0.82
	exhaust_mat.roughness = 0.32
	exhaust.material_override = exhaust_mat
	truck.add_child(exhaust)
	_add_box(truck, Vector3(0.18, 0.08, 0.62), Vector3(0, 1.73, -1.61), Color(0.06, 0.07, 0.08))
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.48, 0.30, 0.075), Vector3(side * 0.88, 1.54, -1.635), Color(0.11, 0.13, 0.14))
		_add_box(truck, Vector3(0.34, 0.16, 0.035), Vector3(side * 0.88, 1.58, -1.68), Color(0.82, 0.88, 0.91))
		_add_box(truck, Vector3(0.22, 0.055, 0.04), Vector3(side * 0.88, 1.43, -1.68), Color(1.0, 0.63, 0.12))
	_add_box(truck, Vector3(2.30, 0.12, 0.22), Vector3(0, 2.91, -1.12), Color(0.83, 0.85, 0.84))
	for x in [-0.78, -0.26, 0.26, 0.78]:
		_add_box(truck, Vector3(0.16, 0.07, 0.08), Vector3(x, 2.99, -1.12), Color(1.0, 0.72, 0.22))
	# Cab refinement: sculpted fascia, grille mesh, door seams and side glazing.
	_add_box(truck, Vector3(1.02, 0.48, 0.075), Vector3(0, 1.77, -1.625), Color(0.075, 0.09, 0.105))
	for y_grille in [1.60, 1.69, 1.78, 1.87, 1.96]:
		_add_box(truck, Vector3(0.88, 0.025, 0.045), Vector3(0, y_grille, -1.675), Color(0.48, 0.53, 0.56))
	_add_box(truck, Vector3(2.18, 0.13, 0.16), Vector3(0, 1.13, -1.62), Color(0.22, 0.24, 0.25))
	_add_box(truck, Vector3(0.68, 0.16, 0.08), Vector3(-0.83, 1.48, -1.68), Color(0.90, 0.94, 0.96))
	_add_box(truck, Vector3(0.68, 0.16, 0.08), Vector3(0.83, 1.48, -1.68), Color(0.90, 0.94, 0.96))
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.045, 1.08, 0.045), Vector3(side * 1.205, 2.22, 0.02), Color(0.62, 0.64, 0.64))
		_add_box(truck, Vector3(0.045, 0.045, 1.02), Vector3(side * 1.205, 1.68, -0.43), Color(0.62, 0.64, 0.64))
		_add_box(truck, Vector3(0.045, 0.045, 0.88), Vector3(side * 1.205, 2.77, -0.43), Color(0.62, 0.64, 0.64))
		_add_quad(truck, Vector3(side * 1.215, 2.02, -0.78), Vector3(side * 1.215, 2.02, -0.02), Vector3(side * 1.215, 2.68, -0.02), Vector3(side * 1.215, 2.68, -0.78), Color(0.045, 0.15, 0.21))
		_add_box(truck, Vector3(0.10, 0.16, 0.24), Vector3(side * 1.27, 2.04, 0.62), Color(0.74, 0.76, 0.76))
		_add_box(truck, Vector3(0.12, 0.10, 0.52), Vector3(side * 1.29, 0.70, -0.92), Color(0.68, 0.70, 0.70))
	# Cab lower fascia, recessed fog lamps and sculpted corner protection.
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.34, 0.28, 0.12), Vector3(side * 1.02, 1.36, -1.68), Color(0.18, 0.20, 0.21))
		_add_box(truck, Vector3(0.22, 0.13, 0.055), Vector3(side * 1.02, 1.40, -1.75), Color(0.88, 0.91, 0.93))
		_add_box(truck, Vector3(0.12, 0.26, 0.18), Vector3(side * 1.18, 1.22, -1.48), Color(0.72, 0.74, 0.73))
		_add_box(truck, Vector3(0.16, 0.42, 0.10), Vector3(side * 1.16, 1.72, -1.53), Color(0.12, 0.14, 0.15))
	# Side fuel tank straps and anti-slip foot plates.
	for side in [-1.0, 1.0]:
		for z_tank in [1.82, 2.28]:
			_add_box(truck, Vector3(0.46, 0.045, 0.06), Vector3(side * 0.94, 0.88, z_tank), Color(0.32, 0.35, 0.36))
		for step_z in [-0.92, -0.62]:
			_add_box(truck, Vector3(0.28, 0.025, 0.40), Vector3(side * 1.34, 0.52, step_z), Color(0.68, 0.70, 0.70))
	# Front wheel-arch lips and anti-slip cab steps.
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.12, 0.14, 1.65), Vector3(side * 1.24, 1.00, -0.98), Color(0.74, 0.76, 0.76))
		_add_box(truck, Vector3(0.44, 0.08, 0.52), Vector3(side * 1.31, 0.43, -0.76), Color(0.32, 0.35, 0.36))

	# GVR exterior refinement: roof visor, marker lamps, rear cab panel and front identity details.
	_add_box(truck, Vector3(2.18, 0.12, 0.42), Vector3(0, 2.91, -1.02), Color(0.78, 0.81, 0.81))
	_add_box(truck, Vector3(2.22, 0.07, 0.12), Vector3(0, 2.86, -1.20), Color(0.18, 0.20, 0.21))
	for x_roof in [-0.88, -0.44, 0.0, 0.44, 0.88]:
		_add_box(truck, Vector3(0.16, 0.09, 0.10), Vector3(x_roof, 2.99, -1.05), Color(1.0, 0.68, 0.16))
	# Rear cab wall and narrow rear window, visible from the trailer coupling.
	_add_box(truck, Vector3(1.72, 0.62, 0.08), Vector3(0, 2.38, 0.755), Color(0.07, 0.13, 0.17))
	_add_box(truck, Vector3(1.58, 0.48, 0.035), Vector3(0, 2.40, 0.805), Color(0.12, 0.24, 0.30))
	_add_box(truck, Vector3(1.88, 0.10, 0.10), Vector3(0, 1.98, 0.78), Color(0.24, 0.26, 0.27))
	for side in [-1.0, 1.0]:
		# Side lower fairing and reinforced wheel-arch trim.
		_add_box(truck, Vector3(0.12, 0.28, 1.42), Vector3(side * 1.22, 0.78, 1.25), Color(0.78, 0.80, 0.79))
		_add_box(truck, Vector3(0.10, 0.12, 1.55), Vector3(side * 1.27, 1.02, -0.98), Color(0.62, 0.65, 0.65))
		# Rear cab grab handle and amber side repeater.
		_add_box(truck, Vector3(0.055, 0.34, 0.06), Vector3(side * 1.215, 2.35, 0.42), Color(0.62, 0.65, 0.65))
		_add_box(truck, Vector3(0.07, 0.12, 0.22), Vector3(side * 1.285, 1.62, 0.35), Color(1.0, 0.58, 0.10))
	# Front grille centre badge and registration plate surround.
	_add_box(truck, Vector3(0.34, 0.18, 0.055), Vector3(0, 1.82, -1.70), Color(0.72, 0.75, 0.76))
	_add_box(truck, Vector3(0.52, 0.20, 0.06), Vector3(0, 1.12, -1.73), Color(0.12, 0.14, 0.15))
	_add_label(truck, "GBA", Vector3(0, 1.14, -1.77), 0.13, Color.WHITE)

	# Chassis and fifth-wheel coupling
	_add_box(truck, Vector3(1.65, 0.38, 5.6), Vector3(0, 0.95, 2.7), Color(0.13, 0.15, 0.17))
	# Rear chassis cross-members
	for z in [1.0, 2.3, 3.6, 4.8]:
		_add_box(truck, Vector3(2.0, 0.12, 0.16), Vector3(0, 0.88, z), Color(0.27, 0.29, 0.30))
	_add_box(truck, Vector3(1.9, 0.13, 0.85), Vector3(0, 1.22, 4.0), Color(0.30, 0.31, 0.32))
	for x in [-1.12, 1.12]:
		for z in [-1.0, 2.5, 4.3]:
			_add_wheel(truck, Vector3(x, 0.62, z), 0.55)
	# Dual rear tyres on both tractor drive axles.
	for side in [-1.0, 1.0]:
		for z in [2.5, 4.3]:
			_add_wheel(truck, Vector3(side * 1.52, 0.62, z), 0.53)
	_add_box(truck, Vector3(0.16, 0.16, 0.16), Vector3(0, 1.12, 5.4), Color(0.65, 0.65, 0.62))

	trailer_pivot = Node3D.new()
	truck.add_child(trailer_pivot)
	trailer_pivot.position = Vector3(0, 1.05, 5.4)
	trailer = Node3D.new()
	trailer_pivot.add_child(trailer)
	trailer.position = Vector3(0, -1.05, 0.6)
	# Open flatbed chassis rather than a solid blue slab
	_add_box(trailer, Vector3(0.22, 0.34, 12.8), Vector3(-1.12, 1.05, 0), Color(0.10, 0.12, 0.14))
	_add_box(trailer, Vector3(0.22, 0.34, 12.8), Vector3(1.12, 1.05, 0), Color(0.10, 0.12, 0.14))
	_add_box(trailer, Vector3(2.25, 0.18, 0.32), Vector3(0, 1.22, -6.18), Color(0.18, 0.20, 0.21))
	_add_box(trailer, Vector3(2.25, 0.18, 0.32), Vector3(0, 1.22, 6.18), Color(0.18, 0.20, 0.21))
	for z in range(-5, 6):
		_add_box(trailer, Vector3(2.05, 0.10, 0.12), Vector3(0, 1.20, float(z)), Color(0.24, 0.26, 0.27))
	for side in [-1.0, 1.0]:
		_add_box(trailer, Vector3(0.10, 0.48, 0.18), Vector3(side * 1.28, 0.95, -5.5), Color(0.78, 0.12, 0.06))
		_add_box(trailer, Vector3(0.10, 0.48, 0.18), Vector3(side * 1.28, 0.95, 5.5), Color(0.78, 0.12, 0.06))
	for x in [-1.18, 1.18]:
		for z in [-4.4, -2.8, 3.5, 4.8]:
			_add_wheel(trailer, Vector3(x, 0.62, z), 0.48)
	# Paired outer tyres complete the heavy container trailer stance.
	for side in [-1.0, 1.0]:
		for z in [-4.4, -2.8, 3.5, 4.8]:
			_add_wheel(trailer, Vector3(side * 1.55, 0.62, z), 0.47)
	# ISO twist-lock pedestals and amber side marker lamps.
	for x in [-1.10, 1.10]:
		for z in [-5.75, 5.75]:
			_add_box(trailer, Vector3(0.30, 0.12, 0.30), Vector3(x, 1.38, z), Color(0.52, 0.54, 0.54))
			_add_box(trailer, Vector3(0.12, 0.10, 0.12), Vector3(x, 1.48, z), Color(0.92, 0.68, 0.18))
		for z in [-5.0, -3.0, 0.0, 3.0, 5.0]:
			_add_box(trailer, Vector3(0.08, 0.12, 0.20), Vector3(x * 1.12, 0.90, z), Color(1.0, 0.62, 0.10))
	# Landing legs and rear underrun bar.
	for x in [-0.92, 0.92]:
		_add_box(trailer, Vector3(0.12, 1.05, 0.14), Vector3(x, 0.62, -5.45), Color(0.22, 0.24, 0.25))
		_add_box(trailer, Vector3(0.62, 0.12, 0.14), Vector3(x, 0.18, -5.45), Color(0.22, 0.24, 0.25))
	_add_box(trailer, Vector3(2.55, 0.18, 0.18), Vector3(0, 0.65, 6.25), Color(0.92, 0.15, 0.08))
	_add_box(trailer, Vector3(2.55, 0.18, 0.18), Vector3(0, 0.65, -6.25), Color(0.92, 0.15, 0.08))

	# Cab finish: door glazing borders, recessed handles, mirror housings and realistic front fascia accents.
	for side in [-1.0, 1.0]:
		_add_box(truck, Vector3(0.055, 0.78, 0.045), Vector3(side * 1.215, 2.37, -0.43), Color(0.74, 0.76, 0.75))
		_add_box(truck, Vector3(0.055, 0.045, 0.78), Vector3(side * 1.215, 1.98, -0.43), Color(0.74, 0.76, 0.75))
		_add_box(truck, Vector3(0.055, 0.045, 0.78), Vector3(side * 1.215, 2.76, -0.43), Color(0.74, 0.76, 0.75))
		_add_box(truck, Vector3(0.12, 0.08, 0.28), Vector3(side * 1.27, 2.02, 0.22), Color(0.18, 0.20, 0.21))
		_add_box(truck, Vector3(0.18, 0.28, 0.42), Vector3(side * 1.43, 2.52, -1.02), Color(0.08, 0.10, 0.12))
		_add_box(truck, Vector3(0.07, 0.08, 0.28), Vector3(side * 1.34, 2.52, -0.98), Color(0.42, 0.45, 0.46))
	# Front lower grille, tow hooks, registration plate and bumper corner caps.
	_add_box(truck, Vector3(0.82, 0.18, 0.055), Vector3(0, 1.36, -1.69), Color(0.06, 0.07, 0.08))
	_add_box(truck, Vector3(0.56, 0.16, 0.045), Vector3(0, 1.18, -1.70), Color(0.82, 0.84, 0.82))
	for x_hook in [-0.92, 0.92]:
		_add_box(truck, Vector3(0.12, 0.18, 0.16), Vector3(x_hook, 1.10, -1.62), Color(0.42, 0.44, 0.45))
	# Trailer mudguards, suspension packs and reflective side tape.
	for side in [-1.0, 1.0]:
		for axle_z in [-4.4, -2.8, 3.5, 4.8]:
			_add_box(trailer, Vector3(0.72, 0.10, 1.12), Vector3(side * 1.20, 1.12, axle_z), Color(0.16, 0.18, 0.19))
			_add_box(trailer, Vector3(0.08, 0.08, 0.90), Vector3(side * 1.31, 0.72, axle_z), Color(0.88, 0.78, 0.22))
		_add_box(trailer, Vector3(0.045, 0.10, 10.8), Vector3(side * 1.245, 1.04, 0), Color(0.88, 0.74, 0.18))
	_add_box(trailer, Vector3(2.0, 0.10, 0.16), Vector3(0, 1.34, 0), Color(0.38, 0.40, 0.41))
	# Fleet identity and reflective trailer registration, visible from either side.
	for side in [-1.0, 1.0]:
		_add_box(trailer, Vector3(0.035, 0.62, 3.25), Vector3(side * 1.265, 1.45, -0.35), Color(0.82, 0.85, 0.86))
		_add_label(trailer, "GIOVINDO BERKAT ABADI", Vector3(side * 1.29, 1.58, -0.35), 0.22, Color(0.06, 0.18, 0.30), side)
		_add_label(trailer, "EMKL SEMARANG  |  GBA", Vector3(side * 1.29, 1.30, -0.35), 0.14, Color(0.20, 0.23, 0.25), side)
		_add_label(trailer, "40 FT  |  MAX LOAD", Vector3(side * 1.29, 0.98, 2.15), 0.13, Color(0.95, 0.78, 0.22), side)
	_add_label(trailer, "GBA - SEMARANG", Vector3(-0.45, 0.92, 6.40), 0.16, Color(0.08, 0.10, 0.12))

	# Trailer starts empty. Cargo is created only after the player reaches the Pelindo loading zone.
	# This prevents a duplicate container before/after the loading mission.
	# Rear lighting and registration details on the empty trailer.
	for x_lamp in [-0.98, -0.62, 0.62, 0.98]:
		_add_box(trailer, Vector3(0.18, 0.16, 0.07), Vector3(x_lamp, 0.86, 6.36), Color(0.88, 0.12, 0.08))
	_add_box(trailer, Vector3(0.48, 0.18, 0.06), Vector3(0, 0.88, 6.37), Color(0.82, 0.84, 0.80))

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.position = Vector3(0, 5.8, 12.8)
	camera.rotation_degrees = Vector3(-13, 0, 0)
	camera.fov = 56
	truck.add_child(camera)
	camera.current = true

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var top := PanelContainer.new()
	top.position = Vector2(14, 12)
	top.custom_minimum_size = Vector2(390, 104)
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.08, 0.13, 0.88)))
	layer.add_child(top)
	var top_col := VBoxContainer.new()
	top_col.add_theme_constant_override("separation", 3)
	top.add_child(top_col)
	var brand := Label.new()
	brand.text = "GIOVINDO BERKAT ABADI  |  CONTAINER FORWARDING"
	brand.add_theme_font_size_override("font_size", 15)
	brand.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	top_col.add_child(brand)
	job_label = Label.new()
	job_label.add_theme_font_size_override("font_size", 17)
	top_col.add_child(job_label)
	destination_label = Label.new()
	destination_label.add_theme_font_size_override("font_size", 14)
	top_col.add_child(destination_label)

	var stats := PanelContainer.new()
	stats.anchor_left = 1.0
	stats.anchor_right = 1.0
	stats.offset_left = -235
	stats.offset_right = -14
	stats.offset_top = 12
	stats.offset_bottom = 90
	stats.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.08, 0.13, 0.88)))
	layer.add_child(stats)
	var stats_col := VBoxContainer.new()
	stats.add_child(stats_col)
	money_label = Label.new()
	fuel_label = Label.new()
	gear_label = Label.new()
	for label in [money_label, fuel_label, gear_label]:
		label.add_theme_font_size_override("font_size", 15)
		stats_col.add_child(label)

	var map_panel := PanelContainer.new()
	map_panel.anchor_left = 1.0
	map_panel.anchor_right = 1.0
	map_panel.anchor_top = 0.0
	map_panel.anchor_bottom = 0.0
	map_panel.offset_left = -205
	map_panel.offset_right = -14
	map_panel.offset_top = 108
	map_panel.offset_bottom = 255
	map_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.04, 0.10, 0.14, 0.90)))
	layer.add_child(map_panel)
	var map_col := VBoxContainer.new()
	map_panel.add_child(map_col)
	var map_title := Label.new()
	map_title.text = "  PETA LOKASI"
	map_title.add_theme_font_size_override("font_size", 14)
	map_col.add_child(map_title)
	var map_text := Label.new()
	map_text.name = "MapText"
	map_text.text = "GARASI  •  PELINDO  •  GUDANG"
	map_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	map_text.add_theme_font_size_override("font_size", 12)
	map_col.add_child(map_text)
	var map_surface := ColorRect.new()
	map_surface.custom_minimum_size = Vector2(150, 68)
	map_surface.color = Color(0.10, 0.17, 0.19, 0.95)
	map_surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_col.add_child(map_surface)
	var route_line := ColorRect.new()
	route_line.position = Vector2(70, 5)
	route_line.size = Vector2(3, 58)
	route_line.color = Color(0.95, 0.78, 0.20, 0.8)
	route_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_surface.add_child(route_line)
	minimap_goal_dot = ColorRect.new()
	minimap_goal_dot.size = Vector2(10, 10)
	minimap_goal_dot.color = Color(1.0, 0.30, 0.18)
	minimap_goal_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_surface.add_child(minimap_goal_dot)
	minimap_dot = ColorRect.new()
	minimap_dot.size = Vector2(9, 9)
	minimap_dot.color = Color(0.18, 0.78, 1.0)
	minimap_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_surface.add_child(minimap_dot)
	hint_label = Label.new()
	hint_label.text = "Ikuti penunjuk tujuan"
	hint_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	map_col.add_child(hint_label)

	# Steering and pedals are large touch targets, with hold-to-use input.
	var left_btn := _make_control_button(layer, "◀", Vector2(16, -118), Vector2(88, 88), true)
	left_btn.button_down.connect(func(): steer_input = -1.0)
	left_btn.button_up.connect(_release_left)
	var right_btn := _make_control_button(layer, "▶", Vector2(112, -118), Vector2(88, 88), true)
	right_btn.button_down.connect(func(): steer_input = 1.0)
	right_btn.button_up.connect(_release_right)

	var brake_btn := _make_control_button(layer, "REM", Vector2(-190, -118), Vector2(78, 92), false)
	brake_btn.button_down.connect(func(): brake_input = 1.0)
	brake_btn.button_up.connect(_release_brake)
	var gas_btn := _make_control_button(layer, "GAS", Vector2(-100, -118), Vector2(78, 92), false)
	gas_btn.button_down.connect(func(): throttle_input = 1.0)
	gas_btn.button_up.connect(_release_gas)

	var action := _make_control_button(layer, "AKSI", Vector2(-178, -222), Vector2(156, 62), false)
	action.pressed.connect(_perform_action)
	action_button = action
	var horn := _make_control_button(layer, "KLAKSON", Vector2(16, -222), Vector2(88, 62), false)
	horn.pressed.connect(_horn)
	var cam_btn := _make_control_button(layer, "KAMERA", Vector2(112, -222), Vector2(88, 62), false)
	cam_btn.pressed.connect(_toggle_camera)

	speed_label = Label.new()
	speed_label.anchor_left = 0.5
	speed_label.anchor_right = 0.5
	speed_label.anchor_top = 1.0
	speed_label.anchor_bottom = 1.0
	speed_label.offset_left = -85
	speed_label.offset_right = 85
	speed_label.offset_top = -82
	speed_label.offset_bottom = -48
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	speed_label.add_theme_font_size_override("font_size", 24)
	speed_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(speed_label)

	horn_label = Label.new()
	horn_label.anchor_left = 0.5
	horn_label.anchor_right = 0.5
	horn_label.offset_left = -100
	horn_label.offset_right = 100
	horn_label.offset_top = 120
	horn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	horn_label.add_theme_font_size_override("font_size", 18)
	horn_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.30))
	layer.add_child(horn_label)

func _release_left() -> void:
	if steer_input < 0.0:
		steer_input = 0.0

func _release_right() -> void:
	if steer_input > 0.0:
		steer_input = 0.0

func _release_brake() -> void:
	brake_input = 0.0

func _release_gas() -> void:
	throttle_input = 0.0

func _drive_vehicle(delta: float) -> void:
	if throttle_input > 0.0:
		speed = move_toward(speed, MAX_FORWARD_SPEED, ACCELERATION * delta)
	elif brake_input > 0.0:
		if speed > 0.5:
			speed = move_toward(speed, 0.0, BRAKING * delta)
		else:
			speed = move_toward(speed, -MAX_REVERSE_SPEED, ACCELERATION * 0.55 * delta)
	else:
		speed = move_toward(speed, 0.0, ROLLING_DRAG * delta)

	var steer_factor := clampf(absf(speed) / 8.0, 0.15, 1.0)
	var steering_strength := clampf(absf(speed) / 5.0, 0.0, 1.0)
	if absf(speed) > 0.15:
		truck.rotation.y += -steer_input * steering_strength * signf(speed) * delta * 0.48
	var direction := -truck.global_basis.z
	truck.global_position += direction * speed * delta
	truck.global_position.x += steer_input * steer_factor * absf(speed) * 0.10 * delta
	truck.global_position.x = clampf(truck.global_position.x, -7.0, 7.0)
	if fuel > 0.0:
		fuel = maxf(0.0, fuel - absf(speed) * delta * 0.0008)
	else:
		speed = move_toward(speed, 0.0, 3.0 * delta)

func _update_camera(delta: float) -> void:
	# Low rear-side chase view: offset far enough to reveal the tractor cab beside its cargo.
	var local_offset := Vector3(11.0, 5.2, 12.0) if camera_far else Vector3(8.0, 3.8, 9.0)
	var desired_position := truck.to_global(local_offset)
	camera.global_position = camera.global_position.lerp(desired_position, clampf(delta * 3.2, 0.0, 1.0))
	camera.look_at(truck.to_global(Vector3(0.0, 1.55, 2.2)), Vector3.UP)

func _animate_wheels(delta: float) -> void:
	for wheel in wheel_nodes:
		wheel.rotate_x(speed * delta * 0.7)

func _animate_trailer_articulation(delta: float) -> void:
	if not is_instance_valid(trailer_pivot):
		return
	var articulation := clampf(-steer_input * clampf(absf(speed) / 10.0, 0.0, 1.0) * 0.32, -0.32, 0.32)
	trailer_pivot.rotation.y = lerp_angle(trailer_pivot.rotation.y, articulation, clampf(delta * 2.8, 0.0, 1.0))

func _perform_action() -> void:
	var z := truck.global_position.z
	if mission_step == 1 or mission_step == 2:
		if absf(speed) > 0.8:
			hint_label.text = "Berhenti penuh sebelum proses muat atau bongkar."
			return
	if mission_step == 0:
		if absf(z - 22.0) < 15.0:
			mission_step = 1
			hint_label.text = "SPK diterima. Ikuti rute ke Container Yard Pelindo."
		else:
			hint_label.text = "Kembali ke area kantor Giovindo untuk menerima SPK."
	elif mission_step == 1:
		if absf(z - (-47.0)) < 15.0 and absf(truck.global_position.x) < 13.0:
			cargo_loaded = true
			_attach_container()
			mission_step = 2
			hint_label.text = "Kontainer berhasil dimuat. Antar ke Gudang Cipta Padang Berlian."
		else:
			hint_label.text = "Dekati zona loading di Container Yard."
	elif mission_step == 2:
		if absf(z - (-116.0)) < 17.0 and absf(truck.global_position.x) < 12.0:
			cargo_loaded = false
			if is_instance_valid(container_node):
				var unloading_tween := create_tween()
				unloading_tween.set_trans(Tween.TRANS_QUAD)
				unloading_tween.set_ease(Tween.EASE_IN)
				unloading_tween.tween_property(container_node, "position:y", 5.0, 1.5)
				unloading_tween.tween_callback(container_node.queue_free)
			mission_step = 3
			money += 2750000
			hint_label.text = "Bongkar selesai. Kontainer diturunkan. Pembayaran pekerjaan masuk."
		else:
			hint_label.text = "Parkir di area penerimaan Gudang Cipta Padang Berlian."
	elif mission_step == 3:
		mission_step = 0
		truck.position = Vector3(0, 0, 22)
		truck.rotation = Vector3.ZERO
		speed = 0.0
		hint_label.text = "Siap menerima pekerjaan berikutnya."
	_update_hud()

func _attach_container() -> void:
	if is_instance_valid(container_node):
		container_node.queue_free()
	container_node = _make_container(trailer, Vector3(0, 4.8, 0), Color(0.035, 0.19, 0.43), "MERATUS")
	container_node.scale = Vector3(1.0, 1.0, 1.0)
	var loading_tween := create_tween()
	loading_tween.set_trans(Tween.TRANS_QUAD)
	loading_tween.set_ease(Tween.EASE_IN_OUT)
	loading_tween.tween_property(container_node, "position:y", 1.45, 1.6)

func _update_hud() -> void:
	if not is_instance_valid(job_label):
		return
	job_label.text = "MISI: " + mission_names[mission_step]
	var target_z := 22.0
	var target_name := "Garasi Giovindo"
	if mission_step == 1:
		target_z = -47.0
		target_name = "Container Yard Pelindo"
	elif mission_step >= 2:
		target_z = -116.0
		target_name = "Gudang Cipta Padang Berlian"
	var distance := absf(truck.global_position.z - target_z)
	destination_label.text = "Tujuan: %s  |  Jarak %.0f m" % [target_name, distance]
	speed_label.text = "%02d km/jam" % int(absf(speed) * 3.6)
	gear_label.text = "Transmisi: %s" % ("R" if speed < -0.5 else ("D" if speed > 0.5 else "N"))
	money_label.text = "Uang: Rp %s" % _format_money(money)
	fuel_label.text = "Bahan bakar: %d%%" % int(fuel)
	if is_instance_valid(minimap_dot) and is_instance_valid(minimap_goal_dot):
		var map_x := clampf((truck.global_position.x + 40.0) / 80.0 * 140.0, 2.0, 140.0)
		var map_y := clampf((30.0 - truck.global_position.z) / 170.0 * 58.0, 2.0, 58.0)
		var goal_y := clampf((30.0 - target_z) / 170.0 * 58.0, 2.0, 58.0)
		minimap_dot.position = Vector2(map_x, map_y)
		minimap_goal_dot.position = Vector2(70.0, goal_y)
	if mission_step == 0:
		action_button.text = "TERIMA SPK"
	elif mission_step == 1:
		action_button.text = "MUAT"
	elif mission_step == 2:
		action_button.text = "BONGKAR"
	else:
		action_button.text = "JOB BARU"

func _format_money(value: int) -> String:
	var raw := str(value)
	var out := ""
	var count := 0
	for i in range(raw.length() - 1, -1, -1):
		out = raw.substr(i, 1) + out
		count += 1
		if count == 3 and i > 0:
			out = "." + out
			count = 0
	return out

func _toggle_camera() -> void:
	camera_far = not camera_far

func _horn() -> void:
	horn_label.text = "KLAKSON!"
	await get_tree().create_timer(0.7).timeout
	if is_instance_valid(horn_label):
		horn_label.text = ""

func _make_control_button(layer: CanvasLayer, text_value: String, offset: Vector2, size: Vector2, left_side: bool) -> Button:
	var b := Button.new()
	b.text = text_value
	b.custom_minimum_size = size
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	if left_side:
		b.offset_left = offset.x
		b.offset_right = offset.x + size.x
	else:
		b.anchor_left = 1.0
		b.anchor_right = 1.0
		b.offset_left = offset.x
		b.offset_right = offset.x + size.x
	b.offset_top = offset.y
	b.offset_bottom = offset.y + size.y
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _panel_style(Color(0.04, 0.08, 0.13, 0.84)))
	b.add_theme_stylebox_override("pressed", _panel_style(Color(0.10, 0.28, 0.43, 0.95)))
	layer.add_child(b)
	return b

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.48, 0.64, 0.76, 0.7)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style

func _add_cab_shell(parent: Node3D) -> MeshInstance3D:
	# Faceted cab shell with a sloped windscreen, tapered roof and inset rear wall.
	var p := {
		"lf": Vector3(-1.17, 1.22, -1.42), "rf": Vector3(1.17, 1.22, -1.42),
		"lr": Vector3(-1.17, 1.22, 0.74), "rr": Vector3(1.17, 1.22, 0.74),
		"ltf": Vector3(-1.08, 2.88, -1.12), "rtf": Vector3(1.08, 2.88, -1.12),
		"ltr": Vector3(-1.08, 2.88, 0.55), "rtr": Vector3(1.08, 2.88, 0.55)
	}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.88, 0.90, 0.89)
	mat.roughness = 0.38
	mat.metallic = 0.08
	st.set_material(mat)
	var faces := [
		[p.lf, p.lr, p.rr, p.rf],
		[p.ltf, p.rtf, p.rtr, p.ltr],
		[p.lf, p.rf, p.rtf, p.ltf],
		[p.lr, p.ltr, p.rtr, p.rr],
		[p.lf, p.ltf, p.ltr, p.lr],
		[p.rf, p.rr, p.rtr, p.rtf]
	]
	for face in faces:
		st.add_vertex(face[0]); st.add_vertex(face[1]); st.add_vertex(face[2])
		st.add_vertex(face[0]); st.add_vertex(face[2]); st.add_vertex(face[3])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	parent.add_child(mi)
	return mi

func _add_quad(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.22
	material.metallic = 0.12
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.add_vertex(c)
	surface.add_vertex(a)
	surface.add_vertex(c)
	surface.add_vertex(d)
	surface.generate_normals()
	var instance := MeshInstance3D.new()
	instance.mesh = surface.commit()
	parent.add_child(instance)
	return instance

func _make_water_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.012, 0.105, 0.16, 1.0);
uniform vec4 crest_color : source_color = vec4(0.075, 0.29, 0.34, 1.0);
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(VERTEX.x * 0.7 + TIME * 1.1) * 0.012 + cos(VERTEX.z * 0.42 + TIME * 0.8) * 0.009;
}
void fragment() {
	float wave_a = sin(world_position.x * 0.31 + TIME * 0.75);
	float wave_b = cos(world_position.z * 0.24 - TIME * 0.58);
	float ripples = sin((world_position.x + world_position.z) * 1.7 + TIME * 1.5);
	float pattern = 0.5 + 0.24 * wave_a + 0.18 * wave_b + 0.08 * ripples;
	ALBEDO = mix(deep_color.rgb, crest_color.rgb, clamp(pattern, 0.0, 1.0));
	ROUGHNESS = 0.24;
	METALLIC = 0.28;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _make_concrete_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_position;
float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 cell = floor(world_position.xz * 2.4);
	float grain = hash21(cell) - 0.5;
	float fine_grain = hash21(floor(world_position.xz * 13.0)) - 0.5;
	float variation = 0.94 + grain * 0.075 + fine_grain * 0.035;
	ALBEDO = vec3(0.34, 0.37, 0.38) * variation;
	ROUGHNESS = 0.93;
	METALLIC = 0.0;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _make_asphalt_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
	shader_type spatial;
	render_mode diffuse_burley, specular_schlick_ggx;
	uniform vec4 base_color : source_color = vec4(0.19, 0.205, 0.22, 1.0);
	varying vec3 world_position;
	float hash21(vec2 p) {
		p = fract(p * vec2(123.34, 456.21));
		p += dot(p, p + 45.32);
		return fract(p.x * p.y);
	}
	void vertex() {
		world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	}
	void fragment() {
		vec2 cell = floor(world_position.xz * 3.2);
		float grain = hash21(cell) - 0.5;
		float fine_grain = hash21(floor(world_position.xz * 17.0)) - 0.5;
		float value = 0.91 + grain * 0.12 + fine_grain * 0.055;
		ALBEDO = base_color.rgb * value;
		ROUGHNESS = 0.96;
		METALLIC = 0.0;
	}
	"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.68
	if color.r < 0.28 and color.g < 0.32 and color.b < 0.36:
		material.metallic = 0.22
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)
	return mesh_instance

func _add_wheel(parent: Node3D, pos: Vector3, radius: float) -> void:
	var wheel := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.38
	mesh.radial_segments = 64
	mesh.rings = 5
	wheel.mesh = mesh
	wheel.position = pos
	wheel.rotation_degrees.z = 90
	var tire := StandardMaterial3D.new()
	tire.albedo_color = Color(0.018, 0.021, 0.024)
	tire.roughness = 0.98
	wheel.material_override = tire
	parent.add_child(wheel)
	wheel_nodes.append(wheel)

	# Molded tire shoulder rings and recessed steel wheel dish.
	for side in [-1.0, 1.0]:
		var sidewall := MeshInstance3D.new()
		var side_mesh := CylinderMesh.new()
		side_mesh.top_radius = radius * 0.72
		side_mesh.bottom_radius = radius * 0.72
		side_mesh.height = 0.018
		side_mesh.radial_segments = 64
		sidewall.mesh = side_mesh
		sidewall.position = pos + Vector3(side * 0.195, 0, 0)
		sidewall.rotation_degrees.z = 90
		var rubber := StandardMaterial3D.new()
		rubber.albedo_color = Color(0.045, 0.048, 0.05)
		rubber.roughness = 0.92
		sidewall.material_override = rubber
		parent.add_child(sidewall)

	var hub := MeshInstance3D.new()
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = radius * 0.48
	hub_mesh.bottom_radius = radius * 0.48
	hub_mesh.height = 0.405
	hub_mesh.radial_segments = 48
	hub.mesh = hub_mesh
	hub.position = pos
	hub.rotation_degrees.z = 90
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.48, 0.52, 0.55)
	metal.metallic = 0.86
	metal.roughness = 0.30
	hub.material_override = metal
	parent.add_child(hub)

	var rim := MeshInstance3D.new()
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = radius * 0.34
	rim_mesh.bottom_radius = radius * 0.34
	rim_mesh.height = 0.42
	rim_mesh.radial_segments = 48
	rim.mesh = rim_mesh
	rim.position = pos
	rim.rotation_degrees.z = 90
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.68, 0.71, 0.73)
	rim_mat.metallic = 0.93
	rim_mat.roughness = 0.24
	rim.material_override = rim_mat
	parent.add_child(rim)

	# Deep tread blocks around the tyre circumference.
	for tread_index in range(20):
		var angle := TAU * float(tread_index) / 20.0
		var tread := MeshInstance3D.new()
		var tread_mesh := BoxMesh.new()
		tread_mesh.size = Vector3(0.30, radius * 0.075, radius * 0.16)
		tread.mesh = tread_mesh
		tread.position = pos + Vector3(0, cos(angle) * radius * 0.96, sin(angle) * radius * 0.96)
		tread.rotation.x = angle
		var tread_mat := StandardMaterial3D.new()
		tread_mat.albedo_color = Color(0.028, 0.031, 0.034)
		tread_mat.roughness = 1.0
		tread.material_override = tread_mat
		parent.add_child(tread)

	for bolt_index in range(10):
		var angle := TAU * float(bolt_index) / 10.0
		var bolt := MeshInstance3D.new()
		var bolt_mesh := SphereMesh.new()
		bolt_mesh.radius = radius * 0.035
		bolt_mesh.height = radius * 0.07
		bolt.mesh = bolt_mesh
		bolt.position = pos + Vector3(0.214, cos(angle) * radius * 0.235, sin(angle) * radius * 0.235)
		var bolt_mat := StandardMaterial3D.new()
		bolt_mat.albedo_color = Color(0.82, 0.84, 0.85)
		bolt_mat.metallic = 0.9
		bolt_mat.roughness = 0.24
		bolt.material_override = bolt_mat
		parent.add_child(bolt)


func _make_container(parent: Node3D, pos: Vector3, color: Color, brand_name: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	_add_box(root, Vector3(2.48, 2.58, 12.1), Vector3(0, 1.29, 0), color)
	# Corrugated side ribs and corner castings
	for side in [-1.0, 1.0]:
		for i in range(13):
			var z := -5.7 + float(i) * 0.95
			_add_box(root, Vector3(0.07, 2.42, 0.075), Vector3(side * 1.255, 1.29, z), color.lightened(0.16))
	for x in [-1.22, 1.22]:
		for z in [-5.98, 5.98]:
			_add_box(root, Vector3(0.10, 2.62, 0.12), Vector3(x, 1.30, z), Color(0.55, 0.55, 0.52))
	_add_box(root, Vector3(2.50, 0.10, 0.12), Vector3(0, 2.57, 0), color.darkened(0.2))
	# Bottom and top ISO rails with reinforced corner castings.
	for z_edge in [-6.02, 6.02]:
		_add_box(root, Vector3(2.50, 0.12, 0.16), Vector3(0, 0.08, z_edge), color.darkened(0.28))
		for x_edge in [-1.20, 1.20]:
			_add_box(root, Vector3(0.22, 0.18, 0.22), Vector3(x_edge, 0.08, z_edge), Color(0.60, 0.62, 0.61))
			_add_box(root, Vector3(0.22, 0.18, 0.22), Vector3(x_edge, 2.55, z_edge), Color(0.60, 0.62, 0.61))
	for z_cross in [-4.8, -2.4, 0.0, 2.4, 4.8]:
		_add_box(root, Vector3(2.34, 0.07, 0.08), Vector3(0, 0.12, z_cross), color.darkened(0.24))
	# Roof corrugations and reinforced perimeter rails.
	for i in range(25):
		var x_roof := -1.16 + float(i) * 0.096
		_add_box(root, Vector3(0.045, 0.045, 11.85), Vector3(x_roof, 2.61, 0), color.lightened(0.10))
	for y in [0.12, 2.48]:
		_add_box(root, Vector3(0.08, 0.08, 12.0), Vector3(-1.25, y, 0), color.darkened(0.22))
		_add_box(root, Vector3(0.08, 0.08, 12.0), Vector3(1.25, y, 0), color.darkened(0.22))
	# Rear double doors, locking rods and hinges.
	_add_box(root, Vector3(2.42, 2.42, 0.075), Vector3(0, 1.30, 6.075), color.darkened(0.08))
	_add_box(root, Vector3(0.055, 2.34, 0.045), Vector3(0, 1.30, 6.13), Color(0.18, 0.20, 0.21))
	for x_door in [-0.58, 0.58]:
		_add_box(root, Vector3(0.035, 2.25, 0.06), Vector3(x_door, 1.30, 6.15), Color(0.58, 0.60, 0.60))
		for y_hinge in [0.42, 1.28, 2.18]:
			_add_box(root, Vector3(0.14, 0.12, 0.09), Vector3(x_door - 0.12, y_hinge, 6.17), Color(0.64, 0.66, 0.65))
	for x_lock in [-0.88, 0.88]:
		_add_box(root, Vector3(0.045, 2.30, 0.07), Vector3(x_lock, 1.30, 6.17), Color(0.72, 0.74, 0.73))
		for y_lock in [0.28, 2.30]:
			_add_box(root, Vector3(0.18, 0.10, 0.09), Vector3(x_lock, y_lock, 6.19), Color(0.72, 0.74, 0.73))
	for x in [-1.22, 1.22]:
		_add_box(root, Vector3(0.16, 0.16, 0.18), Vector3(x, 0.08, 6.06), Color(0.64, 0.66, 0.65))
		_add_box(root, Vector3(0.16, 0.16, 0.18), Vector3(x, 2.53, 6.06), Color(0.64, 0.66, 0.65))
	_add_box(root, Vector3(0.025, 1.35, 0.025), Vector3(-1.29, 1.35, -0.1), color.lightened(0.30))
	_add_label(root, brand_name, Vector3(-1.30, 1.52, -0.1), 0.48, Color.WHITE)
	_add_label(root, "GBAL  |  ISO  22G1", Vector3(-1.30, 0.28, -0.1), 0.16, Color(0.88, 0.89, 0.86))
	# Small inspection plate and warning markings at the rear frame.
	_add_box(root, Vector3(0.42, 0.30, 0.035), Vector3(0.88, 0.55, 6.17), Color(0.82, 0.78, 0.56))
	_add_box(root, Vector3(0.10, 0.42, 0.045), Vector3(-1.10, 1.30, 6.18), Color(0.90, 0.68, 0.16))
	_add_label(root, "40 FT  |  CONTAINER", Vector3(-1.30, 0.48, -0.1), 0.20, Color(0.92, 0.90, 0.78))
	return root



func _build_rtg(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	var blue := Color(0.035, 0.24, 0.54)
	var dark := Color(0.10, 0.13, 0.16)
	# Twin portal frames with braced legs and heavy end carriages.
	for x in [-13.0, 13.0]:
		_add_box(root, Vector3(0.92, 11.6, 1.15), Vector3(x, 5.8, 0), blue)
		_add_box(root, Vector3(1.42, 0.72, 1.75), Vector3(x, 0.55, 0), dark)
		for z in [-0.58, 0.58]:
			_add_wheel(root, Vector3(x, 0.43, z), 0.52)
		var brace := _add_box(root, Vector3(0.22, 8.6, 0.24), Vector3(x * 0.66, 5.6, 0), blue.darkened(0.10))
		brace.rotation.z = -0.36 if x < 0 else 0.36
	_add_box(root, Vector3(27.2, 1.0, 1.45), Vector3(0, 11.75, 0), blue)
	_add_box(root, Vector3(26.4, 0.24, 1.65), Vector3(0, 11.10, 0), Color(0.86, 0.65, 0.12))
	# Multi-wheel bogies, axle housings and reflective end-carriage markings.
	for x in [-13.0, 13.0]:
		for z in [-0.92, -0.30, 0.30, 0.92]:
			_add_wheel(root, Vector3(x, 0.42, z), 0.43)
		_add_box(root, Vector3(1.65, 0.28, 2.35), Vector3(x, 0.72, 0), dark)
		_add_box(root, Vector3(0.98, 0.12, 2.15), Vector3(x, 0.91, 0), Color(0.22, 0.25, 0.27))
		_add_label(root, "RTG-03", Vector3(x, 2.85, -0.72), 0.19, Color(1.0, 0.86, 0.30))
	# Machinery house, operator cabin and access ladder.
	_add_box(root, Vector3(5.2, 1.55, 1.8), Vector3(0, 10.05, -0.15), dark)
	_add_box(root, Vector3(2.6, 2.1, 1.9), Vector3(8.6, 9.0, -0.15), Color(0.12, 0.20, 0.27))
	_add_box(root, Vector3(2.3, 0.12, 1.7), Vector3(8.6, 10.1, -0.15), Color(0.18, 0.21, 0.23))
	for rung in range(9):
		_add_box(root, Vector3(0.08, 0.07, 0.48), Vector3(10.0, 3.0 + float(rung) * 0.72, -0.15), Color(0.72, 0.74, 0.73))
	# Trolley rails, hoist cables and container spreader.
	_add_box(root, Vector3(0.20, 0.16, 23.5), Vector3(0, 10.78, 0), dark)
	_add_box(root, Vector3(4.5, 0.48, 1.0), Vector3(-2.5, 9.95, 0), Color(0.13, 0.16, 0.18))
	for x in [-1.75, 1.75]:
		for z in [-0.36, 0.36]:
			_add_box(root, Vector3(0.035, 3.0, 0.035), Vector3(x - 2.5, 8.2, z), Color(0.55, 0.57, 0.57))
	_add_box(root, Vector3(5.4, 0.24, 0.42), Vector3(-2.5, 6.55, 0), Color(0.96, 0.62, 0.12))
	for x in [-2.45, 2.45]:
		for z in [-0.18, 0.18]:
			_add_box(root, Vector3(0.18, 0.42, 0.18), Vector3(-2.5 + x, 6.28, z), dark)
	_add_label(root, "PELINDO", Vector3(0, 12.55, -0.82), 0.7, Color.WHITE)
	_add_label(root, "RUBBER TYRED GANTRY  |  RTG", Vector3(0, 11.95, -0.84), 0.25, Color(1.0, 0.86, 0.35))
	_add_label(root, "TERMINAL PETI KEMAS SEMARANG", Vector3(0, 11.52, -0.84), 0.19, Color.WHITE)
	_add_label(root, "KABIN OPERATOR", Vector3(8.6, 9.1, -1.18), 0.16, Color.WHITE)
	_add_label(root, "NO. UNIT RTG-03", Vector3(-5.0, 10.0, -0.84), 0.18, Color(1.0, 0.86, 0.35))
	# High-visibility hazard bands on lower legs.
	for x in [-13.0, 13.0]:
		for y in [1.0, 1.55, 2.10]:
			_add_box(root, Vector3(0.96, 0.18, 1.18), Vector3(x, y, 0), Color(0.95, 0.66, 0.10))


func _build_reach_stacker(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = -0.30
	add_child(root)
	var orange := Color(0.92, 0.34, 0.045)
	var dark := Color(0.10, 0.13, 0.15)
	# Heavy industrial chassis and operator cab
	_add_box(root, Vector3(3.2, 1.0, 6.8), Vector3(0, 1.55, 0), orange)
	_add_box(root, Vector3(1.65, 2.0, 1.9), Vector3(-0.35, 2.95, -1.75), Color(0.16, 0.24, 0.29))
	_add_box(root, Vector3(1.78, 0.16, 2.0), Vector3(-0.35, 4.02, -1.75), dark)
	_add_box(root, Vector3(0.12, 1.55, 1.5), Vector3(0.52, 2.95, -1.75), Color(0.07, 0.12, 0.15))
	# Telescopic boom and spreader
	var boom := _add_box(root, Vector3(0.72, 0.82, 7.4), Vector3(0.0, 4.15, 2.05), Color(0.88, 0.12, 0.10))
	boom.rotation.x = -0.22
	_add_box(root, Vector3(0.20, 0.20, 1.5), Vector3(0.0, 5.1, 5.6), dark)
	_add_box(root, Vector3(2.9, 0.20, 0.22), Vector3(0.0, 5.0, 6.0), Color(0.96, 0.68, 0.12))
	for x in [-1.45, 1.45]:
		_add_box(root, Vector3(0.16, 0.38, 0.18), Vector3(x, 4.78, 6.0), dark)
	for x in [-1.55, 1.55]:
		for z in [-2.1, 2.0]:
			_add_wheel(root, Vector3(x, 0.82, z), 0.78)
	_add_label(root, "SANY", Vector3(0, 2.0, 0.0), 0.45, Color.WHITE)

func _build_port_gate(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	for x in [-9.0, 9.0]:
		_add_box(root, Vector3(0.65, 5.2, 0.65), Vector3(x, 2.6, 0), Color(0.83, 0.84, 0.82))
	_add_box(root, Vector3(19.0, 0.65, 0.8), Vector3(0, 5.15, 0), Color(0.04, 0.23, 0.42))
	_add_label(root, "PELABUHAN INDONESIA  |  PELINDO", Vector3(0, 5.65, -0.48), 0.48, Color.WHITE)
	_add_label(root, "TERMINAL PETI KEMAS SEMARANG", Vector3(0, 5.15, -0.49), 0.28, Color(1.0, 0.82, 0.24))
	_add_box(root, Vector3(0.28, 0.25, 8.0), Vector3(0, 1.05, 4.0), Color(0.90, 0.88, 0.82))
	for i in range(8):
		_add_box(root, Vector3(0.30, 0.27, 0.75), Vector3(0, 1.05, 0.5 + float(i)), Color(0.90, 0.18, 0.08))

func _build_yard_lights() -> void:
	for p in [Vector3(-34, 0, -55), Vector3(34, 0, -55), Vector3(-34, 0, -82), Vector3(34, 0, -82)]:
		_add_box(self, Vector3(0.22, 10.0, 0.22), p + Vector3(0, 5.0, 0), Color(0.24, 0.27, 0.29))
		_add_box(self, Vector3(0.52, 0.32, 0.52), p + Vector3(0, 0.20, 0), Color(0.16, 0.18, 0.20))
		for band_y in [0.65, 1.0, 1.35]:
			_add_box(self, Vector3(0.24, 0.12, 0.24), p + Vector3(0, band_y, 0), Color(0.94, 0.66, 0.10))
		_add_box(self, Vector3(2.2, 0.16, 0.42), p + Vector3(0, 10.0, 0), Color(0.80, 0.82, 0.78))
		for lamp_x in [-0.72, 0.0, 0.72]:
			_add_box(self, Vector3(0.54, 0.12, 0.32), p + Vector3(lamp_x, 9.86, 0), Color(0.92, 0.94, 0.88))
			var lamp := OmniLight3D.new()
			lamp.position = p + Vector3(lamp_x, 9.55, 0)
			lamp.light_color = Color(0.78, 0.86, 1.0)
			lamp.light_energy = 1.25
			lamp.omni_range = 17.0
			lamp.shadow_enabled = false
			add_child(lamp)

func _build_ship(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	_add_box(root, Vector3(22, 3.2, 48), Vector3(0, 1.8, 0), Color(0.045, 0.12, 0.20))
	_add_box(root, Vector3(18, 1.0, 34), Vector3(0, 4.0, 1), Color(0.48, 0.12, 0.08))
	# Container ship bridge, navigation deck and mast
	_add_box(root, Vector3(8.5, 5.8, 7.0), Vector3(0, 7.2, 17.0), Color(0.82, 0.84, 0.82))
	_add_box(root, Vector3(8.8, 0.45, 7.3), Vector3(0, 10.25, 17.0), Color(0.12, 0.17, 0.21))
	_add_box(root, Vector3(7.2, 1.65, 0.16), Vector3(0, 8.55, 13.42), Color(0.08, 0.22, 0.30))
	_add_box(root, Vector3(0.18, 1.35, 5.8), Vector3(-4.25, 8.55, 17.0), Color(0.08, 0.22, 0.30))
	_add_box(root, Vector3(0.18, 1.35, 5.8), Vector3(4.25, 8.55, 17.0), Color(0.08, 0.22, 0.30))
	_add_box(root, Vector3(0.22, 5.0, 0.22), Vector3(0, 12.8, 17.0), Color(0.72, 0.74, 0.72))
	_add_box(root, Vector3(2.8, 0.16, 0.16), Vector3(0, 14.9, 17.0), Color(0.72, 0.74, 0.72))
	_add_box(root, Vector3(0.22, 1.2, 0.22), Vector3(0, 15.5, 17.0), Color(0.86, 0.24, 0.12))
	_add_label(root, "CONTAINER VESSEL", Vector3(0, 5.8, 20.55), 0.48, Color.WHITE)
	_add_label(root, "MERATUS  |  CONTAINER SERVICE", Vector3(0, 5.35, 20.55), 0.22, Color(1.0, 0.82, 0.24))
	# Deck hatch markings
	for x in [-8.5, -4.5, 4.5, 8.5]:
		_add_box(root, Vector3(0.22, 0.12, 28.0), Vector3(x, 4.58, 0), Color(0.72, 0.73, 0.70))
	# Full lower deck: mixed shipping lines in two longitudinal rows.
	var ship_colors := [Color(0.04, 0.22, 0.48), Color(0.72, 0.28, 0.08), Color(0.08, 0.36, 0.30)]
	var ship_brands := ["MAERSK", "MERATUS", "ONE"]
	for i in range(6):
		var lower_color: Color = ship_colors[i % ship_colors.size()]
		_make_container(root, Vector3(-7.0 + float(i % 3) * 7.0, 4.6, -12.0 + float(i / 3) * 11.0), lower_color, ship_brands[i % ship_brands.size()])
	# Second tier on the aft half of the deck, leaving the bridge unobstructed.
	for i in range(4):
		var upper_color: Color = ship_colors[(i + 1) % ship_colors.size()]
		_make_container(root, Vector3(-3.5 + float(i % 2) * 7.0, 7.2, -12.0 + float(i / 2) * 11.0), upper_color, ship_brands[(i + 1) % ship_brands.size()])
	# Vessel hull name, draft marks, rescue craft and deck safety rails.
	_add_label(root, "MERATUS", Vector3(0, 2.15, 24.18), 0.72, Color(0.94, 0.95, 0.92))
	_add_label(root, "SEMARANG", Vector3(0, 1.65, 24.18), 0.26, Color(0.90, 0.78, 0.42))
	for x in [-9.2, 9.2]:
		_add_box(root, Vector3(0.16, 0.72, 0.16), Vector3(x, 5.1, 15.5), Color(0.78, 0.80, 0.77))
		_add_box(root, Vector3(0.16, 0.72, 0.16), Vector3(x, 5.1, 19.5), Color(0.78, 0.80, 0.77))
		_add_box(root, Vector3(0.16, 0.10, 4.2), Vector3(x, 5.45, 17.5), Color(0.78, 0.80, 0.77))
		_add_box(root, Vector3(2.4, 0.72, 1.05), Vector3(x * 0.76, 7.1, 12.0), Color(0.92, 0.55, 0.12))
		_add_box(root, Vector3(2.25, 0.18, 0.88), Vector3(x * 0.76, 7.55, 12.0), Color(0.88, 0.90, 0.86))
	for draft_y in [1.0, 1.5, 2.0, 2.5]:
		_add_box(root, Vector3(0.08, 0.045, 0.045), Vector3(-10.9, draft_y, 18.0), Color(0.88, 0.90, 0.86))
	# Bow rail, deck perimeter and mooring equipment.
	_add_box(root, Vector3(0.18, 0.55, 31.0), Vector3(-10.7, 5.0, -1.0), Color(0.72, 0.74, 0.72))
	_add_box(root, Vector3(0.18, 0.55, 31.0), Vector3(10.7, 5.0, -1.0), Color(0.72, 0.74, 0.72))
	for z in [-20.0, 22.0]:
		for x in [-7.5, 7.5]:
			_add_box(root, Vector3(0.75, 0.38, 0.75), Vector3(x, 5.0, z), Color(0.16, 0.18, 0.20))

func _add_label(parent: Node3D, text_value: String, pos: Vector3, size: float, color: Color, side_facing: float = 0.0) -> void:
	var label := Label3D.new()
	label.text = text_value
	label.position = pos
	# Keep signs fixed to their surfaces. Depth testing prevents distant signs
	# from bleeding through gates, RTG frames, containers, and the truck cab.
	label.font_size = maxi(12, int(64.0 * size))
	label.pixel_size = 0.010
	label.modulate = color
	label.outline_size = 8
	label.outline_modulate = Color(0.035, 0.055, 0.075, 0.96)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	if absf(side_facing) > 0.1:
		label.rotation.y = signf(side_facing) * PI * 0.5
	parent.add_child(label)
