class_name TreeArea
extends Resource
## One named area of the skill tree's map (data/skill_tree.tres, spec 08 §6): its sign, its colour and
## which side of the base it grows out to. A new area is a new one of these in the data.

## The branch whose nodes stand in it (`SkillNode.branch`).
@export var id: StringName
## What its sign and its button say.
@export var title: String
## The picture on its sign: a name of `PixelArt.TREE_ICON_NAMES`.
@export var icon: StringName
## The colour of its nodes, lines, patch and sign.
@export var colour: Color = Color.WHITE
## -1: left of the base, growing left; 1: right of it, growing right; 0: in the middle, growing up.
## Areas on the same side lie under each other, in the order of the data.
@export var side: int = 0
