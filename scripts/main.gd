extends Node3D
## ゲームの流れ：タイトル → 森で食材集め → ケーキを焼く → お客さんに出す → 結果

const World = preload("res://scripts/world.gd")
const Player = preload("res://scripts/player.gd")
const Mushroom = preload("res://scripts/mushroom.gd")
const Hud = preload("res://scripts/hud.gd")
enum {TITLE, GATHER, BAKE, SERVE, RESULT}
const NEED := {"strawberry": 3, "wheat": 2}
const NAMES := {"strawberry": "ひかりいちご", "wheat": "つきよ小麦"}
const SPOTS := [["strawberry", Vector2(-15, 9)], ["strawberry", Vector2(-10, 17)], ["strawberry", Vector2(14, 7)], ["wheat", Vector2(11, 17)], ["wheat", Vector2(1, 20)]]
const CAM_OFFSET := Vector3(0, 10.4, 10.2)

var state := TITLE
var player: CharacterBody3D
var hud: CanvasLayer
var cam: Camera3D
var world: Node3D
var have := {"strawberry": 0, "wheat": 0}
var items := []          ## {kind, node, pos, taken}
var shrooms := []
var stars := 0
var clock := 0.0
var bumps := 0
var _bake_t := 0.0
var _near := ""
var _snd := {}
var _t := 0.0
var _lock := 0.0
var _web := OS.has_feature("web")   ## ブラウザで動いているか
var _heart: CPUParticles3D
var _served: Node3D        ## テーブルに出したケーキ

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_keys()
	world = World.new()
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	var clear: Array[Vector2] = []
	for s in SPOTS: clear.append(s[1])
	world.build(clear)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(player)
	cam = Camera3D.new()
	cam.fov = 42
	add_child(cam)
	hud = Hud.new()
	add_child(hud)
	for s in SPOTS: _make_item(s[0], s[1])
	for h in [Vector3(-12.5, 0, 13.5), Vector3(12.8, 0, 12.5), Vector3(3.2, 0, 15.0)]:
		var m := Mushroom.new()
		m.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(m)
		m.setup(h, player, int(h.x * 10) + 7)
		m.bumped.connect(_on_bump)
		shrooms.append(m)
	for n in ["pickup", "good", "perfect", "bump", "cook", "click"]:
		var a := AudioStreamPlayer.new()
		a.stream = load("res://audio/%s.wav" % n)
		a.volume_db = -5
		add_child(a)
		_snd[n] = a
	var bgm := AudioStreamPlayer.new()
	var st := load("res://audio/bgm.ogg") as AudioStreamOggVorbis
	st.loop = true
	bgm.stream = st
	bgm.volume_db = -11
	add_child(bgm)
	bgm.play()
	_make_heart()
	_title()
	if "--autotest" in OS.get_cmdline_user_args():
		add_child((load("res://tools/autotest.gd") as GDScript).new())

