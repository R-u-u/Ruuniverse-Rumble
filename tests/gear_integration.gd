extends SceneTree

const Schema = preload("res://player/schema.gd")
const Profile = preload("res://player/profile.gd")
const Gear = Schema.Gear
const Rules = Gear.Rules
const Actions = preload("res://player/gear_actions.gd")
const Fighter = preload("res://combat/fighter.gd")
const Battle = preload("res://combat/battle.gd")
const Inspect = preload("res://ui/inspection.gd")
const R = Actions.Resolver
var folder = "user://gear74-" + Schema.uid()
var checks = 0
var failures = 0
var profile
var hero
var other
var keys = {}


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func near(a, b, label):
	check(absf(a - b) < 0.000001, label)


func saved():
	var p = profile.snapshot()
	p.erase("playtime_ms")
	return p


func party():
	return Fighter.new(profile.owned_copy(hero), 0, 0)


func battle():
	return Battle.new([profile.combat_party(), Schema.Roster.PARTIES[1]])


func assignments():
	var bare = party()
	check(profile.grant_equipment_samples(), "Samples")
	for id in profile.unique_ids():
		var item = profile.unique_item(id)
		keys[item.item] = id
		if item.item == "test-focus":
			continue
		var slot = Gear.definitions[item.item].slot
		var q = Actions.assignment(saved(), hero, slot, id)
		check(profile.assign_gear(hero, slot, id), "Assign " + slot)
		check(party().permanent == q.after, "Preview equals permanent " + slot)
	var p = saved()
	check(not profile.assign_gear(hero, "head", keys["test-edge"]), "Reject incompatible")
	check(not profile.assign_gear(other, "weapon", keys["test-edge"]), "Unconfirmed transfer")
	check(not profile.remove_unique(keys["test-edge"]), "Assigned removal blocked")
	check(not profile.assign_gear("absent", "weapon", ""), "Missing hero")
	check(not profile.assign_gear(hero, "weapon", "absent"), "Missing gear")
	check(saved() == p, "No partial writes")
	var unit = party()
	check(unit.stats.hp > bare.stats.hp and unit.stats.speed > bare.stats.speed, "HP and speed")
	check(
		unit.stats.agr > bare.stats.agr and unit.shield_cap() == 3 * unit.stats.hp,
		"AGR and shield cap"
	)
	check(
		unit.breakdown.speed.cap.threshold < bare.breakdown.speed.cap.threshold,
		"Normalized durability"
	)
	var q = Actions.assignment(p, hero, "weapon", keys["test-focus"])
	check(profile.assign_gear(hero, "weapon", keys["test-focus"]), "Replacement")
	check(
		q.after == party().permanent and party().stats.attack < unit.stats.attack,
		"Subtract old item"
	)
	check(profile.assign_gear(hero, "weapon", keys["test-edge"]), "Restore")
	check(Profile.new(folder).snapshot().heroes == saved().heroes, "Persistent gear")
	check(battle().units[0].permanent == party().permanent, "Combat parity")
	check(
		not Gear.compatible({"requirements": {"archetype": ["Assault"]}}, unit.hero),
		"Authored restrictions"
	)


