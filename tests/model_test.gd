extends SceneTree
## godot --headless --script tests/model_test.gd
## Tests use the actual fixed-step model without rendering or wall-clock waits.
const Sim = preload("res://scripts/sim.gd")
const A = preload("res://scripts/almanac.gd")
const Chart = preload("res://scripts/chart.gd")
const Ledger = preload("res://scripts/ledger.gd")
const ZERO = [0, 0, 0, 0, 0, 0, 0, 0]
const DT := 1.0 / 30.0

var checks := 0
var failures := 0


func _initialize():
	for test in [
		archipelago,
		settlement,
		hunger,
		exchange,
		research,
		events,
		abilities,
		combat,
		resume,
		defeat,
		wickhaven,
		campaign,
		ledger_round_trip
	]:
		# GDScript errors abort the current function. Require each test to return.
		check(test.call() == true, "%s did not complete" % test.get_method())
	print("Lanternwake model: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func fresh(i := 0) -> Sim:
	var m := Sim.new()
	m.start(i, ZERO)
	return m


func find_building(m: Sim, kind: String) -> int:
	for p in m.s.town:
		if m.s.town[p].k == kind:
			return p
	return -1


func finish_night(m: Sim):
	for tick in 6000:
		if m.s.phase != "night":
			return
		m.step(DT)
	check(false, "Night %d ran longer than 200 seconds" % m.s.night)


func archipelago():
	check(Chart.MAPS.size() == A.ISLES.size() and A.ISLES.size() == 24, "Campaign map count")
	for i in A.ISLES.size():
		var m := fresh(i)
		var name: String = m.isle[0]
		check(m.rule in A.RULES and m.isle[3] in A.GOALS, name + " missing rule or goal")
		check(m.s.phase == "day" and m.s.night == 1 and m.s.hp == m.max_hp(), name + " start")
		check(m.s.pop == m.beds() and m.idle() == m.s.pop - 2, name + " founding staff")
		check(m.tiles.get(find_building(m, "fish")) == "shore", name + " starting fishery")
		check(m.tiles.get(find_building(m, "wood")) in ["land", "shore"], name + " starting woodcut")
		check(find_building(m, "lamp") == m.lamp and m.s.town.size() == 3, name + " structures")
		for path in m.paths:
			check(path.size() > 1 and path[-1] == m.lamp, name + " route to lamp")
			for j in path.size():
				var p: int = path[j]
				check(m.tiles.get(p) == "road" and not m.valid("bow", p), name + " road")
				if j:
					check(Sim.xy(p).distance_to(Sim.xy(path[j - 1])) == 1, name + " broken path")
		for n in range(1, m.goal + 1):
			m.s.night = n
			var plan := m.plan()
			check(plan == m.plan() and not plan.is_empty(), name + " deterministic plan")
			var last := -1.0
			var bosses := 0
			for spawn in plan:
				check(
					spawn[0] >= last and spawn[1] in A.FOES and spawn[2] >= 0 and spawn[2] < m.paths.size(),
					name + " invalid spawn"
				)
				last = spawn[0]
				if spawn[1] in ["wyrm", "queen"]:
					bosses += 1
			if n == m.goal:
				check(bosses == (2 if m.rule == "last" else 1), name + " final encounter")
	var ranked := Sim.new()
	ranked.start(0, [1, 1, 1, 1, 1, 1, 1, 1])
	var baseline := fresh()
	for j in 4:
		check(ranked.s.stock[j] > baseline.s.stock[j], "Founding stock perk %d" % j)
	check(ranked.beds() > baseline.beds() and ranked.max_hp() > baseline.max_hp(), "Lamp perks")
	check(ranked.cooldown(0) < baseline.cooldown(0), "Ability perk")
	return true


func settlement():
	var m := fresh()
	var initial: Array = m.s.stock.duplicate()
	check(not m.sell(m.lamp) and not m.build("lamp", 14), "Unique lighthouse")
	check(not m.build("fish", 14) and not m.build("bow", -1), "Reject invalid plots")
	check(not m.build("sun", 15) and m.s.stock == initial, "Rejected builds cost nothing")
	check(m.build("house", 14) and not m.build("house", 14), "Single occupancy")
	check(m.beds() == m.s.pop + 3 and not m.crew(14, 1), "Housing capacity")
	check(m.build("garden", 15) and m.bonus_plot(15, "garden"), "Garden next to cottage")
	check(m.build("stone", 23) and m.bonus_plot(23, "stone"), "Quarry next to rock")
	check(m.build("bow", 43) and m.idle() == 0, "All staff assigned")
	check(m.build("garden", 20) and m.output(20) == 0, "Vacant workplace")
	check(not m.crew(20, 1) and not m.crew(43, 1), "Cannot over-assign")
	var delay := m.reload(m.s.town[43])
	check(m.crew(43, -1) and m.reload(m.s.town[43]) > delay, "Vacant tower fires more slowly")
	check(not m.crew(43, -1) and m.crew(20, 1), "Reassign a keeper")
	check(m.output(15) > m.output(20) and m.output(20) > 0, "Adjacency yields")
	var before: Array = m.s.stock.duplicate()
	var delta := m.forecast()
	m.dawn()
	for i in 4:
		check(before[i] + delta[i] == m.s.stock[i], "Forecast %d" % i)
	check(m.s.pop == 6 and not m.sell(14), "Cannot evict residents")
	check(m.s.town[20].xp == 1 and m.s.town[43].xp == 0, "Experience requires staff")
	m.give([100, 100, 0, 20])
	check(m.upgrade(43) and m.upgrade(43, 1) and not m.upgrade(43), "Tower tiers")
	check(m.s.town[43].focus == 1 and m.radius(m.s.town[43]) > A.SHOT.bow[0], "Range branch")
	before = m.s.stock.duplicate()
	var spent: Array = m.s.town[43].spent.duplicate()
	check(m.sell(43) and not m.sell(43), "Salvage once")
	for i in 4:
		check(m.s.stock[i] == before[i] + floori(spent[i] * 0.8), "Upgrade salvage %d" % i)
	var cap := m.max_hp()
	var beds := m.beds()
	var cooldown := m.cooldown(1)
	check(m.upgrade(m.lamp) and m.max_hp() == cap + 6 and m.s.hp == m.max_hp(), "Lamp tier")
	check(m.beds() == beds + 2 and m.cooldown(1) < cooldown, "Lamp effects")
	m.s.hp -= 3
	check(m.repair() and not m.repair() and m.s.hp == m.max_hp(), "Repair cap")
	return true


func hunger():
	var m := fresh()
	var fish := find_building(m, "fish")
	check(m.build("house", 14) and m.crew(fish, -1), "Suspend food supply")
	m.s.stock[2] = 0
	var morale: int = m.s.morale
	var residents: int = m.s.pop
	check(m.forecast()[2] < 0, "Food deficit forecast")
	m.dawn()
	check(m.s.morale < morale and m.s.stock[2] == 0 and m.s.pop == residents, "Hunger")
	morale = m.s.morale
	check(m.crew(fish, 1), "Restaff fishery")
	m.dawn()
	check(m.s.morale > morale and m.s.stock[2] > 0, "Recovery after hunger")
	return true


func exchange():
	var m := fresh()
	check(m.build("market", 14), "Market placement")
	var before: Array = m.s.stock.duplicate()
	var quote := m.exchange(14, 0)
	check(m.trade(14, 0), "First trade")
	check(
		m.s.stock[quote[0]] == before[quote[0]] - quote[3] and m.s.stock[quote[1]] == before[quote[1]] + quote[2],
		"Honour market quote"
	)
	check(m.trade(14, 1) and not m.trade(14, 1) and m.s.trades == 2, "Trade limit")
	m.dawn()
	check(m.s.today == 0 and m.trade(14, 1) and m.s.trades == 3, "Daily trade reset")
	return true


func research():
	var m := fresh()
	check(m.build("school", 14) and m.build("bow", 15), "Research setup")
	check(m.forecast()[3] > 0 and not m.study(0), "Ink required")
	var radius := m.radius(m.s.town[15])
	var power := m.damage(15)
	var flow := m.forecast()
	var cooldown := m.cooldown(2)
	m.give([100, 100, 100, 100])
	for i in A.TECH.size():
		var ink: int = m.s.stock[3]
		check(m.study(i) and not m.study(i) and ink - m.s.stock[3] == A.TECH[i][1], "Study %d" % i)
	check(m.damage(15) > power and m.radius(m.s.town[15]) > radius, "Tower discoveries")
	check(m.cooldown(2) < cooldown, "Skill discovery")
	for i in 3:
		check(m.forecast()[i] > flow[i], "Economy discovery %d" % i)
	power = m.damage(15)
	check(m.build("inn", 16) and m.damage(15) > power, "Inn supports nearby towers")
	power = m.damage(15)
	check(m.crew(find_building(m, "wood"), -1) and m.build("inn", 27), "Second inn")
	check(m.damage(15) == power, "Inn bonus does not stack")
	m.s.hp -= 5
	m.dawn()
	check(m.s.hp == m.max_hp() - 3, "Lampwick passive healing")
	return true


func events():
	for i in A.EVENTS.size():
		for choice in 2:
			var m := fresh(i)
			m.s.night = 2
			m.dawn()
			check(m.s.event == i, "First event %d" % i)
			m.begin()
			m.choose(-1)
			check(m.s.phase == "day" and m.s.event == i, "Event blocks dusk")
			var before := m.s.duplicate(true)
			m.choose(choice)
			var after := m.s.duplicate(true)
			m.choose(1 - choice)
			check(after == m.s and m.s.event == -1 and m.s.decisions == [2 * i + choice], "Choose once")
			for key in ["decisions", "event"]:
				before.erase(key)
				after.erase(key)
			check(before != after, "Event %d choice %d should change colony" % [i, choice])
	return true


func abilities():
	var m := fresh()
	check(not m.cast(0) and m.build("bow", 43), "Cannot cast by day")
	m.give([100, 100, 100, 100])
	m.begin()
	check(not m.cast(1), "Need a target before casting")
	check(
		not m.build("bow", 14) and not m.sell(43) and not m.crew(43, -1) and not m.upgrade(43) and not m.study(0),
		"Night locks settlement changes"
	)
	m.step(DT)
	var first: Dictionary = m.foes[0]
	var d: float = first.d
	check(m.cast(0) and m.cast(1) and not m.cast(0), "Spend and lock abilities")
	m.posts[0].wait = 2.0
	m.step(DT)
	check(first.d == d and m.posts[0].wait < 2.0 - DT, "Freeze and haste active")
	m.summon("wisp", 0, 12.0)
	var other: Dictionary = m.foes[-1]
	check(m.cast(2, first.pos) and first.hp <= 0 and other.hp == other.cap, "Local flare")
	check(not m.cast(2, other.pos), "Flare cooldown")
	for j in 120:
		m.step(DT)
	check(m.frost == 0 and other.d > 12.0 and m.timers[0] < m.cooldown(0), "Freeze expires")
	return true


func combat():
	var m := fresh()
	m.begin()
	m.wave = []
	m.summon("shell", 0, 1.0)
	m.summon("eel", 0, 1.25)
	m.summon("wisp", 0, 1.5)
	m.summon("wisp", 0, 2.0)
	var shell: Dictionary = m.foes[0]
	var eel: Dictionary = m.foes[1]
	var last: Dictionary = m.foes[-1]
	var post := {"hit": 1.0, "pos": shell.pos, "r2": 9.0, "k": "bow", "p": 43}
	m.s.town[43] = m.structure("bow")
	check(m.target(post) == last, "Target closest to lamp")
	m.s.town[43].target = 1
	check(m.target(post) == shell, "Target strongest")
	m.s.town[43].target = 2
	check(m.target(post) == eel, "Target fastest")
	m.marked = shell
	check(m.target(post) == shell, "Marked spirit has priority")
	m.shoot(post, shell)
	check(is_equal_approx(shell.cap - shell.hp, 0.5), "Shell armour")
	post.k = "frost"
	m.shoot(post, shell)
	check(shell.slow > 0 and eel.slow > 0 and last.slow == 0, "Rime area")
	post.k = "burst"
	m.shoot(post, shell)
	check(last.hp < last.cap, "Furnace area")
	var hp: float = last.hp
	post.k = "spark"
	m.shoot(post, shell)
	check(last.hp == hp and m.foes[2].hp < m.foes[2].cap - 2.0, "Arc chains twice")
	m.s.learn.append(5)
	m.shoot(post, shell)
	check(last.hp < hp, "Chain reaction extends Arc")
	m.summon("queen", 0)
	var queen: Dictionary = m.foes[-1]
	post.k = "sun"
	m.shoot(post, queen)
	check(queen.cap - queen.hp > post.hit, "Mirror bonus against leviathans")
	queen.age = queen.next
	m.step(DT)
	check(m.foes[-1].k == "wisp" and m.foes[-1].small, "Matriarch summons")
	m.summon("jelly", 0, 1.0)
	m.foes[-1].age = m.foes[-1].next
	hp = shell.hp
	m.step(DT)
	check(shell.hp > hp and shell.hp <= shell.cap, "Bell mends nearby spirits")
	m.summon("split", 0)
	var count := m.foes.size()
	var split: Dictionary = m.foes[-1]
	m.hurt(split, split.cap, "sun")
	m.hurt(split, split.cap, "sun")
	m.step(DT)
	check(m.foes.size() == count + 1 and m.foes[-1].small and m.foes[-2].small, "Bloom splits")
	check(m.s.kills == 1 and m.defeated == 1, "No double credit for kills")
	return true


func resume():
	var m := fresh()
	check(m.build("bow", 43) and m.build("frost", 58), "Resume setup")
	m.begin()
	for j in 100:
		m.step(DT)
	check(m.cast(0) and m.cast(1) and m.at > 0 and m.at < m.wave.size(), "Mid-wave snapshot")
	m.marked = m.foes[-1]
	var saved := m.report().duplicate(true)
	var resumed := Sim.new()
	resumed.load_report(saved.duplicate(true))
	check(resumed.report() == m.report() and resumed.paths == m.paths, "Restore complete state")
	check(is_same(resumed.marked, resumed.foes[-1]), "Rebind focus to live spirit after load")
	finish_night(m)
	check(resumed.report() == saved, "No shared state between original and restored run")
	finish_night(resumed)
	check(m.s.phase == "day" and m.s.kills > 0 and m.report() == resumed.report(), "Identical outcomes")
	return true


func defeat():
	var m := fresh()
	check(m.build("house", 14), "Pre-loss purchase")
	var checkpoint := m.s.duplicate(true)
	m.begin()
	var plan := m.wave.duplicate(true)
	finish_night(m)
	while m.s.phase == "day" and m.s.night <= 4:
		if m.s.event >= 0:
			m.choose(0)
		checkpoint = m.s.duplicate(true)
		m.begin()
		plan = m.wave.duplicate(true)
		finish_night(m)
	check(m.s.phase == "lost" and m.s.hp <= 0 and m.escaped > 0, "Undefended colony loses")
	var retry := Sim.new()
	retry.load_report(m.report().duplicate(true))
	retry.back()
	check(retry.s == checkpoint and retry.foes.is_empty() and retry.posts.is_empty(), "Rewind last day")
	check(retry.build("bow", 43), "Try a different defense")
	retry.begin()
	check(retry.s.phase == "night" and retry.wave == plan and retry.escaped == 0, "Same tide on retry")
	return true


func wickhaven():
	# First island with only legal purchases, no perks and no injected resources.
	var m := fresh()
	check(m.build("bow", 43) and m.build("bow", 58), "Founding lookouts")
	check(m.build("house", 14) and m.build("school", 15), "Founding settlement")
	for night in range(1, m.goal + 1):
		if m.s.event >= 0:
			m.choose(1)
		if night >= 2:
			if find_building(m, "sun") < 0:
				m.build("sun", 46)
			if m.s.town.has(46):
				m.upgrade(46)
			m.upgrade(43)
			m.upgrade(58)
			m.study(0)
			m.study(1)
		m.begin()
		check(m.s.phase == "night" and m.s.night == night, "Begin night %d" % night)
		finish_night(m)
		if m.s.phase == "lost":
			break
	check(m.s.phase == "won" and m.s.night == m.goal, "Wickhaven victory")
	check((m.medals() & 5) == 5 and m.progress() >= m.isle[4], "Completion and residents medals")
	m.extend()
	check(m.s.phase == "day" and m.s.endless and m.s.night == m.goal + 1, "Continue after victory")
	m.begin()
	finish_night(m)
	check(m.s.phase == "day" and m.s.night == m.goal + 2, "Survive first endless tide")
	return true


func campaign():
	var log := Ledger.new()
	check(log.unlocked(0) and not log.unlocked(1), "Only first island open at start")
	log.rank_up(0)
	check(log.data.ranks == ZERO, "Cannot spend unearned stars")
	for i in A.ISLES.size():
		var m := fresh(i)
		check(log.unlocked(i), "Campaign reaches " + m.isle[0])
		m.s.phase = "won"
		m.s.night = m.goal
		log.update(m)
		var earned := log.earned()
		check(log.data.stars[i] == m.medals(), "Store victory medals")
		m.s.hp = 1
		log.update(m)
		check(log.earned() == earned, "Replays cannot remove or duplicate medals")
		if i % 4 == 1:
			check(not log.unlocked(i + 2), "Region finale needs both branches")
		if i % 4 == 0:
			check(log.unlocked(i + 2), "Second branch unlocked")
	var starting := log.available()
	for j in 4:
		log.rank_up(0)
	check(log.data.ranks[0] == 3 and log.available() == starting - 6, "Rank cap and escalating cost")
	return true


func ledger_round_trip():
	# Keep test files entirely separate from player profiles, including concurrent tests.
	var path := "user://model_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var m := fresh()
	m.begin()
	m.step(DT)
	m.marked = m.foes.front()
	var first := m.report().duplicate(true)
	var log := Ledger.new()
	log.update(m)
	check(log.save(path), "Write first save generation")
	m.step(DT)
	log.update(m)
	log.update(fresh(1))
	check(log.save(path), "Rotate save generation")
	var loaded := Ledger.new()
	loaded.read_save(path)
	check(loaded.data.runs.size() == 2 and loaded.data.active == 1, "Independent island saves")
	var restored := Sim.new()
	restored.load_report(loaded.data.runs[0])
	check(restored.report() == m.report(), "Binary save preserves active night")
	var file := FileAccess.open(path, FileAccess.READ_WRITE)
	var damaged := file.get_8() ^ 0xff
	file.seek(0)
	file.store_8(damaged)
	file.close()
	var recovered := Ledger.new()
	recovered.read_save(path)
	check(recovered.data.runs[0] == first and recovered.data.active == 0, "Recover checksum failure")
	for name in [path, path + ".bak"]:
		DirAccess.remove_absolute(name)
	return true
