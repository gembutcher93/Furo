## G0.11: corporatura del personaggio 3D (magra, normale, robusta, con pancia) scalando le ossa dopo l'animazione.
## Le ossa figlie ereditano la scala: il collo la rimette a 1 (testa uguale), le braccia ingrossano con il busto.
extends SkeletonModifier3D
# osso -> scala per forma (asse x e z = giro dell'osso, y = lungo l'osso)
# la pancia gonfia solo spine_01 e spine_02 la rimette a posto (petto e braccia normali)
const FORME := {
	magra = {spine_01 = Vector3(.9, 1, .9), spine_02 = Vector3(.94, 1, .94), thigh_l = Vector3(.9, 1, .9), thigh_r = Vector3(.9, 1, .9)},
	robusta = {spine_01 = Vector3(1.1, 1, 1.1), spine_02 = Vector3(1.08, 1, 1.08), thigh_l = Vector3(1.1, 1, 1.1), thigh_r = Vector3(1.1, 1, 1.1)},
	pancia = {spine_01 = Vector3(1.12, 1, 1.65), spine_02 = Vector3(1 / 1.12, 1, 1 / 1.65), thigh_l = Vector3(1.06, 1, 1.06), thigh_r = Vector3(1.06, 1, 1.06)}}
var forma := "normale"
var _ossa: Array = []  # [indice, scala]
var _collo := -1
func imposta(f: String) -> void:
	forma = f; _ossa.clear(); var sk := get_skeleton()
	active = FORME.has(f)
	if not sk or not active: return
	for n in FORME[f]:
		var i := sk.find_bone(n)
		if i >= 0: _ossa.append([i, FORME[f][n]])
	_collo = sk.find_bone("neck_01")
func _process_modification_with_delta(_d: float) -> void:
	var sk := get_skeleton()
	if not sk: return
	var tot := Vector3.ONE
	for o in _ossa:
		sk.set_bone_pose_scale(o[0], o[1])
		tot *= o[1] if String(sk.get_bone_name(o[0])).begins_with("spine") else Vector3.ONE
	if _collo >= 0: sk.set_bone_pose_scale(_collo, Vector3.ONE / tot)
func _process_modification() -> void: _process_modification_with_delta(0.0)
