class_name Habilidades
## Executa qualquer habilidade descrita no JSON da classe.
## Tipos: "area", "projetil", "investida", "cura", "buff".
## Campos extras que funcionam em vários tipos:
##   dano (multiplicador do dano do herói), raio, deslocamento, atordoa (segundos),
##   repeticoes + intervalo, raio_impacto + dano_impacto, perfura, cura (fração da vida),
##   buff {dano, velocidade, reducao, roubo_vida} + duracao, cor.
## Visual:
##   "efeito": giro, onda, explosao, gelo, chuva, chuva_flechas, salto, rastro, teleporte,
##             cura, aura, escudo, milagre, cortes (veja scripts/efeitos.gd)
##   "visual" (projéteis): fogo, flecha, martelo, arcano, orbe
## Para criar uma habilidade nova, basta combinar esses campos no JSON.

static func executar(j: Jogador, h: Dictionary, suprema := false) -> void:
	var mundo = j.mundo
	var tipo := str(h.get("tipo", "area"))
	var cor := Dados.cor(h.get("cor", "#ffcc55"))
	var mult := float(h.get("dano", 0.0))
	var atordoa := float(h.get("atordoa", 0.0))
	var fx := str(h.get("efeito", ""))
	if suprema:
		if mundo.hud:
			mundo.hud.flash(cor)
		mundo._tremor = max(mundo._tremor, 0.35)
		mundo.efeito("onda", j.global_position, 5.0, cor, true)
	match tipo:
		"area":
			var reps := int(h.get("repeticoes", 1))
			var intervalo := float(h.get("intervalo", 0.25))
			var raio := float(h.get("raio", 2.5))
			var desl := float(h.get("deslocamento", 0.0))
			if fx == "":
				fx = "giro" if desl == 0.0 and j.ataque_tipo == "corpo" else "onda"
			var alvo = mundo.inimigo_mais_proximo(j.global_position, raio + desl + 2.0)
			if alvo and desl > 0.0:
				j.olhar(alvo.global_position - j.global_position)
			for r in reps:
				var atraso := r * intervalo
				if atraso <= 0.0:
					_area(j, raio, desl, mult, atordoa, cor, fx)
				else:
					j.get_tree().create_timer(atraso).timeout.connect(func():
						if is_instance_valid(j) and not j.morto:
							_area(j, raio, desl, mult, atordoa, cor, fx))
		"projetil":
			var d := j.frente()
			var alvo = mundo.inimigo_mais_proximo(j.global_position, float(h.get("alcance", 12.0)))
			if alvo:
				d = alvo.global_position - j.global_position
				d.y = 0
				d = d.normalized()
				j.olhar(d)
			mundo.efeito("faisca", j.global_position + Vector3(0, 1.0, 0) + d * 0.6, 0.5, cor, true)
			mundo.criar_projetil(j, j.global_position + Vector3(0, 1.0, 0) + d * 0.5, d, h, j.dano_atual() * mult, cor)
		"investida":
			var dist := float(h.get("distancia", 5.0))
			var d := j.frente() * (-1.0 if bool(h.get("para_tras", false)) else 1.0)
			var ini := j.global_position
			var vel := 20.0
			if fx == "":
				fx = "salto" if h.has("raio_impacto") else "rastro"
			match fx:
				"salto":
					vel = 12.0
					j.investir(d, dist, vel, true)
				"teleporte":
					vel = 40.0
					mundo.efeito("teleporte", ini, 1.0, cor, true)
					j.investir(d, dist, vel, false, true)
					j.get_tree().create_timer(dist / vel).timeout.connect(func():
						if is_instance_valid(j):
							mundo.efeito("teleporte", j.global_position, 1.0, cor, true))
				_:
					mundo.efeito("rastro", ini, dist, cor, true, d)
					j.investir(d, dist, vel)
			if mult > 0.0:
				mundo.dano_em_linha(j, ini, d, dist, 1.4, j.dano_atual() * mult, atordoa)
			if h.has("raio_impacto"):
				var raio := float(h["raio_impacto"])
				var di := j.dano_atual() * float(h.get("dano_impacto", 1.0))
				j.get_tree().create_timer(dist / vel).timeout.connect(func():
					if is_instance_valid(j):
						mundo.efeito("salto" if fx == "salto" else "onda", j.global_position, raio, cor, true)
						mundo.dano_em_area(j, j.global_position, raio, di, atordoa))
		"cura":
			mundo.efeito(fx if fx != "" else "cura", j.global_position, 1.2, cor, true)
		"buff":
			pass
	if h.has("cura"):
		j.curar(j.hp_max * float(h["cura"]))
		if tipo != "cura" and fx != "milagre":
			mundo.efeito("cura", j.global_position, 1.2, cor, true)
	if h.has("buff"):
		var dur := float(h.get("duracao", 6.0))
		j.adicionar_buff(h["buff"], dur)
		var fb := fx if fx in ["aura", "escudo"] else "aura"
		mundo.efeito(fb, j.global_position, 1.0, cor, true, Vector3.ZERO, dur, j)

static func _area(j: Jogador, raio: float, desl: float, mult: float, atordoa: float, cor: Color, fx: String) -> void:
	var centro := j.global_position + j.frente() * desl
	j.mundo.efeito(fx, centro, raio, cor, true, j.frente())
	if mult > 0.0:
		j.mundo.dano_em_area(j, centro, raio, j.dano_atual() * mult, atordoa)
