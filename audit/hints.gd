extends SceneTree
const Net=preload("res://network.gd")
const Hint=preload("res://hint.gd")
var tested=0
var actions={}
var peak_us=0

func fingerprint(n):
	return [n.ports.duplicate(),n.valves.duplicate(),n.supply,n.tanks.duplicate(),n.need.duplicate(),n.lost,n.moves,n.splits.duplicate(),n.solution.duplicate(),n.inlet.duplicate(),n.initial.duplicate()]

func follow(n,level,history,from_start):
	for step in 160:
		var initial=fingerprint(n)
		var previous=history.size()
		var t=Time.get_ticks_usec()
		var hint=Hint.suggest(n,level,history)
		peak_us=maxi(peak_us,Time.get_ticks_usec()-t)
		assert(fingerprint(n)==initial and history.size()==previous)
		if n.won():
			assert(hint.is_empty())
			if from_start:assert(n.moves<=n.par(),str([level+1,n.moves,n.par()]))
			return true
		assert(not hint.is_empty(),str([level+1,step,initial]))
		tested+=1
		actions[hint.action]=actions.get(hint.action,0)+1
		var cell=hint.cell
		if hint.action=="undo":
			assert(cell==-1 and not history.is_empty())
			n=history.pop_back()
			continue
		assert(n.ports.has(cell) and not n.lost)
		history.append(n.copy())
		match hint.action:
			"open","close":
				assert(n.valves.has(cell) and n.valves[cell]==(hint.action=="close"))
				n.turn(cell)
			"rotate":
				assert(n.rotatable(cell))
				n.turn(cell)
			"pour","release":
				assert((cell==n.source)==(hint.action=="pour"))
				assert(n.pulse(cell).size()>0 and not n.lost)
			_:assert(false,"Invalid hint")
		assert(fingerprint(n)!=initial)
	return false

func _init():
	var trials=18 if "--stress" in OS.get_cmdline_user_args() else 3
	var lost=Net.new(9)
	var saved=lost.copy()
	lost.pulse(lost.source)
	assert(lost.lost and Hint.suggest(lost,9,[saved])=={"cell":-1,"action":"undo"})
	var rng=RandomNumberGenerator.new()
	rng.seed=1347
	for level in Net.LEVELS.size():
		assert(follow(Net.new(level),level,[],true),"hint loop at "+str(level+1))
		# If the player waters a different branch first, a move count alone
		# cannot identify the leg still needed. Force each fork out of order.
		for branch in Net.new(level).splits:
			var reversed=Net.new(level)
			var past=[]
			for cell in reversed.solution+[branch]:
				past.append(reversed.copy())
				reversed.turn(cell)
			for j in 5:
				var start=reversed.primary()
				if reversed.trace(start).reason not in ["plant","tank"]:break
				past.append(reversed.copy())
				reversed.pulse(start)
				if reversed.won():break
			assert(follow(reversed,level,past,false),"divergent branch "+str([level+1,branch]))
		for trial in trials:
			var n=Net.new(level)
			var history=[]
			# Start in the middle of a solution, then turn several arbitrary
			# pieces, try to send water, and require safe recovery.
			if trial>0:
				for cell in n.solution:
					history.append(n.copy())
					n.turn(cell)
				for j in rng.randi_range(1,n.supply+1):
					var start=n.primary()
					if n.trace(start).reason not in ["plant","tank"]:break
					history.append(n.copy())
					n.pulse(start)
					if n.won():break
			if not n.won():
				for j in 12:
					var cell=n.ports.keys()[rng.randi_range(0,n.ports.size()-1)]
					if n.rotatable(cell) or n.valves.has(cell):
						history.append(n.copy())
						n.turn(cell)
				for origin in n.tanks.keys()+[n.source]:
					var old=n.copy()
					if not n.pulse(origin).is_empty():history.append(old)
					if n.lost or n.won():break
			assert(follow(n,level,history,false),"recovery loop at "+str(level+1))
	for action in ["rotate","open","close","pour","release","undo"]:assert(actions.has(action))
	print("HINT PASS ",Net.LEVELS.size()," stages, ",tested," individually checked actions ",actions," max us ",peak_us)
	quit()
