class_name BoatVisual
extends Node3D

## Procedural 11 m sloop: fractional rig, swept spreaders, running backstays, no backstay.
const BoatPhysicsScript := preload("res://scripts/boat_physics.gd")

var tiller_pivot: Node3D
var boom: Node3D
var main_sail: MeshInstance3D
var jib: Node3D
var jib_sail: MeshInstance3D
var backstay_p: MeshInstance3D
var backstay_s: MeshInstance3D
var rudder: Node3D
var heel_root: Node3D


func build() -> void:
	heel_root = Node3D.new()
	heel_root.name = "HeelRoot"
	add_child(heel_root)

	var hull_mat := _mat(Color(0.93, 0.91, 0.86), 0.45)
	var deck_mat := _mat(Color(0.72, 0.62, 0.46), 0.7)
	var cabin_mat := _mat(Color(0.90, 0.92, 0.93), 0.5)
	var dark := _mat(Color(0.12, 0.16, 0.20), 0.55)
	var wood := _mat(Color(0.45, 0.28, 0.14), 0.6)
	var spar := _mat(Color(0.78, 0.80, 0.82), 0.35)
	var sail_mat := _mat(Color(0.96, 0.95, 0.90), 0.8)
	sail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var jib_mat := _mat(Color(0.86, 0.90, 0.94), 0.8)
	jib_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line := _mat(Color(0.18, 0.18, 0.18), 0.6)
	var boot := _mat(Color(0.12, 0.28, 0.46), 0.4)

	var hull := MeshInstance3D.new()
	hull.mesh = _hull_mesh()
	hull.material_override = hull_mat
	heel_root.add_child(hull)

	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(2.4, 0.08, 8.6)
	stripe.mesh = stripe_mesh
	stripe.material_override = boot
	stripe.position = Vector3(0.0, 0.08, 0.2)
	heel_root.add_child(stripe)

	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(2.7, 0.06, 8.4)
	deck.mesh = deck_mesh
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, 0.78, 0.15)
	heel_root.add_child(deck)

	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.7, 0.55, 2.6)
	cabin.mesh = cabin_mesh
	cabin.material_override = cabin_mat
	cabin.position = Vector3(0.0, 1.08, -0.4)
	heel_root.add_child(cabin)

	var cockpit := MeshInstance3D.new()
	var cockpit_mesh := BoxMesh.new()
	cockpit_mesh.size = Vector3(1.7, 0.08, 2.2)
	cockpit.mesh = cockpit_mesh
	cockpit.material_override = dark
	cockpit.position = Vector3(0.0, 0.62, 2.7)
	heel_root.add_child(cockpit)

	_bench(Vector3(-0.78, 0.78, 2.7), deck_mat)
	_bench(Vector3(0.78, 0.78, 2.7), deck_mat)

	var keel := MeshInstance3D.new()
	var keel_mesh := BoxMesh.new()
	keel_mesh.size = Vector3(0.12, 1.7, 1.5)
	keel.mesh = keel_mesh
	keel.material_override = dark
	keel.position = Vector3(0.0, -0.85, 0.2)
	heel_root.add_child(keel)

	var mast := MeshInstance3D.new()
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.045
	mast_mesh.bottom_radius = 0.07
	mast_mesh.height = 13.6
	mast.mesh = mast_mesh
	mast.material_override = spar
	mast.position = Vector3(0.0, 0.82 + 6.8, -0.7)
	heel_root.add_child(mast)

	# One set of spreaders, swept aft (crocette acquartierate).
	_spreader(Vector3(0.0, 7.1, -0.7), 1.0, spar)
	_spreader(Vector3(0.0, 7.1, -0.7), -1.0, spar)

	_line(Vector3(0.0, 12.4, -0.7), Vector3(0.0, 0.9, -5.15), line) # forestay, fractional
	_line(Vector3(-1.15, 7.1, -0.35), Vector3(-1.15, 0.85, -0.55), line)
	_line(Vector3(1.15, 7.1, -0.35), Vector3(1.15, 0.85, -0.55), line)
	_line(Vector3(-0.08, 14.2, -0.7), Vector3(-1.2, 0.85, -0.4), line)
	_line(Vector3(0.08, 14.2, -0.7), Vector3(1.2, 0.85, -0.4), line)

	# Running backstays only. No permanent backstay / patarazzo.
	backstay_p = _line(Vector3(0.0, 12.6, -0.62), Vector3(-1.05, 0.95, 4.3), line)
	backstay_s = _line(Vector3(0.0, 12.6, -0.62), Vector3(1.05, 0.95, 4.3), line)

	boom = Node3D.new()
	boom.name = "Boom"
	boom.position = Vector3(0.0, 2.15, -0.55)
	heel_root.add_child(boom)
	var boom_mesh_i := MeshInstance3D.new()
	var boom_mesh := CylinderMesh.new()
	boom_mesh.top_radius = 0.035
	boom_mesh.bottom_radius = 0.04
	boom_mesh.height = 4.15
	boom_mesh_i.mesh = boom_mesh
	boom_mesh_i.material_override = spar
	boom_mesh_i.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	boom_mesh_i.position = Vector3(0.0, 0.0, 2.05)
	boom.add_child(boom_mesh_i)

	main_sail = MeshInstance3D.new()
	main_sail.mesh = _sail_mesh(4.0, 10.4, 0.18)
	main_sail.material_override = sail_mat
	boom.add_child(main_sail)

	jib = Node3D.new()
	jib.name = "Jib"
	jib.position = Vector3(0.0, 1.05, -5.05)
	heel_root.add_child(jib)
	jib_sail = MeshInstance3D.new()
	jib_sail.mesh = _jib_mesh()
	jib_sail.material_override = jib_mat
	jib.add_child(jib_sail)

	tiller_pivot = Node3D.new()
	tiller_pivot.name = "TillerPivot"
	tiller_pivot.position = Vector3(0.0, 0.95, 4.55)
	heel_root.add_child(tiller_pivot)
	var tiller := MeshInstance3D.new()
	var tiller_mesh := CylinderMesh.new()
	tiller_mesh.top_radius = 0.018
	tiller_mesh.bottom_radius = 0.024
	tiller_mesh.height = 1.25
	tiller.mesh = tiller_mesh
	tiller.material_override = wood
	tiller.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	tiller.position = Vector3(0.0, 0.08, -0.62)
	tiller_pivot.add_child(tiller)
	var grip := MeshInstance3D.new()
	var grip_mesh := SphereMesh.new()
	grip_mesh.radius = 0.035
	grip_mesh.height = 0.07
	grip.mesh = grip_mesh
	grip.material_override = wood
	grip.position = Vector3(0.0, 0.2, -1.2)
	tiller_pivot.add_child(grip)

	rudder = Node3D.new()
	rudder.position = Vector3(0.0, 0.2, 0.05)
	tiller_pivot.add_child(rudder)
	var blade := MeshInstance3D.new()
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.06, 1.15, 0.42)
	blade.mesh = blade_mesh
	blade.material_override = dark
	blade.position = Vector3(0.0, -0.7, 0.18)
	rudder.add_child(blade)


