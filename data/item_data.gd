extends Resource
## One kind of item. Loaded from data/items/<id>.tres through data.gd.

## Name shown in tooltips.
@export var display_name := ""
## Index of the icon in assets/items.png (a strip of 16x16 cells).
@export var icon_index := 0
## Whether several can share one inventory slot.
@export var stackable := true
## "" for plain items, otherwise the kind of tool this is ("axe", "pickaxe").
@export_enum("none", "axe", "pickaxe") var tool_kind := "none"
## Right-clicking free ground with this item selected plants a tree sprout and uses one up.
@export var plants_tree := false
