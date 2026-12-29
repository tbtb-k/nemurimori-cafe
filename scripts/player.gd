extends CharacterBody3D
## 主人公（カフェの店主）

const World = preload("res://scripts/world.gd")
const SPEED := 5.2
var active := false
var bot_dir := Vector2.ZERO      ## 自動テスト用
var knock := Vector3.ZERO
var safe_time := 0.0             ## ぶつかった直後の無敵時間
var _t := 0.0
var _model: Node3D
var _parts := {}
var _carry: Node3D

func _ready() -> void:
	_model = World.model("player")
	add_child(_model)
	for n in ["body", "head", "armL", "armR", "footL", "footR"]:
		var p := _model.find_child(n, true, false) as Node3D
		_parts[n] = [p, p.position]
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.32; s.height = 1.3
	c.shape = s
	c.position.y = 0.66
	add_child(c)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING

func face(angle: float) -> void:
	_model.rotation.y = angle

func carry(m: Node3D) -> void:
	if _carry: _carry.queue_free()
	_carry = m
	if m:
		add_child(m)
		m.scale = Vector3.ONE * 0.75

func _physics_process(d: float) -> void:
	safe_time = maxf(0.0, safe_time - d)
	var v := Vector2.ZERO
	if active:
		v = Input.get_vector("left", "right", "up", "down")
		if bot_dir != Vector2.ZERO: v = bot_dir.limit_length(1.0)
	var target := Vector3(v.x, 0, v.y) * SPEED
	velocity = velocity.move_toward(target, d * 38.0)
	velocity += knock
	knock = Vector3.ZERO
	velocity.y = 0
	move_and_slide()
	var half := World.HALF - Vector2(0.5, 0.5)
	position.x = clampf(position.x, World.CENTER.x - half.x, World.CENTER.x + half.x)
	position.z = clampf(position.z, -3.6, World.CENTER.y + half.y)
	position.y = 0
	RenderingServer.global_shader_parameter_set("player_pos", global_position)
	var sp := Vector2(velocity.x, velocity.z).length()
	if v.length() > 0.1: _model.rotation.y = lerp_angle(_model.rotation.y, atan2(v.x, v.y), 1.0 - exp(-14.0 * d))
	_animate(d, clampf(sp / SPEED, 0.0, 1.0))
	visible = safe_time <= 0.0 or fmod(safe_time, 0.2) > 0.08

func _animate(d: float, run: float) -> void:
	_t += d * (3.0 + 9.0 * run)
	var s := sin(_t) * run
	var bob := absf(cos(_t)) * 0.07 * run + sin(_t * 0.8) * 0.012 * (1.0 - run)
	for n in ["body", "head", "armL", "armR"]: _parts[n][0].position.y = _parts[n][1].y + bob
	_parts["head"][0].rotation.z = sin(_t) * 0.05 * run
	_parts["head"][0].rotation.x = 0.06 * run
	for k in [["footL", 1.0], ["footR", -1.0]]:
		var f: Node3D = _parts[k[0]][0]
		f.position = _parts[k[0]][1] + Vector3(0, maxf(0.0, cos(_t) * k[1]) * 0.12 * run, 0)
		f.rotation.x = -s * k[1] * 0.9
	if _carry:
		_parts["armL"][0].rotation.x = -1.35; _parts["armR"][0].rotation.x = -1.35
		_carry.position = Vector3(0, 0.62 + bob, 0) + _model.basis.z * 0.52
		_carry.rotation.y = _model.rotation.y
	else:
		_parts["armL"][0].rotation.x = s * 0.9; _parts["armR"][0].rotation.x = -s * 0.9
