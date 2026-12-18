extends SceneTree

const Hub = preload("res://ui/hub.tscn")
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
var checks := 0
var failures := 0
var directory := "user://loop-test-" + Schema.uid()


func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func _initialize():
	run.call_deferred()


func launch():
	var hub = Hub.instantiate()
	hub.profile = Profile.new(directory)
	root.add_child(hub)
	return hub


func run():
	DirAccess.make_dir_absolute(directory)
	var profile := Profile.new(directory)
	profile.rename_player("Loop Tester")
	for i in Schema.MONEY.size():
		profile.credit(Schema.MONEY[i], (i + 1) * 10)
	var original = profile.snapshot()
	var hub = launch()
	await process_frame
	check(
		ProjectSettings.get_setting("application/run/main_scene") == "res://ui/hub.tscn",
		"Hub entry"
	)
	check(
		hub.home.visible and not hub.destination and hub.player_name.text == "Loop Tester",
		"Profile"
	)
	for key in Schema.MONEY:
		check(hub.balances[key].text == str(original.currencies[key]), key)
	hub.open_dev()
	hub.profile.rename_player("Changed")
	hub.profile.credit("Drachma", 7)
	hub.developer.close()
	check(hub.player_name.text == "Changed" and hub.balances.Drachma.text == "17", "Refresh tools")
	hub.party_button.pressed.emit()
	var party = hub.destination
	check(party.roster_buttons.size() == 6, "Owned list")
	for key in party.roster_buttons:
		party.roster_buttons[key].pressed.emit()
		var hero = profile.owned_copy(key).definition
		check(hero.archetype in party.heading.text and hero.name in party.heading.text, "Metadata")
		for slot in ["catalyst", "passive1", "passive2", "climax"]:
			check(hero[slot].title in party.details.text, slot)
		check(
			(
				"SPD" in party.details.text
				and "HP" in party.details.text
				and "Waiting" not in party.details.text
			),
			"No battle state"
		)
	party.remove_buttons[1].pressed.emit()
	check(
		(
			party.save_button.disabled
			and party.draft[1] == ""
			and hub.profile.snapshot().party == original.party
		),
		"Empty draft protected"
	)
	party.roster_buttons["starter-demo_b1"].pressed.emit()
	party.slot_buttons[1].pressed.emit()
	party.slot_buttons[0].pressed.emit()
	check(
		party.draft == ["starter-demo_b1", original.party[0], original.party[2]], "Place and swap"
	)
	party.save_button.pressed.emit()
	var changed = party.draft.duplicate()
	check(Profile.new(directory).snapshot().party == changed, "Persistent order")
	party.remove_buttons[0].pressed.emit()
	party.back_button.pressed.emit()
	check(party.discard.visible, "Discard prompt")
	party.discard.confirmed.emit()
	await process_frame
	check(hub.home.visible and "Healer" in hub.lineup[0][0].text, "Discard draft")
	hub.queue_free()
	await process_frame
	hub = launch()
	for outcome in ["abandon", "defeat", "victory"]:
		var before = hub.profile.snapshot()
		hub.arena_button.pressed.emit()
		var arena = hub.destination
		arena.set_process(false)
		check(
			(
				arena.battle.elapsed == 0
				and arena.battle.units[0].hp == arena.battle.units[0].stats.hp
			),
			"Fresh encounter"
		)
		for i in 3:
			check(
				arena.battle.units[i].hero.id == before.heroes[before.party[i]].definition,
				"Correct fighter"
			)
		if outcome == "abandon":
			arena._process(9.2)
			arena.use_skill(1)
			check(
				(
					arena.battle.units[1].shield() == 10
					and arena.battle.units[0].hp == 290
					and arena.battle.units[1].hp < 280
				),
				"Transient state"
			)
			arena.inspect(0)
			check(arena.inspector.visible and arena.battle.paused, "Inspection")
			arena.close_inspector()
			arena.open_dev()
			arena.developer.close()
			check(arena.leave_button.text == "Abandon to hub", "Abandon action")
		elif outcome == "defeat":
			arena._process(100)
			check(arena.battle.winner == 1 and arena.leave_button.text == "Return to hub", "Defeat")
		else:
			for i in 500:
				arena._process(0.2)
				for card in arena.cards:
					if card.action and not card.action.disabled:
						card.action.pressed.emit()
				if arena.battle.winner != -1:
					break
			check(
				arena.battle.winner == 0 and arena.leave_button.text == "Return to hub", "Victory"
			)
		var old = weakref(arena.battle)
		arena.leave_button.pressed.emit()
		await process_frame
		check(not old.get_ref() and hub.home.visible and not hub.destination, "Arena freed")
		var after = hub.profile.snapshot()
		before.erase("playtime_ms")
		after.erase("playtime_ms")
		check(before == after, "No combat persistence or rewards")
		if outcome == "abandon":
			hub.open_party()
			party = hub.destination
			party.inspect_hero(original.party[0])
			party.assign(0)
			party.inspect_hero(original.party[1])
			party.assign(1)
			party.save()
			party.back()
			await process_frame
			check(hub.profile.snapshot().party == original.party, "Restore formation")
	hub.open_party()
	party = hub.destination
	party.inspect_hero("starter-demo_b2")
	party.assign(0)
	var writer = Profile.new(directory)
	writer.rename_player("External edit")
	party.save()
	check(
		"blocked" in party.status.text and hub.profile.snapshot().party == original.party,
		"Failed save keeps active formation"
	)
	check(
		Profile.new(directory).snapshot().party == original.party, "Failed save protects disk party"
	)
	hub.queue_free()
	await process_frame
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
	print("Loop checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
