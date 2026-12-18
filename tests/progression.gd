extends SceneTree
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
const U = preload("res://player/upgrades.gd")
const E = preload("res://data/economy.gd")
var folder = "user://progression-" + Schema.uid()
var checks = 0
var failures = 0
var p
var key


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _initialize():
	run.call_deferred()


func run():
	DirAccess.make_dir_absolute(folder)
	p = Profile.new(folder)
	key = p.snapshot().party[0]
	for tier in range(1, 7):
		for n in [1, 23, 111]:
			check(
				(
					E.step(tier, n)
					== roundi([0, 20, 30, 45, 70, 100, 150][tier] * pow(1.07 + tier * 0.01, n - 1))
				),
				"Step cost"
			)
	check(not p.upgrade(key, "level", 2), "No money")
	p.credit("Drachma", 1000000000)
	p.add_stack(E.maker(2), 75)
	check(U.affordable_target(p.snapshot(), key, "level") == 24, "Wrong tier")
	var money = p.balance("Drachma")
	check(not p.upgrade(key, "level", 50) and p.balance("Drachma") == money, "Atomic gates")
	p.add_stack(E.maker(3), 75)
	var q = U.quote(p.snapshot(), key, "level", 112)
	check(q.items[E.maker(3)] == 75, "Five gates")
	check(p.upgrade(key, "level", 2) and p.balance("Drachma") == money - 45, "Single")
	check(
		(
			p.upgrade(key, "level", 112)
			and p.balance("Drachma") == money - q.cost
			and p.count_stack(E.maker(3)) == 0
		),
		"Bulk"
	)
	check(
		not p.upgrade(key, "level", 113) and Profile.new(folder).owned_copy(key).level == 112,
		"Cap reload"
	)
	check(not p.upgrade("missing", "level", 2) and not p.upgrade(key, "invalid", 2), "Unknown")
	check(not p.upgrade(key, "prestige", 1), "Missing copies")
	var count = p.snapshot().heroes.size()
	for i in 2:
		check(p.acquire("demo_a1"), "Duplicate")
	check(
		p.snapshot().heroes.size() == count and p.count_stack(E.copy_id("demo_a1")) == 2,
		"Stack only"
	)
	check(
		not p.upgrade(key, "prestige", 1) and p.count_stack(E.copy_id("demo_a1")) == 2,
		"Nectar gate"
	)
	p.add_stack(E.NECTAR, 63)
	p.add_stack(E.copy_id("demo_a1"), 40)
	for i in range(1, 7):
		check(p.upgrade(key, "prestige", i), "Fuse")
		var skill = p.owned_copy(key).resolve("catalyst")
		check(
			skill.cost == (50 if i >= 3 else 60) and skill.effects.size() == (3 if i == 6 else 2),
			"P3 and P6"
		)
	check(p.count_stack(E.NECTAR) == 0 and p.count_stack(E.copy_id("demo_a1")) == 0, "Exact cost")
	check(
		(
			not p.upgrade(key, "prestige", 7)
			and Profile.new(folder).owned_copy(key).prestige == 6
			and p.owned_copy(key).level == 112
		),
		"Persistent fusion"
	)
	await page_test()
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("Progression checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))


func page_test():
	p.grant_test_resources()
	var hub = preload("res://ui/hub.tscn").instantiate()
	hub.profile = p
	root.add_child(hub)
	hub.open_heroes()
	var h = hub.destination
	var id = p.snapshot().party[1]
	h.roster_buttons[id].pressed.emit()
	h.page.preset("next")
	check(h.page.target.value == 25, "Next gate")
	h.page.buy.pressed.emit()
	check(p.owned_copy(id).level == 25, "Page upgrade")
	h.page.back()
	await process_frame
	check(h.selected_id == id and h.records[id].level == 25, "Context")
	hub.queue_free()
	await process_frame
