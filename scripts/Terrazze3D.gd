class_name Terrazze3D
## 0.13.5: la parte 3D delle terrazze: terreno del blocco (fitto solo dove serve, tagliato dove passa un muro), muri, ringhiere.
## I dati stanno in G (gq_terrazze.gd, da data/terrazze.bin). Gira nel thread dei blocchi: legge soltanto.

const SOTTO := .4     # m: quanto il muro entra nel terreno basso
const VERSO_ALTO := .16
const VERSO_BASSO := .14
const COPERTINA := [Color("#8f8c84"), Color("#87857d"), Color("#a09d95"), Color("#8b867b")]

## una piastra (50 m, 10 x 10 quadrati da 5 m; 0.13.7, prima quarti di blocco da 125 m). tol > 0 = maglia larga per quando è lontana: un quadrato
## senza muri usa il livello più grosso che sbaglia meno di tol (cm); il bordo della piastra resta quello della maglia piena. Un quadrato vicino a uno più fitto prende i suoi vertici sul lato comune:
## niente fessure. org = Vector3(O.x, q0, O.y)
static func terreno(G: Node, org: Vector3, x0: float, y0: float, tol := 0) -> Array:
	var n: int = G.TN; var j0 := roundi((y0 - G.TY0) / G.TP); var i0 := roundi((x0 - G.TX0) / G.TP)
	var rit: bool = not G.TERR3D.is_empty() and G.TERR3D_BB.intersects(Rect2(x0, y0, 500, 500))
	var V := PackedVector3Array(); var N := PackedVector3Array(); var I := PackedInt32Array()
	var ind := PackedInt32Array(); ind.resize(41 * 41); ind.fill(-1)
	var TQ: PackedByteArray = G.TQ; var base: float = G.TBASE - org.y; var px: float = G.TX0 / G.PXM - org.x; var pz: float = G.TY0 / G.PXM - org.z
	var passo: float = G.TP / G.PXM; var rig := n * 2
	var liv := func(qj: int, qi: int) -> int:
		if qj < 0 or qi < 0 or qj >= G.TNQ or qi >= G.TNQ: return 0
		return 2 if rit and G.TERRA_Q.has(Vector2i(qi, qj)) else G.TLIV[qj * G.TNQ + qi]
	var ve := func(j: int, i: int) -> int:
		var k := (j - j0) * 41 + i - i0; var r := ind[k]
		if r >= 0: return r
		var o := j * rig + i * 2; var h := TQ.decode_u16(o); var sx := 0.0; var sy := 0.0; var nx := 0; var ny := 0
		for q: Array in [[i > 0, -2, -1, 0], [i < n - 1, 2, 1, 0], [j > 0, -rig, -1, 1], [j < n - 1, rig, 1, 1]]:
			if not q[0]: continue
			var d: int = TQ.decode_u16(o + q[1]) - h
			if absi(d) > 45: continue  # di là c'è un muro
			if q[3] == 0: sx += d * q[2]; nx += 1
			else: sy += d * q[2]; ny += 1
		r = V.size(); ind[k] = r
		V.append(Vector3(px + i * passo, base + h * .01 + (G._ritocco(G.TX0 + i * G.TP, G.TY0 + j * G.TP) if rit else 0.0), pz + j * passo))
		N.append(Vector3(-sx * .01 / passo / maxi(nx, 1), 1, -sy * .01 / passo / maxi(ny, 1)).normalized()); return r
	var q0 := j0 / 4; var p0 := i0 / 4; var LV := PackedInt32Array(); LV.resize(100); var prima := 0; var dopo := 0
	for q in 100:
		var L0: int = liv.call(q0 + q / 10, p0 + q % 10); LV[q] = L0
		if tol > 0 and L0 > 0 and not (rit and G.TERRA_Q.has(Vector2i(p0 + q % 10, q0 + q / 10))): LV[q] = _livello_largo(G, (q0 + q / 10) * 4, (p0 + q % 10) * 4, L0, tol)
		prima += 2 << (2 * L0); dopo += 2 << (2 * LV[q])
	if tol > 0 and dopo > prima * .85: return []  # non conviene
	var lato := func(qj: int, qi: int, mio: int) -> int:  # quanto è fitto il lato comune con quel vicino
		if qj < q0 or qi < p0 or qj >= q0 + 10 or qi >= p0 + 10: return maxi(mio, liv.call(qj, qi))
		return LV[(qj - q0) * 10 + qi - p0]
	for qj in range(q0, q0 + 10):
		for qi in range(p0, p0 + 10):
			var L := LV[(qj - q0) * 10 + qi - p0]; var s := 4 >> L; var mio: int = L if tol == 0 else liv.call(qj, qi)
			var vic := [mini(s, 4 >> int(lato.call(qj - 1, qi, mio))), mini(s, 4 >> int(lato.call(qj, qi + 1, mio))), mini(s, 4 >> int(lato.call(qj + 1, qi, mio))), mini(s, 4 >> int(lato.call(qj, qi - 1, mio)))]
			var ja := qj * 4; var ia := qi * 4
			for cj in range(ja, ja + 4, s):
				for ci in range(ia, ia + 4, s):
					if L == 2 and G.TFLAG[cj * n + ci]:
						_tagliata(G, cj, ci, V, N, I, Vector3(px, base, pz), passo); continue
					var su: int = vic[0] if cj == ja else s; var de: int = vic[1] if ci + s == ia + 4 else s; var gi: int = vic[2] if cj + s == ja + 4 else s; var si: int = vic[3] if ci == ia else s
					if su == s and de == s and gi == s and si == s:
						var a: int = ve.call(cj, ci); var c: int = ve.call(cj + s, ci + s)
						I.append(a); I.append(ve.call(cj, ci + s)); I.append(c); I.append(a); I.append(c); I.append(ve.call(cj + s, ci)); continue
					var giro := PackedInt32Array(); var t := 0
					while t < s: giro.append(ve.call(cj, ci + t)); t += su
					t = 0
					while t < s: giro.append(ve.call(cj + t, ci + s)); t += de
					t = 0
					while t < s: giro.append(ve.call(cj + s, ci + s - t)); t += gi
					t = 0
					while t < s: giro.append(ve.call(cj + s - t, ci)); t += si
					var m := V.size(); var h := Vector3.ZERO; var no := Vector3.ZERO
					for v in giro: h += V[v]; no += N[v]
					V.append(h / giro.size()); N.append(no.normalized())
					for v in giro.size(): I.append(m); I.append(giro[v]); I.append(giro[(v + 1) % giro.size()])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_NORMAL] = N; a[Mesh.ARRAY_INDEX] = I
	return a
