extends Node3D
## 森・カフェ・光など、動かない世界を組み立てる

const PATHS := [[Vector2(0, -2), Vector2(0, 7)], [Vector2(0, 7), Vector2(-9, 10)], [Vector2(-9, 10), Vector2(-15, 9)], [Vector2(-9, 10), Vector2(-10, 17)], [Vector2(0, 7), Vector2(8, 10)], [Vector2(8, 10), Vector2(14, 7)], [Vector2(8, 10), Vector2(11, 17)], [Vector2(0, 7), Vector2(1, 20)]]
const CAFE := Vector3(0, 0, -6.5)
const COUNTER := Vector3(-2.6, 0, -1.9)
const TABLE := Vector3(3.3, 0, -1.6)
const HALF := Vector2(18.5, 14.0)   ## 歩ける広さ（中心は CENTER）
const CENTER := Vector2(0, 9.5)

var keep_clear: Array[Vector2] = []
var fox: Node3D

static func model(n: String) -> Node3D:
	return (load("res://models/%s.glb" % n) as PackedScene).instantiate()

static func find_mesh(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D: return n
	for c in n.get_children():
		var m := find_mesh(c)
		if m: return m
	return null

func build(clear: Array[Vector2]) -> void:
	keep_clear = clear
	_sky()
	_ground()
	_cafe()
	_forest()
	_fireflies()

func _sky() -> void:
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.10, 0.17)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.56, 0.60, 0.78)
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.0
	e.glow_enabled = true
	e.glow_intensity = 0.7
	e.glow_bloom = 0.05
	e.glow_hdr_threshold = 1.0
	e.fog_enabled = true
	e.fog_light_color = Color(0.09, 0.19, 0.28)
	e.fog_density = 0.012
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.04
	var w := WorldEnvironment.new()
	w.environment = e
	add_child(w)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-52, 38, 0)
	moon.light_color = Color(0.80, 0.86, 1.0)
	moon.light_energy = 0.6
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 42.0
	moon.shadow_blur = 1.5
	add_child(moon)

func _ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 90)
	mi.mesh = pm
	mi.position = Vector3(0, 0, 8)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/ground.gdshader")
	var s := PackedVector4Array()
	for p in PATHS: s.append(Vector4(p[0].x, p[0].y, p[1].x, p[1].y))
	sm.set_shader_parameter("seg", s)
	sm.set_shader_parameter("seg_count", PATHS.size())
	mi.material_override = sm
	add_child(mi)

func _cafe() -> void:
	var place := func(n: String, p: Vector3, r := 0.0) -> Node3D:
		var m := model(n)
		m.position = p
		m.rotation.y = r
		add_child(m)
		return m
	place.call("cafe", CAFE)
	place.call("counter", COUNTER)
	place.call("table", TABLE)
	place.call("stool", TABLE + Vector3(0, 0, -1.15))
	fox = place.call("fox", TABLE + Vector3(0, 0.3, -1.1))
	for p in [Vector3(-5.6, 0, 1.0), Vector3(5.9, 0, 0.6), Vector3(-1.7, 0, 6.0), Vector3(-8.3, 0, 8.0), Vector3(7.6, 0, 8.3), Vector3(2.6, 0, 14.0)]:
		place.call("lantern", p, PI if p.x > 0 else 0.0)
		_lamp(p + Vector3(-0.4 if p.x > 0 else 0.4, 1.6, 0), Color(1.0, 0.64, 0.30), 1.5, 6.5)
	for x in [-7.4, -5.5, 5.5, 7.4]: place.call("fence", Vector3(x, 0, 2.6))
	_lamp(CAFE + Vector3(0, 2.2, 1.6), Color(1.0, 0.70, 0.38), 1.7, 8.5)
	_lamp(COUNTER + Vector3(0, 2.3, 1.0), Color(1.0, 0.72, 0.42), 0.9, 5.5)
	_lamp(TABLE + Vector3(0, 2.4, 0.6), Color(1.0, 0.72, 0.42), 0.9, 5.5)
	_solid(CAFE + Vector3(0, 1.5, 0), Vector3(6.6, 3, 4.8))
	_solid(COUNTER + Vector3(0, 0.6, -0.3), Vector3(3.4, 1.4, 1.6))
	_solid(TABLE + Vector3(0, 0.6, -0.5), Vector3(1.4, 1.4, 2.2))

