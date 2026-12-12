class_name BoatVisual
extends Node3D

## Procedural ~11 m fractional sloop for teaching.
## Swept spreaders (crocette acquartierate), running backstays, no permanent backstay.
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

	var hull_mat := _mat(Color(0.94, 0.93, 0.90), 0.38)
	var deck_mat := _mat(Color(0.78, 0.68, 0.52), 0.78)
	var teak := _mat(Color(0.55, 0.38, 0.22), 0.72)
	var cabin_mat := _mat(Color(0.95, 0.96, 0.97), 0.42)
	var dark := _mat(Color(0.10, 0.14, 0.18), 0.55)
	var wood := _mat(Color(0.48, 0.28, 0.12), 0.55)
	var spar := _mat(Color(0.82, 0.84, 0.86), 0.28)
	spar.metallic = 0.15
	var sail_mat := _mat(Color(0.97, 0.96, 0.92), 0.85)
	sail_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var jib_mat := _mat(Color(0.90, 0.93, 0.96), 0.85)
	jib_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var line := _mat(Color(0.14, 0.14, 0.14), 0.55)
	var boot := _mat(Color(0.10, 0.26, 0.42), 0.35)
	var glass := _mat(Color(0.55, 0.68, 0.78), 0.15)
	glass.metallic = 0.35
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.55

	var hull := MeshInstance3D.new()
	hull.mesh = _hull_mesh()
	hull.material_override = hull_mat
	heel_root.add_child(hull)

	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(2.55, 0.07, 9.0)
	stripe.mesh = stripe_mesh
	stripe.material_override = boot
	stripe.position = Vector3(0.0, 0.1, 0.15)
	heel_root.add_child(stripe)

	var deck := MeshInstance3D.new()
	var deck_mesh := BoxMesh.new()
	deck_mesh.size = Vector3(2.85, 0.05, 8.8)
	deck.mesh = deck_mesh
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, 0.8, 0.1)
	heel_root.add_child(deck)

	# Cabin / coachroof with a little sheer and windows.
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.85, 0.58, 2.9)
	cabin.mesh = cabin_mesh
	cabin.material_override = cabin_mat
	cabin.position = Vector3(0.0, 1.12, -0.55)
	heel_root.add_child(cabin)
	for side in [-1.0, 1.0]:
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.04, 0.22, 1.6)
		win.mesh = wm
		win.material_override = glass
		win.position = Vector3(side * 0.94, 1.15, -0.5)
		heel_root.add_child(win)

	# Self-draining cockpit with coamings and benches (BenacoSail / Tofinou-like tiller boat).
	var cockpit := MeshInstance3D.new()
	var cockpit_mesh := BoxMesh.new()
	cockpit_mesh.size = Vector3(1.55, 0.12, 2.35)
	cockpit.mesh = cockpit_mesh
	cockpit.material_override = dark
	cockpit.position = Vector3(0.0, 0.58, 2.85)
	heel_root.add_child(cockpit)
	for side in [-1.0, 1.0]:
		var coam := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.14, 0.28, 2.4)
		coam.mesh = cm
		coam.material_override = teak
		coam.position = Vector3(side * 0.92, 0.92, 2.85)
		heel_root.add_child(coam)
		_bench(Vector3(side * 0.72, 0.82, 2.85), teak, Vector3(0.42, 0.07, 2.0))
	var aft_seat := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(1.7, 0.08, 0.42)
	aft_seat.mesh = am
	aft_seat.material_override = teak
	aft_seat.position = Vector3(0.0, 0.86, 4.05)
	heel_root.add_child(aft_seat)

	# Companionway and hatch.
	var hatch := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(0.7, 0.08, 1.1)
	hatch.mesh = hm
	hatch.material_override = _mat(Color(0.2, 0.22, 0.24), 0.35)
	hatch.position = Vector3(0.0, 1.42, 0.55)
	heel_root.add_child(hatch)

	# Winches near the cabin aft corners.
	for side in [-1.0, 1.0]:
		var winch := MeshInstance3D.new()
		var wmesh := CylinderMesh.new()
		wmesh.top_radius = 0.07
		wmesh.bottom_radius = 0.08
		wmesh.height = 0.12
		winch.mesh = wmesh
		winch.material_override = spar
		winch.position = Vector3(side * 0.85, 0.9, 1.15)
		heel_root.add_child(winch)

	var keel := MeshInstance3D.new()
	var keel_mesh := BoxMesh.new()
	keel_mesh.size = Vector3(0.14, 1.85, 1.7)
	keel.mesh = keel_mesh
	keel.material_override = dark
	keel.position = Vector3(0.0, -0.95, 0.15)
	heel_root.add_child(keel)

	var mast := MeshInstance3D.new()
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.04
	mast_mesh.bottom_radius = 0.075
	mast_mesh.height = 13.8
	mast.mesh = mast_mesh
	mast.material_override = spar
	mast.position = Vector3(0.0, 0.82 + 6.9, -0.75)
	heel_root.add_child(mast)

	# Two sets of swept spreaders (crocette acquartierate).
	_spreader(Vector3(0.0, 6.4, -0.75), 1.0, spar)
	_spreader(Vector3(0.0, 6.4, -0.75), -1.0, spar)
	_spreader(Vector3(0.0, 9.4, -0.75), 1.0, spar, 0.95)
	_spreader(Vector3(0.0, 9.4, -0.75), -1.0, spar, 0.95)

	# Fractional forestay and shrouds.
	_line(Vector3(0.0, 12.5, -0.75), Vector3(0.0, 0.9, -5.25), line)
	_line(Vector3(-1.2, 6.4, -0.4), Vector3(-1.2, 0.85, -0.55), line)
	_line(Vector3(1.2, 6.4, -0.4), Vector3(1.2, 0.85, -0.55), line)
	_line(Vector3(-1.0, 9.4, -0.45), Vector3(-1.15, 0.85, -0.35), line)
	_line(Vector3(1.0, 9.4, -0.45), Vector3(1.15, 0.85, -0.35), line)
	_line(Vector3(-0.08, 14.3, -0.75), Vector3(-1.25, 0.85, -0.35), line)
	_line(Vector3(0.08, 14.3, -0.75), Vector3(1.25, 0.85, -0.35), line)

	# Running backstays only (sartie volanti). No permanent backstay / patarazzo.
	backstay_p = _line(Vector3(0.0, 12.7, -0.65), Vector3(-1.1, 0.98, 4.35), line)
	backstay_s = _line(Vector3(0.0, 12.7, -0.65), Vector3(1.1, 0.98, 4.35), line)

	boom = Node3D.new()
	boom.name = "Boom"
	boom.position = Vector3(0.0, 2.2, -0.6)
	heel_root.add_child(boom)
	var boom_mesh_i := MeshInstance3D.new()
	var boom_mesh := CylinderMesh.new()
	boom_mesh.top_radius = 0.032
	boom_mesh.bottom_radius = 0.04
	boom_mesh.height = 4.25
	boom_mesh_i.mesh = boom_mesh
	boom_mesh_i.material_override = spar
	boom_mesh_i.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	boom_mesh_i.position = Vector3(0.0, 0.0, 2.1)
	boom.add_child(boom_mesh_i)
	# Vang hint.
	var vang := MeshInstance3D.new()
	var vm := CylinderMesh.new()
	vm.top_radius = 0.012
	vm.bottom_radius = 0.012
	vm.height = 1.35
	vang.mesh = vm
	vang.material_override = line
	vang.rotation_degrees = Vector3(35.0, 0.0, 0.0)
	vang.position = Vector3(0.0, -0.45, 0.75)
	boom.add_child(vang)

	main_sail = MeshInstance3D.new()
	main_sail.mesh = _sail_mesh(4.15, 10.6, 0.22)
	main_sail.material_override = sail_mat
	boom.add_child(main_sail)

	jib = Node3D.new()
	jib.name = "Jib"
	jib.position = Vector3(0.0, 1.05, -5.15)
	heel_root.add_child(jib)
	jib_sail = MeshInstance3D.new()
	jib_sail.mesh = _jib_mesh()
	jib_sail.material_override = jib_mat
	jib.add_child(jib_sail)

	tiller_pivot = Node3D.new()
	tiller_pivot.name = "TillerPivot"
	# Stock at the transom (specchio di poppa); free end reaches forward into the cockpit.
	tiller_pivot.position = Vector3(0.0, 0.98, 4.88)
	heel_root.add_child(tiller_pivot)
	var stock := MeshInstance3D.new()
	var stock_mesh := CylinderMesh.new()
	stock_mesh.top_radius = 0.03
	stock_mesh.bottom_radius = 0.035
	stock_mesh.height = 0.22
	stock.mesh = stock_mesh
	stock.material_override = spar
	stock.position = Vector3(0.0, 0.0, 0.0)
	tiller_pivot.add_child(stock)
	var tiller := MeshInstance3D.new()
	var tiller_mesh := CylinderMesh.new()
	tiller_mesh.top_radius = 0.016
	tiller_mesh.bottom_radius = 0.025
	tiller_mesh.height = 1.35
	tiller.mesh = tiller_mesh
	tiller.material_override = wood
	tiller.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	tiller.position = Vector3(0.0, 0.1, -0.66)
	tiller_pivot.add_child(tiller)
	var grip := MeshInstance3D.new()
	var grip_mesh := SphereMesh.new()
	grip_mesh.radius = 0.032
	grip_mesh.height = 0.065
	grip.mesh = grip_mesh
	grip.material_override = wood
	grip.position = Vector3(0.0, 0.22, -1.28)
	tiller_pivot.add_child(grip)

	rudder = Node3D.new()
	rudder.position = Vector3(0.0, 0.15, 0.08)
	tiller_pivot.add_child(rudder)
	var blade := MeshInstance3D.new()
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.05, 1.2, 0.48)
	blade.mesh = blade_mesh
	blade.material_override = dark
	blade.position = Vector3(0.0, -0.75, 0.2)
	rudder.add_child(blade)