static func _livello_largo(G: Node, j: int, i: int, L0: int, tol: int) -> int:
	var n: int = G.TN; var TQ: PackedByteArray = G.TQ; var H := PackedInt32Array(); H.resize(25)
	for b in 5:
		for a in 5:
			if a < 4 and b < 4 and G.TFLAG[(j + b) * n + i + a]: return L0  # accanto a un muro resta fitta
			H[b * 5 + a] = TQ.decode_u16(((j + b) * n + i + a) * 2)
	for L in L0:
		var s := 4 >> L; var ok := true
		for b in 5:
			for a in 5:
				var b0 := mini(b / s, L) * s; var a0 := mini(a / s, L) * s; var u := float(a - a0) / s; var v := float(b - b0) / s  # livelli 0 e 1: un quadrato o due per lato
				var A := H[b0 * 5 + a0]; var B := H[b0 * 5 + a0 + s]; var C := H[(b0 + s) * 5 + a0 + s]; var D := H[(b0 + s) * 5 + a0]
				if absf((A + (B - A) * u + (C - B) * v if u >= v else A + (C - D) * u + (D - A) * v) - H[b * 5 + a]) > tol: ok = false; break
			if not ok: break
		if ok: return L
	return L0
static func _tagliata(G: Node, j: int, i: int, V: PackedVector3Array, N: PackedVector3Array, I: PackedInt32Array, o: Vector3, passo: float) -> void:
	var Z: Array = G.zone_cella(j, i); var c: Vector2 = Z[0]; var su: float = o.y - (G.TBASE)
	var rit: bool = not G.TERR3D.is_empty()  # 0.13.6: il pennello Terreno alza insieme le due parti di un muro
	var ri := func(q: Vector2) -> float: return G._ritocco(G.TX0 + (i + q.x) * G.TP, G.TY0 + (j + q.y) * G.TP) if rit else 0.0
	for z: Array in Z[1]:
		var P: PackedVector2Array = z[0]; var H: PackedFloat32Array = z[1]; var m := V.size()
		V.append(Vector3(o.x + (i + c.x) * passo, su + z[2] + ri.call(c), o.z + (j + c.y) * passo))
		for k in P.size(): V.append(Vector3(o.x + (i + P[k].x) * passo, su + H[k] + ri.call(P[k]), o.z + (j + P[k].y) * passo))
		var no := Vector3.ZERO
		for k in P.size() - 1: no -= (V[m + 1 + k] - V[m]).cross(V[m + 2 + k] - V[m]); I.append(m); I.append(m + 1 + k); I.append(m + 2 + k)
		no = no.normalized() if no.length() > 1e-6 else Vector3.UP
		for k in P.size() + 1: N.append(no)