func update_from(phys: BoatPhysicsScript, dt: float) -> void:
	position = Vector3(phys.pos.x, 0.0, -phys.pos.y)
	rotation.y = -phys.heading
	heel_root.rotation.z = phys.heel

	# Same stock rotation moves the tiller and the rudder blade to opposite sides.
	tiller_pivot.rotation.y = -phys.tiller

	var side := phys.sail_side()
	var boom_ang := deg_to_rad(lerpf(5.0, 82.0, phys.main_sheet)) * signf(side if absf(side) > 0.01 else -1.0)
	boom.rotation.y = boom_ang
	var flutter := 0.0
	if phys.main_luff:
		flutter = sin(Time.get_ticks_msec() * 0.02) * 0.08
	main_sail.rotation.y = flutter
	main_sail.scale = Vector3(1.0, 1.0, 1.0 if not phys.main_luff else 0.96)

	var jib_ang := deg_to_rad(lerpf(6.0, 74.0, phys.jib_sheet)) * signf(side if absf(side) > 0.01 else -1.0)
	jib.rotation.y = jib_ang
	if phys.jib_luff:
		jib_sail.rotation.y = sin(Time.get_ticks_msec() * 0.024) * 0.1
	else:
		jib_sail.rotation.y = 0.0

	# Windward runner taut, leeward runner eased (slightly thinner / lower).
	var windward_stbd := phys.windward_is_starboard()
	_set_runner(backstay_s, windward_stbd)
	_set_runner(backstay_p, not windward_stbd)