func update_from(phys: BoatPhysicsScript, _dt: float) -> void:
	position = Vector3(phys.pos.x, 0.0, -phys.pos.y)
	rotation.y = -phys.heading
	heel_root.rotation.z = phys.heel

	# Same stock: tiller visual and rudder blade are linked. Input only sets phys.tiller.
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

	var windward_stbd := phys.windward_is_starboard()
	_set_runner(backstay_s, windward_stbd)
	_set_runner(backstay_p, not windward_stbd)


func tiller_grip_global() -> Vector3:
	return tiller_pivot.to_global(Vector3(0.0, 0.22, -1.28))


func _set_runner(node: MeshInstance3D, taut: bool) -> void:
	node.scale = Vector3(1.0 if taut else 0.65, 1.0, 1.0 if taut else 0.65)
	node.visible = true


func _bench(pos: Vector3, mat: Material, size: Vector3 = Vector3(0.38, 0.08, 1.8)) -> void:
	var b := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	b.mesh = mesh
	b.material_override = mat
	b.position = pos
	heel_root.add_child(b)


func _spreader(origin: Vector3, side: float, mat: Material, length: float = 1.25) -> void:
	var s := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.022
	mesh.bottom_radius = 0.028
	mesh.height = length
	s.mesh = mesh
	s.material_override = mat
	s.position = origin + Vector3(side * length * 0.42, 0.0, 0.2)
	s.rotation_degrees = Vector3(0.0, 0.0, side * -78.0)
	s.rotate_x(deg_to_rad(-20.0))
	heel_root.add_child(s)


