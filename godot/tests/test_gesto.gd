extends Caso
## Scorrere verso l'alto per saltare (gara e tronchi delle passeggiate).


func test_scorrere_in_su_abbastanza_e_un_salto() -> void:
	vero(Gesto.scorre_su(Vector2(200, 600), Vector2(205, 540), 844.0), "60 px in su")


func test_scorrere_poco_non_salta() -> void:
	vero(not Gesto.scorre_su(Vector2(200, 600), Vector2(200, 570), 844.0), "30 px non bastano")


func test_scorrere_in_giu_o_di_lato_non_salta() -> void:
	vero(not Gesto.scorre_su(Vector2(200, 600), Vector2(200, 700), 844.0), "in giù")
	vero(not Gesto.scorre_su(Vector2(200, 600), Vector2(330, 540), 844.0), "soprattutto di lato: è sterzo")
