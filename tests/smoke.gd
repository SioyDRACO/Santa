extends Node
## Loads the game headless and steps it for a few seconds, to catch script errors.
func _ready() -> void:
	var lv := Level.new()
	add_child(lv)
	lv.set_process(false)
	lv.build()
	for i in 600:
		lv.ctl = {x = 1.0, jump = i % 50 == 0, hold = i % 50 < 20, down = false}
		lv.step(1.0 / 60.0)
		lv.looks(1.0 / 60.0)
	print("SMOKE state=", lv.state, " x=", lv.santa.at)
	get_tree().quit()
