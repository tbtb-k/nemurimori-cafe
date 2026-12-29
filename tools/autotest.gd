extends Node
## 自動テスト：ロボットが最初から最後まで遊ぶ
## ルールの確認: godot --headless --path . --fixed-fps 60 -- --autotest
## 画面の写真:   godot --path . --fixed-fps 8 -- --autotest --tour=a --out=/保存先   （a＝前半、b＝後半）
var g: Node
var out := "user://"
var tour := ""
var fails := []

func _init() -> void: process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	g = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=") + "/"
		if a.begins_with("--tour="): tour = a.trim_prefix("--tour=")
	if tour == "": _play_all.call_deferred()
	else: _tour.call_deferred()

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + n + ".png")

func press(a: String) -> void:
	await get_tree().process_frame
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(a)
	await get_tree().process_frame

func check(ok: bool, what: String) -> void:
	print("  ", "OK " if ok else "NG ", what)
	if not ok: fails.append(what)

func total() -> int: return g.have.strawberry + g.have.wheat

func flat(v: Vector3) -> Vector2: return Vector2(v.x, v.z)

## 目的地へ歩く。キノコが近いときは横へよける
func go(p: Vector2, r := 0.7, limit := 14.0) -> bool:
	var t := 0.0
	while t < limit:
		var at := flat(g.player.position)
		if at.distance_to(p) < r: g.player.bot_dir = Vector2.ZERO; return true
		var dir := (p - at).normalized()
		for m in g.shrooms:
			var away := at - flat(m.position)
			if away.length() < 3.2 and dir.dot(-away.normalized()) > -0.3:
				var side := away.orthogonal().normalized()
				if side.dot(dir) < 0.0: side = -side
				dir += (side + away.normalized() * 0.8) * (3.4 - away.length())
		g.player.bot_dir = dir.normalized()
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	g.player.bot_dir = Vector2.ZERO
	print("  TIMEOUT to ", p, " at ", g.player.position)
	return false

func hub(p: Vector2) -> Vector2:
	return Vector2(-9, 10) if p.x < -5 else (Vector2(8, 10) if p.x > 5 else Vector2(0, 7))

func _play_all() -> void:
	await wait(0.6)
	check(g.state == g.TITLE, "タイトルから始まる")
	await press("act")
	check(g.state == g.GATHER, "Eで始まる")
	# 材料なしでは焼けない
	await go(Vector2(-2.6, 0)); await press("act")
	check(g.state == g.GATHER, "材料がないと焼けない")
	await go(Vector2(0, 7)); await go(Vector2(-9, 10)); await go(Vector2(-15, 9)); await wait(0.1)
	check(g.have.strawberry == 1, "いちごを拾える")
	# わざとキノコにぶつかる
	var m: Node3D = g.shrooms[0]
	var had := total()
	for i in 600:
		if g.bumps > 0: break
		g.player.bot_dir = (flat(m.position) - flat(g.player.position)).normalized()
		await get_tree().physics_frame
	g.player.bot_dir = Vector2.ZERO
	check(g.bumps == 1 and total() == had - 1, "ぶつかると1つ落とす")
	for round in 4:
		for i in g.items:
			if i.taken: continue
			var p := flat(i.node.position)
			await go(hub(p), 1.0); await go(p); await go(hub(p), 1.0); await go(Vector2(0, 7), 1.0)
		if g._done(): break
	check(g._done(), "材料が全部そろう")
	await go(Vector2(0, 1)); await go(Vector2(-2.6, 0)); await press("act")
	check(g.state == g.BAKE, "カウンターで焼ける")
	await wait(0.5)
	for i in 400:
		# ボタンが届くのは2コマ後なので、そのときの位置で狙う
		if absf(0.5 * sin((g._bake_t + 2.0 * get_process_delta_time()) * 2.9 - PI / 2.0)) < 0.03: break
		await get_tree().process_frame
	await press("act")
	check(g.state == g.SERVE and g.stars == 3, "まん中で押すと星3つ")
	await go(Vector2(2.2, 0.3), 0.5); await press("act")
	check(g.state == g.RESULT, "ケーキを出せる")
	print("  クリア時間 %.0f秒 ／ ぶつかった回数 %d" % [g.clock, g.bumps])
	await press("retry")
	check(g.state == g.RESULT, "結果が出る前にRを押しても壊れない")
	await wait(3.0); await press("retry"); await wait(0.4)
	check(g.state == g.TITLE and total() == 0 and g._served == null, "Rで最初から遊べる")
	await press("act"); await wait(0.2); await press("menu")
	check(get_tree().paused, "Escで一時停止")
	await press("menu")
	check(not get_tree().paused and g.state == g.GATHER, "もう一度Escで再開")
	print("RESULT ", "ALL OK" if fails.is_empty() else "NG " + str(fails))
	get_tree().quit()

func jump(x: float, z: float, s := 1.2) -> void:
	g.player.position = Vector3(x, 0, z)
	g.player.bot_dir = Vector2(0.01, 0.12)
	await wait(s)
	g.player.bot_dir = Vector2.ZERO

func _tour() -> void:
	await wait(0.6)
	if tour == "key":
		g.hud.hide(); await wait(0.6); await shot("key")
	elif tour == "a":
		await shot("1_title"); await press("act"); await jump(0, 2.5); await shot("2_start")
		await wait(1.0)
		await jump(-9, 10.4); await shot("3_forest")
		await jump(9.8, 14.6, 1.4); await shot("4_chase")
	else:
		await press("act")
		for i in g.items: i.taken = true; i.node.hide(); g.have[i.kind] += 1
		await jump(-2.6, 0); await shot("5_counter")
		await press("act"); await wait(1.2)
		g._bake_t = PI / 2.0 / 2.9; await shot("6_bake"); g._bake_t = PI / 2.0 / 2.9 - 0.12
		await press("act"); g.player.bot_dir = Vector2(1, 0.25); await wait(0.5); g.player.bot_dir = Vector2.ZERO
		await wait(0.6); await shot("7_carry")
		await jump(2.0, 0.3, 0.3); await press("act"); await wait(1.2); await shot("8_yum"); await wait(1.6); await shot("9_result")
	print("RESULT TOUR ", tour, " state=", g.state, " stars=", g.stars)
	get_tree().quit()