func _line(a: Vector3, b: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	var length := a.distance_to(b)
	mesh.top_radius = 0.011
	mesh.bottom_radius = 0.011
	mesh.height = maxf(length, 0.01)
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var up := Vector3.UP
	var dir := (b - a).normalized()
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
	var stations := 20
	var rings: Array = []
	for i in stations:
		var t := float(i) / float(stations - 1)
		var z := lerpf(-5.6, 5.5, t)
		var beam: float
		if t < 0.16:
			beam = lerpf(0.06, 1.2, t / 0.16)
		elif t > 0.84:
			beam = lerpf(1.58, 1.2, (t - 0.84) / 0.16)
		else:
			beam = lerpf(1.2, 1.68, sin(((t - 0.16) / 0.68) * PI * 0.5))
		var sheer := lerpf(0.95, 0.78, t) + sin(t * PI) * 0.04
		var draft := lerpf(0.55, 1.05, clampf((t - 0.1) / 0.5, 0.0, 1.0))
		var ring: Array[Vector3] = []
		var segs := 10
		for k in segs + 1:
			var a := PI * float(k) / float(segs)
			var x := cos(a) * beam
			var y := sheer - sin(a) * draft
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
	var cols := 4
	var rows := 5
	for r in rows:
		for c in cols:
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)
			var v0 := float(r) / float(rows)
			var v1 := float(r + 1) / float(rows)
			var p00 := _main_point(u0, v0, foot, hoist, camber)
			var p10 := _main_point(u1, v0, foot, hoist, camber)
			var p01 := _main_point(u0, v1, foot, hoist, camber)
			var p11 := _main_point(u1, v1, foot, hoist, camber)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _main_point(u: float, v: float, foot: float, hoist: float, camber: float) -> Vector3:
	var z := lerpf(0.12, foot, u) * lerpf(0.15, 1.0, v)
	var y := lerpf(0.05, hoist, v)
	var x := camber * sin(u * PI) * sin(v * PI)
	return Vector3(x, y, z)


func _jib_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 3
	var rows := 4
	for r in rows:
		for c in cols:
			var u0 := float(c) / float(cols)
			var u1 := float(c + 1) / float(cols)
			var v0 := float(r) / float(rows)
			var v1 := float(r + 1) / float(rows)
			var p00 := _jib_point(u0, v0)
			var p10 := _jib_point(u1, v0)
			var p01 := _jib_point(u0, v1)
			var p11 := _jib_point(u1, v1)
			st.add_vertex(p00)
			st.add_vertex(p10)
			st.add_vertex(p11)
			st.add_vertex(p00)
			st.add_vertex(p11)
			st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _jib_point(u: float, v: float) -> Vector3:
	var z := lerpf(0.0, 4.4, u) * lerpf(0.2, 1.0, v)
	var y := lerpf(0.1, 10.7, v)
	var x := 0.18 * sin(u * PI) * sin(v * PI)
	return Vector3(x, y, z)