## muri del blocco k: corpo (UV = metri lungo il muro, quota; colore r = aspetto / 4), copertina, ringhiera di ferro o muretto
## orli: bordo della copertina e dietro del muretto, in una maglia a parte che non fa ombra e da lontano non c'è (0.14.3)
static func muri(G: Node, org: Vector3, k: int, a: Object, fe: Object, orli: Object) -> void:
	for e: Vector2i in G.TMB.get(k, []):
		var M: Dictionary = G.TMU[e.x]
		if M.get("op", "") == "sseb-piano": continue  # 0.14.3: il bordo del solaio lo fa Piazze3D
		var p: PackedFloat32Array = M.p; var i := e.y * 5; var n := p.size() / 5
		var P0 := Vector2(p[i], p[i + 1]); var P1 := Vector2(p[i + 5], p[i + 6]); var L := P0.distance_to(P1)
		if L < .02: continue
		var d := (P1 - P0) / L; var nn := Vector2(-d.y, d.x)  # verso il lato alto
		var giunto := func(q: int, altro: int) -> Vector2:  # angolo tra due tratti: niente fessure
			if altro < 0 or altro >= n: return nn
			var d2 := Vector2(p[altro * 5], p[altro * 5 + 1]) - Vector2(p[q * 5], p[q * 5 + 1])
			if altro < q: d2 = -d2
			var m := (nn + Vector2(-d2.y, d2.x).normalized())
			return nn if m.length() < .5 else m.normalized() / maxf(.5, m.normalized().dot(nn))
		var g0: Vector2 = giunto.call(e.y, e.y - 1); var g1: Vector2 = giunto.call(e.y + 1, e.y + 2)
		var y0: float = org.y - G._ritocco(P0.x * G.PXM, P0.y * G.PXM); var y1: float = org.y - G._ritocco(P1.x * G.PXM, P1.y * G.PXM)
		var lo0 := p[i + 2] - y0; var hi0 := p[i + 3] - y0; var lo1 := p[i + 7] - y1; var hi1 := p[i + 8] - y1
		var ring := p[i + 4] > 0 and p[i + 9] > 0
		var mur: float = G.MURETTO_H if ring and M.muretto else 0.0
		var u0: float = M.u[e.y]; var u1 := u0 + L; var asp := Color(M.a / 4.0, 0, 0)
		var pt := func(q: Vector2, g: Vector2, off: float, y: float) -> Vector3: return Vector3(q.x + g.x * off - org.x, y, q.y + g.y * off - org.z)
		var N3 := Vector3(nn.x, 0, nn.y); var t0 := hi0 + mur; var t1 := hi1 + mur; var bs := VERSO_BASSO
		a.quad(pt.call(P0, g0, -bs, lo0 - SOTTO), pt.call(P1, g1, -bs, lo1 - SOTTO), pt.call(P1, g1, -bs, t1), pt.call(P0, g0, -bs, t0), -N3, asp, Vector2(u0, lo0 - SOTTO), Vector2(u1, lo1 - SOTTO), Vector2(u1, t1), Vector2(u0, t0))
		if mur > 0: orli.quad(pt.call(P0, g0, VERSO_ALTO, hi0 - .2), pt.call(P1, g1, VERSO_ALTO, hi1 - .2), pt.call(P1, g1, VERSO_ALTO, t1), pt.call(P0, g0, VERSO_ALTO, t0), N3, asp, Vector2(u0, hi0 - .2), Vector2(u1, hi1 - .2), Vector2(u1, t1), Vector2(u0, t0))
		# copertina: più bassa dove il muro si azzera
		var c0 := minf(.1, (hi0 - lo0) * .25 + .02); var c1 := minf(.1, (hi1 - lo1) * .25 + .02); var cop: Color = COPERTINA[M.a]; cop.b = cop.b; cop.a = 1.0
		var cc := Color(cop.r, cop.g, cop.b); cc = Color(1.0, cc.v, 0)  # r = 1: pietra della copertina, g = chiarezza
		var A := VERSO_ALTO + .05; var Bs := -VERSO_BASSO - .05; var uv := [Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, .4), Vector2(u0, .4)]
		a.quad(pt.call(P0, g0, Bs, t0 + c0), pt.call(P1, g1, Bs, t1 + c1), pt.call(P1, g1, A, t1 + c1), pt.call(P0, g0, A, t0 + c0), Vector3.UP, cc, uv[0], uv[1], uv[2], uv[3])
		orli.quad(pt.call(P0, g0, Bs, t0 - .02), pt.call(P1, g1, Bs, t1 - .02), pt.call(P1, g1, Bs, t1 + c1), pt.call(P0, g0, Bs, t0 + c0), -N3, cc, uv[0], uv[1], uv[2], uv[3])
		orli.quad(pt.call(P0, g0, A, t0 - .1), pt.call(P1, g1, A, t1 - .1), pt.call(P1, g1, A, t1 + c1), pt.call(P0, g0, A, t0 + c0), N3, cc, uv[0], uv[1], uv[2], uv[3])
		for capo in [[e.y == 0, P0, g0, lo0, t0 + c0, -d], [e.y == n - 2, P1, g1, lo1, t1 + c1, d]]:  # testate
			if capo[0] and capo[4] - capo[3] > .15:
				a.quad(pt.call(capo[1], capo[2], Bs, capo[3] - SOTTO), pt.call(capo[1], capo[2], A, capo[3] - SOTTO), pt.call(capo[1], capo[2], A, capo[4]), pt.call(capo[1], capo[2], Bs, capo[4]), Vector3(capo[5].x, 0, capo[5].y), asp, Vector2(0, capo[3] - SOTTO), Vector2(.4, capo[3] - SOTTO), Vector2(.4, capo[4]), Vector2(0, capo[4]))
		if ring and mur == 0: ringhiera(fe, pt.call(P0, g0, 0, hi0 + c0), pt.call(P1, g1, 0, hi1 + c1), u0, u1, (.12 if str(M.get("op", "")).begins_with("sseb-") else 1.0) if M.a == 2 else 0.0)
## un tratto di ringhiera: un rettangolo solo, le sbarre le fa lo shader (UV = metri lungo, altezza); ruggine 0..1
static func ringhiera(fe: Object, a: Vector3, b: Vector3, u0: float, u1: float, ruggine: float, alta := 1.0) -> void:
	var su := Vector3(0, alta, 0); var n := (b - a).cross(Vector3.UP).normalized()
	fe.quad(a, b, b + su, a + su, n, Color(ruggine, 0, 0), Vector2(u0, 0), Vector2(u1, 0), Vector2(u1, 1), Vector2(u0, 1))
