class_name HitInfo
extends RefCounted
## Everything a target needs to know about one incoming hit.

var source: Node3D
var power := 1.0
var multiplier := 1.0
var composure := 0.0
var critical := false
var knockback := Vector3.ZERO
var heavy := false
## Ignores guarding, for example Ondru's tolls.
var unblockable := false
var from_volt := false
## Set when the hit came from a projectile, so a parry can send it back.
var projectile: Projectile
