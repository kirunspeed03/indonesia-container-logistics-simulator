extends SceneTree

const MAIN_SCENE := "res://scenes/Main.tscn"

func _initialize() -> void:
	call_deferred("_run_test")

func _save_view(camera: Camera3D, truck: Node3D, local_position: Vector3, look_target: Vector3, file_path: String) -> bool:
	camera.global_position = truck.to_global(local_position)
	camera.look_at(truck.to_global(look_target), Vector3.UP)
	for i in range(12):
		await process_frame
	var image := get_root().get_texture().get_image()
	if image == null or image.is_empty():
		push_error("SMOKE TEST FAILED: empty rendered image for " + file_path)
		return false
	var err := image.save_png(file_path)
	if err != OK:
		push_error("SMOKE TEST FAILED: could not save " + file_path)
		return false
	print("SCREENSHOT: " + file_path)
	return true

func _run_test() -> void:
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		push_error("SMOKE TEST FAILED: Main.tscn could not be loaded.")
		quit(1)
		return
	var scene := packed.instantiate()
	if scene == null:
		push_error("SMOKE TEST FAILED: Main.tscn could not be instantiated.")
		quit(1)
		return
	root.add_child(scene)
	for i in range(45):
		await process_frame
	var camera := get_root().get_camera_3d()
	if camera == null or not camera.current:
		push_error("SMOKE TEST FAILED: no active Camera3D after scene startup.")
		quit(1)
		return
	var truck := scene.get_node_or_null("truck") as Node3D
	if truck == null:
		push_error("SMOKE TEST FAILED: truck node was not created.")
		quit(1)
		return
	if scene.get_child_count() < 4:
		push_error("SMOKE TEST FAILED: environment and vehicle nodes were not created.")
		quit(1)
		return
	# Move the inspection vehicle to the open access road, load a real cargo object,
	# and keep the garage facade out of the vehicle screenshots.
	scene.set_process(false)
	truck.position = Vector3(0, 0, -8)
	scene.set("cargo_loaded", true)
	scene.set("mission_step", 2)
	scene.call("_attach_container")
	scene.call("_update_hud")
	for i in range(100):
		await process_frame
	if not await _save_view(camera, truck, Vector3(9.0, 5.2, 8.0), Vector3(0.0, 1.8, 0.0), "build/runtime-rear.png"):
		quit(1)
		return
	if not await _save_view(camera, truck, Vector3(-9.0, 4.2, -2.8), Vector3(0.0, 1.9, -0.55), "build/runtime-side.png"):
		quit(1)
		return
	if not await _save_view(camera, truck, Vector3(0.0, 4.5, -10.5), Vector3(0.0, 1.8, 2.0), "build/runtime-front.png"):
		quit(1)
		return
	# Freeze gameplay camera follow and capture the port/ship composition.
	scene.set_process(false)
	camera.global_position = Vector3(25, 22, -35)
	camera.look_at(Vector3(25, 5, -70), Vector3.UP)
	for i in range(12):
		await process_frame
	var port_image := get_root().get_texture().get_image()
	if port_image == null or port_image.is_empty() or port_image.save_png("build/runtime-port.png") != OK:
		push_error("SMOKE TEST FAILED: could not save port screenshot.")
		quit(1)
		return
	print("SCREENSHOT: build/runtime-port.png")
	if not await _save_view(camera, truck, Vector3(20.0, 17.0, -35.0), Vector3(4.0, 7.0, -42.0), "build/runtime-rtg.png"):
		quit(1)
		return
	if not await _save_view(camera, truck, Vector3(0.0, 12.0, -104.0), Vector3(0.0, 4.5, -120.0), "build/runtime-warehouse.png"):
		quit(1)
		return
	print("SMOKE TEST PASSED: active camera, scene objects, and six rendered viewpoints.")
	quit(0)