func upgrades():
	var id = keys["test-edge"]
	var before = saved()
	check(not profile.upgrade_gear(id, 6) and before == saved(), "No currency")
	profile.credit("Drachma", 10000)
	profile.add_stack(Rules.PART, 50)
	before = saved()
	check(not profile.upgrade_gear(id, 6) and before == saved(), "No seal")
	check(Actions.affordable(before, id) == 5, "Affordable stops at gate")
	profile.grant_test_resources()
	before = saved()
	var q = Actions.quote(before, id, 6)
	check(
		q.cost == 56 and q.items[Rules.PART] == 5 and q.items[Rules.SEAL] == 1,
		"Step rounding + milestone"
	)
	check(profile.upgrade_gear(id, 6), "Batch upgrade")
	var after = saved()
	check(
		(
			after.currencies.Drachma == before.currencies.Drachma - q.cost
			and after.inventory.stacks[Rules.SEAL] == before.inventory.stacks[Rules.SEAL] - 1
		),
		"Spend"
	)
	near(party().breakdown.attack.gear_flat, 2.7, "Milestone and level")
	for key in keys:
		var ref = keys[key]
		var original = profile.unique_item(ref).gear_rolls
		check(profile.upgrade_gear(ref, 24), "Max " + key)
		check(profile.unique_item(ref).gear_rolls == original, "Roll preservation")
		check(not profile.upgrade_gear(ref, 25), "Limit")
		check(not profile.dev_gear_level(ref, 0), "Developer limit")
	check(Profile.new(folder).snapshot().inventory == saved().inventory, "Upgrades persist")
	var u = party()
	var a = u.breakdown.attack
	var owned = profile.owned_copy(hero)
	owned.prestige = 6
	var b = Fighter.new(owned, 0, 0).breakdown.attack
	near(a.gear_flat, b.gear_flat, "No double prestige")
	near(b.uncapped_permanent, (b.intrinsic + b.gear_flat) * (1 + b.gear_percent), "Category order")
	var stale = Profile.new(folder)
	profile.rename_player("Writer")
	check(not stale.assign_gear(hero, "weapon", ""), "Stale write")
	check(profile.assign_gear(other, "weapon", id, hero), "Confirmed transfer")
	check(
		profile.unique_item(id).level == 24 and not saved().heroes[hero].equipment.has("weapon"),
		"Transfer preserves"
	)
	check(profile.assign_gear(hero, "weapon", id, other), "Transfer back")


func caps():
	var o = profile.owned_copy(hero)
	var item = o.items[keys["test-edge"]]
	# Detached stress inputs bypass save validation only in this test.
	item.gear_rolls.secondary = []
	for stat in ["defense", "res", "crit", "acc", "eva", "ten", "speed"]:
		item.gear_rolls.secondary.append(
			{
				"stat": stat,
				"mode": "flat" if stat in ["defense", "res", "speed"] else "points",
				"value": 100.0
			}
		)
	item.gear_rolls.secondary.append({"stat": "attack", "mode": "relative", "value": 0.1})
	item.gear_rolls.secondary.append({"stat": "attack", "mode": "relative", "value": 0.2})
	var h = o.definition.duplicate(true)
	h.progression.caps = {}
	for stat in ["acc", "eva", "ten"]:
		h.progression.caps[stat] = {"policy": "hard", "ceiling": 0.9}
	var snapshot = R.permanent(h, o)
	for stat in ["defense", "res", "speed"]:
		var row = snapshot.rows[stat]
		check(
			row.uncapped_permanent > row.permanent and row.permanent < row.cap.ceiling,
			stat + " soft"
		)
	for stat in ["acc", "eva", "ten"]:
		near(snapshot.rows[stat].permanent, 0.9, stat + " hard")
	near(snapshot.rows.crit.permanent, 1.0, "Crit limit")
	var a = snapshot.rows.attack
	near(
		a.uncapped_permanent, (a.intrinsic + a.gear_flat) * (1 + a.gear_percent), "Relative + flat"
	)
	check(a.gear_percent >= 0.3, "Additive")
	near(R.effective(snapshot).res, snapshot.rows.res.permanent, "Cap once")