func _keys() -> void:
	var map := {"left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "up": [KEY_W, KEY_UP], "down": [KEY_S, KEY_DOWN], "act": [KEY_E, KEY_SPACE, KEY_ENTER], "retry": [KEY_R], "menu": [KEY_ESCAPE], "full": [KEY_F11], "quit": [KEY_Q]}
	for a in map:
		InputMap.add_action(a, 0.3)
		for k in map[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for j in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = j[1]; e.axis_value = j[2]
		InputMap.action_add_event(j[0], e)
	for b in [["act", JOY_BUTTON_A], ["retry", JOY_BUTTON_Y], ["menu", JOY_BUTTON_START]]:
		var e := InputEventJoypadButton.new()
		e.button_index = b[1]
		InputMap.action_add_event(b[0], e)

func _make_item(kind: String, p: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, 0, p.y)
	n.add_child(World.model(kind))
	n.scale = Vector3.ONE * 1.5
	var halo := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.2, 2.2)
	halo.mesh = q
	halo.material_override = World.glow_material(Color(1.0, 0.45, 0.4, 0.8) if kind == "strawberry" else Color(1.0, 0.85, 0.35, 0.8))
	halo.position.y = 0.4
	n.add_child(halo)
	world.add_child(n)
	items.append({"kind": kind, "node": n, "taken": false})

func _make_heart() -> void:
	_heart = CPUParticles3D.new()
	_heart.emitting = false
	_heart.one_shot = true
	_heart.amount = 26
	_heart.lifetime = 1.8
	_heart.explosiveness = 0.75
	_heart.direction = Vector3.UP
	_heart.spread = 40
	_heart.initial_velocity_min = 1.6
	_heart.initial_velocity_max = 3.4
	_heart.gravity = Vector3(0, -1.2, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := World.glow_material(Color(1.0, 0.5, 0.6))
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	_heart.mesh = q
	_heart.position = World.TABLE + Vector3(0, 1.4, -0.6)
	add_child(_heart)

func _title() -> void:
	state = TITLE
	_lock = 0.3
	player.active = false
	player.position = Vector3(0.3, 0, 1.0)
	have = {"strawberry": 0, "wheat": 0}
	clock = 0.0; bumps = 0; stars = 0
	for i in items: i.taken = false; i.node.show()
	player.carry(null)
	if _served: _served.queue_free(); _served = null
	hud.order(""); hud.hint(""); hud.bar(false)
	hud.logo(true)
	hud.card("[center]きつねさんが、いちごのケーキを待っているよ。\n夜の森で 光る食材を集めて、とびきりの1皿を焼こう！\n[font_size=21][color=#2f6f73]うごく[/color] WASD／矢印　[color=#2f6f73]きめる[/color] E／スペース　[color=#2f6f73]一時停止[/color] Esc%s[/font_size]\n[font_size=30][color=#d4483b]E をおして はじめる[/color][/font_size][/center]" % ("" if _web else "　[color=#2f6f73]全画面[/color] F11　[color=#2f6f73]おわる[/color] Q"), 0.80, 0.0)

func _start() -> void:
	state = GATHER
	hud.card("")
	hud.logo(false)
	player.active = true
	_play("good")
	hud.toast("光っているものを さがそう！")

func _quit() -> void:
	if not _web: get_tree().quit()

func _play(n: String) -> void:
	_snd[n].play()

func _done() -> bool:
	for k in NEED:
		if have[k] < NEED[k]: return false
	return true

func _on_bump(from: Vector3) -> void:
	if player.safe_time > 0.0 or not player.active: return
	player.safe_time = 2.2
	bumps += 1
	player.knock = (player.position - from).normalized() * 11.0
	_play("bump")
	for i in items:
		if i.taken and state == GATHER:
			i.taken = false
			i.node.show()
			have[i.kind] -= 1
			hud.toast("%s を 落としちゃった！" % NAMES[i.kind], Color(1, 0.7, 0.6))
			return
	hud.toast("ねぼけキノコに ぶつかった！", Color(1, 0.7, 0.6))

func _process(d: float) -> void:
	_t += d
	_lock = maxf(0.0, _lock - d)
	if Input.is_action_just_pressed("full") and not _web:
		var w := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if w else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if Input.is_action_just_pressed("menu") and state in [GATHER, SERVE]:
		get_tree().paused = not get_tree().paused
		hud.card("[center][font_size=40][color=#8c3b2a]ひとやすみ[/color][/font_size]\n\nEsc  つづける\nR  さいしょから%s[/center]" % ("" if _web else "\nQ  ゲームをやめる") if get_tree().paused else "")
	if get_tree().paused:
		if Input.is_action_just_pressed("quit"): _quit()
		if Input.is_action_just_pressed("retry"): get_tree().paused = false; _title()
		return
	for i in items.size():
		var n: Node3D = items[i].node
		n.rotation.y = _t * 1.4 + i
		n.position.y = 0.25 + sin(_t * 2.2 + i) * 0.12
	_camera(d)
	var act := Input.is_action_just_pressed("act") and _lock <= 0.0
	match state:
		TITLE:
			hud.bubble("", Vector3.ZERO, cam)
			if act: _start()
			elif Input.is_action_just_pressed("quit"): _quit()
		GATHER: _gather(d, act)
		BAKE: _bake(d, act)
		SERVE: _serve(d, act)
		RESULT:
			if _lock > 0.0: pass
			elif Input.is_action_just_pressed("retry"): _title()
			elif Input.is_action_just_pressed("quit") or Input.is_action_just_pressed("menu"): _quit()
	world.fox.rotation.z = sin(_t * 1.6) * 0.03
	var tail := world.fox.find_child("tail", true, false) as Node3D
	if tail: tail.rotation.y = sin(_t * (9.0 if state == RESULT else 2.4)) * 0.4

func _camera(d: float) -> void:
	var f: Vector3
	var o := CAM_OFFSET
	if state == TITLE: f = Vector3(sin(_t * 0.18) * 0.9, 1.5, -2.6); o = Vector3(0, 3.7, 13.0)
	elif state == RESULT: f = World.TABLE + Vector3(-1.6, 0.9, 0); o = Vector3(0, 4.0, 7.6)
	elif state == BAKE: f = World.COUNTER + Vector3(0, 0.4, 0.4); o = Vector3(0, 5.6, 7.4)
	else: f = player.position + Vector3(0, 0.6, -0.4)
	var k := 1.0 if _t < 0.1 else 1.0 - exp(-4.5 * d)
	cam.position = cam.position.lerp(f + o, k)
	cam.look_at(cam.position - o.normalized() * 10.0)

func _near_to(p: Vector3, r: float) -> bool:
	return Vector2(player.position.x - p.x, player.position.z - p.z).length() < r

func _gather(d: float, act: bool) -> void:
	clock += d
	hud.order("いちごケーキの材料\n%s  %d / %d\n%s  %d / %d" % [NAMES.strawberry, have.strawberry, NEED.strawberry, NAMES.wheat, have.wheat, NEED.wheat])
	hud.bubble("カウンターで 焼いてほしいな！" if _done() else "いちごのケーキ、まだかなあ", world.fox.position + Vector3(0, 2.0, 0), cam)
	for i in items:
		if not i.taken and _near_to(i.node.position, 1.15):
			i.taken = true
			i.node.hide()
			have[i.kind] += 1
			_play("pickup")
			hud.toast("%s を 見つけた！" % NAMES[i.kind] if not _done() else "材料が そろった！ カフェへ もどろう")
	if _near_to(World.COUNTER + Vector3(0, 0, 1.0), 2.1):
		if _done():
			hud.hint("E  ケーキを焼く")
			if act:
				state = BAKE
				player.active = false
				player.face(PI)
				_bake_t = 0.0; _lock = 0.35
				hud.hint(""); hud.bubble("", Vector3.ZERO, cam); hud.order("")
				_play("cook")
		else: hud.hint("材料が まだ たりないみたい")
	else: hud.hint("")

func marker() -> float:
	return 0.5 + 0.5 * sin(_bake_t * 2.9 - PI / 2.0)

func _bake(d: float, act: bool) -> void:
	clock += d
	_bake_t += d
	hud.bar(true, marker())
	if not act: return
	var e := absf(marker() - 0.5)
	stars = 3 if e < 0.07 else (2 if e < 0.2 else 1)
	hud.bar(false)
	_play("perfect" if stars == 3 else "good")
	hud.toast(["", "ちょっと こげちゃったけど、できた！", "ふんわり 焼けた！", "かんぺき！ とびきりの焼きあがり！"][stars], Color(1, 0.9, 0.5))
	state = SERVE
	player.active = true
	player.carry(World.model("cake"))

func _serve(d: float, act: bool) -> void:
	clock += d
	hud.bubble("わあ、いいにおい！", world.fox.position + Vector3(0, 2.0, 0), cam)
	if _near_to(World.TABLE, 2.7):
		hud.hint("E  ケーキを出す")
		if act: _finish()
	else: hud.hint("きつねさんの テーブルへ ケーキを運ぼう")

func _finish() -> void:
	state = RESULT
	player.active = false
	player.carry(null)
	_lock = 2.6
	player.face(PI * 0.55)
	_served = World.model("cake")
	_served.position = World.TABLE + Vector3(0, 0.76, 0.1)
	add_child(_served)
	_heart.restart()
	_play("perfect")
	hud.hint(""); hud.order(""); hud.bubble("", Vector3.ZERO, cam)
	hud.toast("おいしい〜！！", Color(1, 0.75, 0.8))
	await get_tree().create_timer(2.4).timeout
	var pay := stars * 100 + maxi(0, 120 - int(clock)) + (50 if bumps == 0 else 0)
	hud.card("[center][font_size=42][color=#8c3b2a]ごちそうさま！[/color][/font_size]\n[font_size=52][color=#e8a427]%s[/color][color=#d8c8b4]%s[/color][/font_size]\n\nかかった時間　%d分%02d秒\nキノコに ぶつかった回数　%d回\n[font_size=32]きょうの売上　[color=#d4483b]%d コイン[/color][/font_size]\n\n[color=#2f6f73]R[/color]  もう1回あそぶ%s[/center]" % ["★".repeat(stars), "★".repeat(3 - stars), int(clock) / 60, int(clock) % 60, bumps, pay, "" if _web else "　　[color=#2f6f73]Q[/color]  おわる"])
