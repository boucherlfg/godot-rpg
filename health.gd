extends RefCounted
## Health shown as a state: Healthy, Scratched, Wounded, Dying (by the fraction of hit points left).

static func label(hp: int, max_hp: int) -> String:
	var f := float(hp) / float(max_hp)
	if f > 0.75:
		return "Healthy"
	if f > 0.5:
		return "Scratched"
	if f > 0.25:
		return "Wounded"
	return "Dying"


static func color(hp: int, max_hp: int) -> Color:
	match label(hp, max_hp):
		"Healthy":
			return Color("8bd36b")
		"Scratched":
			return Color("e6d25a")
		"Wounded":
			return Color("f0963c")
	return Color("e8473f")
