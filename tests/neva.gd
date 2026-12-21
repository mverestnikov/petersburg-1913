extends "district.gd"

const Guide = preload("res://scripts/route_guide.gd")
const Deck = preload("res://scripts/neva_deck.gd")

# No changes to the player's position, mesh or collision mask between
# checkpoints. Batch controller steps in the static world for headless CI.
func through(points: PackedVector2Array) -> bool:
	var side := game.camera.basis.x as Vector3
	var back := Vector3(game.camera.basis.z.x,0,game.camera.basis.z.z).normalized()
	var steps := 0
	var deck: Node3D = game.district.deck
	for i in range(1,points.size()):
		var limit := ceili(points[i-1].distance_to(points[i])*12)+15
		for j in limit:
			var p: Vector3 = game.player.position
			var offset := points[i]-Vector2(p.x,p.z)
			if offset.length() < .045: break
			var motion := Vector3(offset.x,0.,offset.y).normalized()
			if steps%90 == 0: await physics_frame
			game.walk(Vector2(motion.dot(side),motion.dot(back)),true,1./60)
			steps += 1
			var local := deck.to_local(game.player.position)
			if absf(local.x)<Deck.BANK-.25 and absf(local.z-Deck.AXIS)<Deck.RAIL:
				if absf(local.y-Deck.LEVEL)>.005:
					check(false,"Deck level")
					return false
			if j==limit-1 or p.distance_to(game.player.position)<.01:
				check(false,"Stopped at segment %d towards %s" % [i,points[i]])
				return false
		game.district.guide.update_walk(points[i],game.yaw)
		var label: String = game.district.labels.get(game.district.points.find(points[i]),"")
		var extension: Node3D = game.district.island_walk
		label = extension.labels.get(extension.points.find(points[i]),label)
		if not label.is_empty():
			print("Walk ",label," ",game.player.position)
	return true

func run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.neva = true
	root.add_child(game)
	await physics_frame
	await physics_frame
	game.set_physics_process(false)
	if "island-walk" in OS.get_cmdline_user_args():
		game.open_view("#route/4/bolshoy")
		var extension: Node3D = game.district.island_walk
		var itinerary: PackedVector2Array = extension.points.duplicate()
		var start: Vector3 = game.player.position
		check(Vector2(start.x,start.z).distance_to(itinerary[0])<.05, "Combined route opens on Bolshoy")
		if await through(itinerary):
			var finish: Vector3 = game.kazan_frame.affine_inverse()*game.player.position
			check(absf(finish.x)<.15 and finish.y>.98 and absf(finish.z-28.)<.25,"Bolshoy to Kazan on foot")
			itinerary.reverse()
			if await through(itinerary):
				check(game.player.position.distance_to(start)<.2,"Kazan to Bolshoy on foot")
		quit(failures)
		return
	var points: PackedVector2Array = game.district.points.duplicate()
	check(game.hud.neva and game.promenade.routes.size()>=14, "Connected district and pedestrians")
	check(points.size()>20 and game.player.position.distance_to(Vector3(-1031.,.146,-1054.))<.2, "Start at Exchange")
	var guide := game.district.guide as Guide
	if await through(points):
		check(guide._title=="Казанский собор" and guide._bearing.is_zero_approx(),"Guide arrives at cathedral")
		var finish: Vector3 = game.kazan_frame.affine_inverse()*game.player.position
		check(absf(finish.x)<.15 and finish.y>.98 and absf(finish.z-28.)<.25,"Finish between columns after climbing stairs")
		points.reverse()
		if await through(points):
			check(guide._title=="Биржа" and guide._bearing.is_zero_approx(),"Guide returns to Exchange")
			check(game.player.position.distance_to(Vector3(-1031.,.146,-1054.))<.2,"Continuous return to Exchange")
	for view in range(1,6):
		game.open_view("#neva/%d/works" % view)
		check(game.preset==view-1 and game.camera.is_position_in_frustum(game.player.position+Vector3.UP),"Camera %d on the works" % view)
	var deck: Node3D = game.district.deck
	var rail := AABB()
	for batch: MultiMeshInstance3D in deck.find_children("*","MultiMeshInstance3D",false,false):
		if batch.multimesh.instance_count==Deck.BAYS:
			rail = batch.transform * batch.multimesh.mesh.get_aabb()
	for side: int in [-1,1]:
		check(rail.has_point(Vector3(-Deck.BANK+.1,Deck.LEVEL+1.,Deck.AXIS+side*Deck.RAIL)),"Visible handrail above deck")
		game.open_view("#neva/4/mid")
		await travel(deck.global_basis.z*side,3.)
		var offset := side*(deck.to_local(game.player.position).z-Deck.AXIS)
		check(offset>Deck.RAIL-.5 and offset<Deck.RAIL-.3,"Cannot leave the deck through rail")
		await travel(deck.global_basis.x,2.)
		check(deck.to_local(game.player.position).x>1.95,"Can move along rail")
		game.player.position = deck.to_global(Vector3(side*(Deck.BANK+4.),Deck.LEVEL,Deck.AXIS+5.))
		await travel(-deck.global_basis.x*side,6.)
		check(side*deck.to_local(game.player.position).x>Deck.BANK-.55,"Quay parapet")
	quit(failures)
