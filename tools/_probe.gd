extends SceneTree

func _initialize() -> void:
	var shop: ShopRules = Main.SHOP.duplicate()
	var targets: BalanceTargets = load("res://data/balance_targets.tres")
	for busy: bool in [false]:
		var model: Balance = Balance.new(Main.CREW, Main.RULES, Main.CAMP, Upgrades.new(shop, Main.TREE))
		model.busy_fist = busy
		var bought: Array[Dictionary] = model.play(6.0 * 3600.0, 0.25, true)
		print("bought %d, last at %.0f min: %s" % [bought.size(), bought[-1]["at"] / 60.0, bought.slice(-3).map(func(b: Dictionary) -> String: return b["name"])]); print("next %s" % str(model.next_purchases()))
		print("busy %s: empty %.0f min, bought out %.0f, tree %.0f, bought %d" % [busy, model.empty_at / 60.0, model.bought_out_at / 60.0, model.tree_done_at / 60.0, bought.size()])
		for target: StringName in BalanceTargets.ALL:
			var found: Array[String] = targets.misses(target, model, bought)
			if not found.is_empty():
				print("  %s %d: %s | %s" % [target, found.size(), found[0], found[-1]])
		if true:
			for i: int in range(0, model.snapshots.size(), 10):
				var s: Dictionary = model.snapshots[i]
				print("%3d min s %d h %d crew %d income %.0f gone %.0f short %d" % [i, s["smashers"], s["haulers"], s["crew"], s["income"], s["gone"] * 100.0, s["shortage"]["hires"]])
	quit()
