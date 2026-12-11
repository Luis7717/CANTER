class_name SaltoRegia
extends PanelContainer
## La "regia TV": quando cade una barriera (o un piede va in acqua) compare per un paio di secondi un riquadro con
## l'ostacolo visto di lato, come nelle dirette. Usa lo stesso mondo 3D della gara (nessuna luce in più).

const MISURA := Vector2(176, 124)
const DURATA := 2.4
const DA_LATO := Vector3(5.5, 2.4, 2.5)   ## dove sta la telecamera rispetto all'ostacolo (a destra, un po' prima)
const GUARDA := Vector3(0.0, 0.7, -0.6)

var _vp: SubViewport
var _cam: Camera3D
var _resta := 0.0
var _veloce := 1.0


func prepara(mondo: World3D, veloce: float) -> void:
	_veloce = veloce
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := SaltoUI.riquadro(Color(Stile.CARTA, 0.95), 10)
	b.set_content_margin_all(4)
	add_theme_stylebox_override("panel", b)
	# in basso a destra, sopra la livella: non copre i messaggi né la conta al centro
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -MISURA.x - 20.0
	offset_right = -12.0
	offset_bottom = -SaltoHud.BASSO - 26.0 - 52.0
	offset_top = offset_bottom - MISURA.y - 30.0
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	var c := SubViewportContainer.new()
	c.stretch = true
	c.custom_minimum_size = MISURA
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)
	_vp = SubViewport.new()
	_vp.world_3d = mondo
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	c.add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_vp.add_child(_cam)
	var l := Stile.etichetta("Replay", 11, Stile.CUOIO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	visible = false


func mostra(ostacolo: Node3D) -> void:
	var t := ostacolo.global_transform
	_cam.global_position = t * DA_LATO
	_cam.look_at(t * GUARDA, Vector3.UP)
	_cam.current = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_resta = DURATA
	visible = true


func _process(delta: float) -> void:
	if _resta <= 0.0:
		return
	_resta -= delta * _veloce
	if _resta <= 0.0:
		visible = false
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
