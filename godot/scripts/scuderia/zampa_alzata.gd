class_name ZampaAlzata
extends SkeletonModifier3D
## Il cavallo alza una gamba per la pulizia dello zoccolo: piega le ossa della gamba sopra l'animazione che sta
## girando (Idle, ecc.). Figlio dello Skeleton3D del Cavallo3D. `alzata` 0..1 la fa salire e scendere (tween).
##
## Gambe: 0 posteriore sinistra, 1 posteriore destra, 2 anteriore sinistra, 3 anteriore destra (come le calze).

## Ossa e gradi di piega (attorno all'asse laterale del cavallo; + porta lo zoccolo in avanti).
const PIEGHE := {
	"anteriore": [["FrontUpperLeg", 18.0], ["FrontLowerLeg", -105.0]],
	"posteriore": [["BackUpperLeg", 28.0], ["BackLowerLeg", -62.0]],
}

var gamba := 2
var alzata := 0.0
var asse_laterale := Vector3.RIGHT   ## asse laterale del cavallo nello spazio dello scheletro


func ossa_della_gamba(g: int) -> Array:
	## [[nome osso, gradi], ...] della gamba g.
	var lato := "L" if g % 2 == 0 else "R"
	var tipo := "posteriore" if g < 2 else "anteriore"
	var out := []
	for p in PIEGHE[tipo]:
		out.append(["%s.%s" % [p[0], lato], p[1]])
	return out


func _process_modification() -> void:
	if alzata <= 0.001:
		return
	var sk := get_skeleton()
	if sk == null:
		return
	for p in ossa_della_gamba(gamba):
		var i := sk.find_bone(String(p[0]))
		if i < 0:
			continue
		var g := sk.get_bone_global_pose(i)
		var r := Basis(asse_laterale, deg_to_rad(float(p[1]) * alzata))
		sk.set_bone_global_pose(i, Transform3D(r * g.basis, g.origin))
