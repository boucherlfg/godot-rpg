extends Resource
## One kind of item. Loaded from data/items/<id>.tres through data.gd.

## Name shown in tooltips.
@export var display_name := ""
## Index of the icon in assets/items.png (a strip of 16x16 cells).
@export var icon_index := 0
## Whether several can share one inventory slot.
@export var stackable := true
## "" for plain items, otherwise the kind of tool this is ("axe", "pickaxe"); a "sword" deals extra damage per swing.
@export_enum("none", "axe", "pickaxe", "sword") var tool_kind := "none"
## Right-clicking free ground with this item selected plants something and uses one up:
## "chest" (a storage chest), "tree" (a sprout), "bush" (a young bush) or "plant" (a wild plant of that vegetable). "" means it can't be planted.
@export var plants := ""
## What kind of animal eats it when hungry: "plant" (rabbits: berries, vegetables, leaves),
## "meat" (wolves: meat, bones), or "" for nothing.
@export var food := ""
## Health the player regains by eating it (right-click in the inventory); 0 means it can't be eaten.
@export var heal := 0
## Whose remains this item is (a bone), "none" for everything else.
@export_enum("none", "villager", "goblin", "rabbit", "wolf", "skeleton", "golem") var species := "none"