func _lamp(p: Vector3, c: Color, e: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	add_child(l)

func _solid(p: Vector3, s: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var x := BoxShape3D.new()
	x.size = s
	c.shape = x
	b.position = p
	b.add_child(c)
	add_child(b)

static func path_dist(p: Vector2) -> float:
	var d := 1e6
	for s in PATHS: d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, s[0], s[1])))
	return d

func _free(p: Vector2, r: float) -> bool:
	if path_dist(p) < r: return false
	if absf(p.x) < 8.2 and p.y > -10.0 and p.y < 3.2: return false
	for k in keep_clear:
		if p.distance_to(k) < 2.4: return false
	return true

func _forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261229
	var spots := {"pine": [], "roundtree": [], "rock": [], "lampshroom": []}
	var used: Array[Vector2] = []
	for i in 2600:
		var p := Vector2(rng.randf_range(-31, 31), rng.randf_range(-19, 36))
		var o := (p - CENTER).abs() - HALF
		var outside := maxf(o.x, o.y)
		if not _free(p, 2.0): continue
		if outside < 0.0 and rng.randf() > 0.16: continue
		var ok := true
		for u in used:
			if u.distance_to(p) < (1.75 if outside > 0.0 else 2.5): ok = false; break
		if not ok: continue
		used.append(p)
		var r := rng.randf()
		var kind := "pine" if r < 0.58 else "roundtree"
		if outside < 0.0 and r > 0.80: kind = "rock"
		if outside < 0.0 and r > 0.89: kind = "lampshroom"
		var sc := rng.randf_range(0.85, 1.35) if kind != "lampshroom" else rng.randf_range(0.8, 1.2)
		spots[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc), Vector3(p.x, 0, p.y)))
	var body := StaticBody3D.new()
	add_child(body)
	for k in spots:
		_scatter(k, spots[k], 0.03 if k != "rock" else 0.0)
		for t: Transform3D in spots[k]:
			var c := CollisionShape3D.new()
			var s := CylinderShape3D.new()
			s.radius = {"pine": 0.4, "roundtree": 0.4, "rock": 0.6, "lampshroom": 0.35}[k]
			s.height = 2.0
			c.shape = s
			c.position = t.origin + Vector3.UP
			body.add_child(c)
	var grass := []
	for i in 1500:
		var p := Vector2(rng.randf_range(-22, 22), rng.randf_range(-3, 26))
		if path_dist(p) < 1.3 or (absf(p.x) < 5.0 and p.y < 0.6): continue
		grass.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.25)), Vector3(p.x, 0, p.y)))
	_scatter("grass", grass, 0.25)

func _scatter(n: String, list: Array, sway: float) -> void:
	if list.is_empty(): return
	var src := model(n)
	var mesh: Mesh = find_mesh(src).mesh.duplicate()
	src.free()
	for i in mesh.get_surface_count():
		var old := mesh.surface_get_material(i) as BaseMaterial3D
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/foliage.gdshader")
		sm.set_shader_parameter("color", old.albedo_color)
		sm.set_shader_parameter("sway", sway)
		if old.emission_enabled: sm.set_shader_parameter("emit", old.emission)
		mesh.surface_set_material(i, sm)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	for i in list.size(): mm.set_instance_transform(i, list[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if n == "grass": mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

static func glow_material(c: Color) -> StandardMaterial3D:
	var g := GradientTexture2D.new()
	g.width = 64; g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.28), Color(1, 1, 1, 0)])
	g.gradient = gr
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = g
	m.albedo_color = c
	m.disable_fog = true
	return m

func _fireflies() -> void:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(19, 1.0, 13)
	p.position = Vector3(0, 1.5, 10)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(1, 0.3, 0.4)
	p.spread = 180.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.5
	var c := Curve.new()
	c.add_point(Vector2(0, 0)); c.add_point(Vector2(0.3, 1)); c.add_point(Vector2(0.6, 0.35)); c.add_point(Vector2(0.8, 1)); c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	var q := QuadMesh.new()
	q.size = Vector2(0.26, 0.26)
	var m := glow_material(Color(0.85, 1.0, 0.45))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	add_child(p)
