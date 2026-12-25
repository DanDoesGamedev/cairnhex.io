extends RefCounted


func test_hover_shows_and_lock_keeps() -> String:
	var c := Fixture.ctx()
	var board := Fixture.open_board(c)
	var a := Fixture.put_enemy(board, c, Vector2i(1, 0))
	var b := board.cells[Vector2i(0, 1)]
	var panel := InfoPanel.new()
	panel.update(board)
	var seen := [panel.selected()]
	panel.hover(a.uid)
	seen.append(panel.selected())
	panel.lock(a.uid)
	panel.hover(b.uid)
	seen.append(panel.selected())
	panel.lock(InfoPanel.NOTHING)
	seen.append(panel.selected())
	panel.hover(InfoPanel.NOTHING)
	seen.append(panel.selected())
	panel.place(Rect2(0, 0, 600, 142), true)
	seen.append(panel.selected()) # docked, it rests on the hero
	panel.free()
	var want := [InfoPanel.NOTHING, a.uid, a.uid, b.uid, InfoPanel.NOTHING, InfoPanel.HERO]
	return "" if seen == want else "showed %s, not %s" % [seen, want]


func test_lock_lets_go_of_the_dead() -> String:
	var c := Fixture.ctx()
	var board := Fixture.open_board(c)
	var foe := Fixture.put_enemy(board, c, Vector2i(1, 0))
	var panel := InfoPanel.new()
	panel.update(board)
	panel.lock(foe.uid)
	panel.update(board)
	var kept := panel.locked()
	foe.occupant = {}
	panel.update(board)
	var gone := not panel.locked()
	panel.free()
	return "" if kept and gone else "kept %s, let go %s" % [kept, gone]
