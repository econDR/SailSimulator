extends Node3D

## Preload script classes so a fresh clone works before Godot writes .godot class cache.
const BoatPhysicsScript := preload("res://scripts/boat_physics.gd")
const BoatVisualScript := preload("res://scripts/boat_visual.gd")
const HelmHudScript := preload("res://scripts/hud.gd")
const ScenariosScript := preload("res://scripts/scenarios.gd")
const WorldEnvScript := preload("res://scripts/world_env.gd")

var phys = BoatPhysicsScript.new()
var boat
var hud
var camera: Camera3D
var hands: Node3D
var scenarios: Array[Dictionary] = []
var scenario_index := 0
var scenario_time := 0.0
var seat_x := 0.62
var help_on := true
var dragging := false


func _ready() -> void:
	scenarios = ScenariosScript.all()
	var world = WorldEnvScript.new()
	world.build()
	add_child(world)

	boat = BoatVisualScript.new()
	boat.build()
	add_child(boat)

	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.05
	camera.current = true
	boat.heel_root.add_child(camera)

	hands = Node3D.new()
	camera.add_child(hands)
	_make_hand(Vector3(-0.16, -0.28, -0.55), Color(0.86, 0.68, 0.52))
	_make_hand(Vector3(0.16, -0.30, -0.58), Color(0.84, 0.66, 0.50))
	var tiller_view := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.016
	tm.bottom_radius = 0.02
	tm.height = 0.7
	tiller_view.mesh = tm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.42, 0.26, 0.13)
	tiller_view.material_override = wood
	tiller_view.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	tiller_view.position = Vector3(0.0, -0.32, -0.72)
	tiller_view.name = "TillerView"
	hands.add_child(tiller_view)

	hud = HelmHudScript.new()
	hud.build()
	add_child(hud)

	_load_scenario(0)

	if OS.get_environment("SAILSIM_CAPTURE") == "1":
		_capture_later()


func _make_hand(pos: Vector3, color: Color) -> void:
	var arm := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.035
	mesh.height = 0.28
	arm.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	arm.material_override = mat
	arm.position = pos
	arm.rotation_degrees = Vector3(70.0, 0.0, 0.0)
	hands.add_child(arm)
	var palm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.045
	sm.height = 0.09
	palm.mesh = sm
	palm.material_override = mat
	palm.position = pos + Vector3(0.0, -0.02, -0.12)
	hands.add_child(palm)


func _load_scenario(i: int) -> void:
	scenario_index = clampi(i, 0, scenarios.size() - 1)
	phys.apply_scenario(scenarios[scenario_index])
	scenario_time = 0.0
	seat_x = 0.62 if phys.windward_is_starboard() else -0.62


func _physics_process(dt: float) -> void:
	_read_helm(dt)
	scenario_time += dt
	var sc: Dictionary = scenarios[scenario_index]
	if float(sc.current_change_s) > 0.0 and scenario_time > float(sc.current_change_s):
		phys.current = phys.current.lerp(sc.current_later, clampf(dt * 0.15, 0.0, 1.0))
	phys.step(dt)

	var want := 0.62 if phys.windward_is_starboard() else -0.62
	if absf(phys.awa) < deg_to_rad(10.0):
		want = seat_x
	seat_x = lerpf(seat_x, want, clampf(dt * 1.8, 0.0, 1.0))

	boat.update_from(phys, dt)
	camera.position = Vector3(seat_x, 1.55, 3.15)
	camera.rotation_degrees = Vector3(-8.0, 0.0, rad_to_deg(-phys.heel) * 0.15)
	hands.position.x = phys.tiller * 0.55
	hands.rotation.y = -phys.tiller * 0.35

	hud.refresh(phys, str(sc.name), scenarios, scenario_index)


func _read_helm(dt: float) -> void:
	var rate := deg_to_rad(28.0) * dt
	var holding := dragging
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		phys.set_tiller_input(-rate)
		holding = true
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		phys.set_tiller_input(rate)
		holding = true
	if Input.is_key_pressed(KEY_SPACE):
		holding = true
	if Input.get_connected_joypads().size() > 0:
		var ax := Input.get_joy_axis(0, JOY_AXIS_LEFT_X)
		if absf(ax) > 0.12:
			phys.set_tiller_input(ax * rate * 1.4)
			holding = true
	phys.helm_held = holding
	if Input.is_key_pressed(KEY_F):
		phys.set_throttle(0.7)
	if Input.is_key_pressed(KEY_B):
		phys.set_throttle(-0.85)
	if Input.is_key_pressed(KEY_N):
		phys.engine = true
		phys.throttle = 0.0
	if Input.is_key_pressed(KEY_Q):
		phys.nudge_main(0.35 * dt)
	if Input.is_key_pressed(KEY_E):
		phys.nudge_main(-0.35 * dt)
	if Input.is_key_pressed(KEY_Z):
		phys.nudge_jib(0.35 * dt)
	if Input.is_key_pressed(KEY_C):
		phys.nudge_jib(-0.35 * dt)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k := event as InputEventKey
		if k.keycode >= KEY_1 and k.keycode <= KEY_9:
			_load_scenario(k.keycode - KEY_1)
		elif k.keycode == KEY_0:
			_load_scenario(9)
		elif k.keycode == KEY_R:
			_load_scenario(scenario_index)
		elif k.keycode == KEY_H:
			help_on = not help_on
			hud.set_help_visible(help_on)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			dragging = mb.pressed
	elif event is InputEventMouseMotion and dragging:
		var mm := event as InputEventMouseMotion
		phys.set_tiller_input(mm.relative.x * 0.004)


func _capture_later() -> void:
	await get_tree().create_timer(2.4).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := OS.get_environment("SAILSIM_CAPTURE_PATH")
	if path == "":
		path = "/tmp/sailsim-capture.png"
	img.save_png(path)
	get_tree().quit()
