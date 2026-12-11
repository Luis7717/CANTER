class_name Gesto
## Gesti del dito condivisi dalle schermate in prima persona.

const SU_QUOTA := 0.06      ## quota dell'altezza dello schermo da percorrere verso l'alto per "saltare"
const SU_VERTICALE := 1.4   ## lo scorrimento deve essere più verticale che orizzontale di questo fattore


static func scorre_su(da: Vector2, a: Vector2, altezza_schermo: float) -> bool:
	## Vero quando il dito, partito da `da`, è salito abbastanza (e soprattutto in verticale) arrivando ad `a`.
	var su := da.y - a.y
	return su >= altezza_schermo * SU_QUOTA and su > absf(a.x - da.x) * SU_VERTICALE
