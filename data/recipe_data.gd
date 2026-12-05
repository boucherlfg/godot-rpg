extends Resource
## One crafting recipe. Loaded from data/recipes/<id>.tres through data.gd (add the id to Data.RECIPES).
## It matches when the crafting inputs hold exactly these kinds of items, at least this many of each.

## Item id -> how many are used up per craft.
@export var ingredients: Dictionary = {}
## Item id -> how many are produced per craft (at most as many kinds as there are output slots).
@export var results: Dictionary = {}