func tiller_grip_global() -> Vector3:
	return tiller_pivot.to_global(Vector3(0.0, 0.2, -1.2))


func _set_runner(node: MeshInstance3D, taut: bool) -> void:
	node.scale = Vector3(1.0 if taut else 0.7, 1.0, 1.0 if taut else 0.7)


func _bench(pos: Vector3, mat: Material) -> void:
	var b := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.38, 0.08, 1.8)
	b.mesh = mesh
	b.material_override = mat
	b.position = pos
	heel_root.add_child(b)


func _spreader(origin: Vector3, side: float, mat: Material) -> void:
	var s := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.03
	mesh.height = 1.25
	s.mesh = mesh
	s.material_override = mat
	s.position = origin + Vector3(side * 0.55, 0.0, 0.18)
	s.rotation_degrees = Vector3(0.0, 0.0, side * -78.0)
	s.rotate_x(deg_to_rad(-18.0))
	heel_root.add_child(s)


func _line(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	var length := a.distance_to(b)
	mesh.top_radius = 0.012
	mesh.bottom_radius = 0.012
	mesh.height = length
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var dir := (b - a).normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.98:
		up = Vector3.FORWARD
	mi.look_at_from_position(mi.position, b, up)
	mi.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	heel_root.add_child(mi)
	return mi


func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _hull_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stations := 16
	var rings: Array = []
	for i in stations:
		var t := float(i) / float(stations - 1)
		var z := lerpf(-5.5, 5.4, t)
		var beam: float
		if t < 0.18:
			beam = lerpf(0.08, 1.15, t / 0.18)
		elif t > 0.82:
			beam = lerpf(1.55, 1.25, (t - 0.82) / 0.18)
		else:
			beam = lerpf(1.15, 1.62, (t - 0.18) / 0.64)
		var ring: Array[Vector3] = []
		var segs := 8
		for k in segs + 1:
			var a := PI * float(k) / float(segs)
			var x := cos(a) * beam
			var y := 0.82 - sin(a) * 0.95
			ring.append(Vector3(x, y, z))
		rings.append(ring)
	for i in stations - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for k in r0.size() - 1:
			var a: Vector3 = r0[k]
			var b: Vector3 = r0[k + 1]
			var c: Vector3 = r1[k]
			var d: Vector3 = r1[k + 1]
			st.add_vertex(a)
			st.add_vertex(c)
			st.add_vertex(b)
			st.add_vertex(b)
			st.add_vertex(c)
			st.add_vertex(d)
	st.generate_normals()
	return st.commit()


func _sail_mesh(foot: float, hoist: float, camber: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var a := Vector3(0.0, 0.05, 0.12)
	var b := Vector3(camber, 0.15, foot)
	var c := Vector3(0.0, hoist, 0.2)
	var d := Vector3(camber * 0.4, hoist * 0.45, foot * 0.45)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(d)
	st.add_vertex(a)
	st.add_vertex(d)
	st.add_vertex(c)
	st.add_vertex(b)
	st.add_vertex(c)
	st.add_vertex(d)
	st.generate_normals()
	return st.commit()


func _jib_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.add_vertex(Vector3(0.0, 0.1, 0.0))
	st.add_vertex(Vector3(0.15, 0.2, 4.3))
	st.add_vertex(Vector3(0.0, 10.6, 4.15))
	st.generate_normals()
	return st.commit()
