extends Node3D
## ねぼけキノコ：ふらふら歩き、近づくと追いかけてくる。ぶつかると食材を1つ落とす

signal bumped(from: Vector3)
const World = preload("res://scripts/world.gd")
var home := Vector3.ZERO
var player: CharacterBody3D
var _goal := Vector3.ZERO
var _t := 0.0
var _rest := 0.0
var _dizzy := 0.0             ## ぶつかった後、しばらく動けない
var _model: Node3D
var _mark: Label3D
var _rng := RandomNumberGenerator.new()

func setup(h: Vector3, p: CharacterBody3D, sd: int) -> void:
	home = h; position = h; _goal = h; player = p
	_rng.seed = sd
	_model = World.model("mushroom")
	_model.scale = Vector3.ONE * 1.25
	add_child(_model)
	_mark = Label3D.new()
	_mark.text = "Zzz"
	_mark.font = load("res://fonts/MPLUSRounded1c-Bold.ttf")
	_mark.font_size = 64
	_mark.outline_size = 16
	_mark.pixel_size = 0.006
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.position.y = 1.75
	_mark.no_depth_test = true    # 木のうしろにいても見えるように
	add_child(_mark)

func _physics_process(d: float) -> void:
	_t += d
	_dizzy = maxf(0.0, _dizzy - d)
	var to := player.position - position
	to.y = 0
	var chase: bool = player.active and player.safe_time <= 0.0 and to.length() < 3.4 and player.position.distance_to(home) < 7.0 and _dizzy <= 0.0
	var dir := Vector3.ZERO
	var speed := 1.1
	if chase:
		dir = to.normalized(); speed = 2.7
		if to.length() < 0.85:
			bumped.emit(position)
			_dizzy = 3.0
			_rest = 3.0
	else:
		_rest -= d
		if position.distance_to(_goal) < 0.3 and _rest <= 0.0:
			var a := _rng.randf() * TAU
			_goal = home + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.8, 2.6)
			_rest = _rng.randf_range(0.5, 1.8)
		if _rest <= 0.0: dir = (_goal - position).normalized()
	position += dir * speed * d
	if dir != Vector3.ZERO: _model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), 1.0 - exp(-8.0 * d))
	var k := 11.0 if chase else 4.0
	_model.position.y = absf(sin(_t * k)) * (0.16 if chase else 0.05)
	_model.rotation.z = sin(_t * k) * (0.12 if chase else 0.07)
	_mark.text = "!" if chase else ("@_@" if _dizzy > 0.0 else "Zzz")
	_mark.modulate = Color(1, 0.45, 0.35) if chase else Color(0.75, 0.85, 1.0, 0.85)