func effects():
	var snapshot = saved()
	var b = battle()
	var u = b.units[0]
	var enemy = b.units[3]
	check(b.targets(enemy, {"rule": "aggro"})[0] == u, "Target")
	check(u.shield() == 20 and u.stats.res > u.permanent.rows.res.permanent, "Start + Ward")
	check("Ward  ·  Active" in Inspect.body(b, u), "Inspection")
	b.hurt(enemy, u, 20, "")
	b.resolve()
	near(u.stats.res, u.permanent.rows.res.permanent, "Shield lost")
	u.hp = 10
	check(u.stats.agr > u.permanent.rows.agr.permanent, "Low health")
	b.heal(u, 20)
	b.resolve()
	check(u.hp == 35 and u.has_status("Relief"), "Healing received and trigger")
	b.heal(u, 9999)
	b.resolve()
	near(u.stats.agr, u.permanent.rows.agr.permanent, "Condition ends")
	b.event("critical", u)
	b.resolve()
	check(u.has_status("Quickstep"), "Crit trigger")
	var speed = u.stats.speed
	b.event("critical", u)
	b.resolve()
	near(speed, u.stats.speed, "Cooldown")
	b.hurt(u, enemy, 1, "")
	b.resolve()
	check(u.has_status("Momentum"), "Damage dealt")
	b.hurt(enemy, u, 1, "")
	b.resolve()
	check(u.has_status("Steady"), "Damage received")
	b.elapsed = 5
	b.advance(0.01)
	check(not u.has_status("Quickstep"), "Expiration")
	check(saved() == snapshot, "Battle isolation")
	check(profile.assign_gear(hero, "weapon", keys["test-focus"]), "Switch effect")
	b = battle()
	u = b.units[0]
	check(b.units.any(func(x): return x.has_status("Chill")), "Status trigger")
	b.hurt(u, b.units[3], 99999, "")
	b.resolve()
	check(u.has_status("Resolve") and not u.has_status("Momentum"), "Defeat + new loadout")
	check(profile.assign_gear(hero, "footwear", ""), "Unequip")
	check(battle().units[0].shield() == 0, "No start effect after removal")
	for policy in ["stack", "ignore", "unique", "refresh", "replace"]:
		var spec = {
			"type": "stat",
			"stat": "attack",
			"amount": 1,
			"id": "check",
			"gear_id": "a",
			"stack": policy,
			"group": "check",
			"limit": 2
		}
		var f = party()
		f.add(spec, "s", 0)
		var accepted = f.add(spec, "other" if policy == "unique" else "s", 1)
		check(accepted == (policy not in ["ignore", "unique"]), policy)
		check(f.effects.size() == (2 if policy == "stack" else 1), policy + " layers")


func run():
	DirAccess.make_dir_absolute(folder)
	profile = Profile.new(folder)
	hero = saved().party[0]
	other = saved().party[1]
	assignments()
	upgrades()
	caps()
	effects()
	var hub = preload("res://ui/hub.tscn").instantiate()
	hub.profile = profile
	root.add_child(hub)
	hub.open_heroes()
	hub.destination.choose_hero(other)
	var page = hub.destination.page
	page.select("equipment")
	var view = page.gear_view
	view.attribute.select(3)
	view.refresh()
	check(view.choices.get_child_count() == 2, "Filter MAG weapons")
	check(view.focus_panel.visible and not view.info.visible, "Gear opens with a summary")
	var preview = Actions.assignment(saved(), other, "weapon", view.selected)
	for key in Gear.Balance.STATS:
		var changed = preview.before.rows[key].permanent != preview.after.rows[key].permanent
		var caption = view.Inspect.STAT_NAMES[key] + "[/color]"
		check((caption in view.summary.text) == changed, "Summary reflects actual roll for " + key)
	view.detail_button.pressed.emit()
	check(view.info.visible and "cap" in view.info.text, "Full comparison includes caps")
	view.detail_button.pressed.emit()
	check(view.scroll_list.visible and not view.info.visible, "Choices restored")
	view.attribute.select(0)
	view.select_slot("body")
	view.assign()
	check(
		view.dialog.visible and Actions.owner(saved(), keys["test-coat"]) == hero,
		"Transfer warning"
	)
	view.dialog.confirmed.emit()
	view.dialog.hide()
	check(Actions.owner(saved(), keys["test-coat"]) == other, "Transfer through UI")
	view.upgrade()
	check(view.buy.disabled and "Maximum" in view.notice.text, "Max state")
	page.back()
	hub.destination.back()
	hub.open_dev()
	hub.developer.open_gear()
	var lab = hub.developer.lab
	lab.tier.select(6)
	lab.generate()
	check(profile.unique_ids("test-beacon").size() == 2, "Lab filter")
	lab.level.value = 4
	lab.set_level()
	check(profile.unique_item(lab.owned[lab.choice.selected]).level == 4, "Lab level")
	lab.remove()
	check(profile.unique_ids("test-beacon").size() == 1, "Safe removal")
	hub.developer.close_lab()
	hub.developer.close()
	hub.open_arena()
	var arena = hub.destination
	arena.open_dev()
	arena.developer.open_lab()
	check("geared raw" in arena.developer.lab.output.text, "Contributions")
	arena.developer.close_lab()
	arena.developer.close()
	arena.set_process(false)
	arena._process(150)
	arena._process(3)
	check(arena.results != null, "Battle end")
	hub.queue_free()
	await process_frame
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("Gear integration checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
