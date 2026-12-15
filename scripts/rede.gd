extends Node
## Rede do jogo (WebSocket, porta 7777 ou a variável de ambiente PORT).
## WebSocket funciona em hospedagens grátis como o Render e também na versão Web do jogo.
## Modos: "solo", "host" (você joga e hospeda), "cliente" (entra num servidor)
## e "servidor" (dedicado, sem tela: godot --headless -- --servidor).
## Endereço do servidor: um IP (vira ws://IP:7777) ou um domínio (vira wss://domínio),
## ex.: meujogo.onrender.com
## Todos os @rpc ficam aqui porque este nó existe igual em todos os aparelhos.
## O servidor manda nos monstros; cada jogador manda no próprio herói.

const PORTA := 7777
const MAX_JOGADORES := 32

var modo := "solo"
var ip := "127.0.0.1"
const ARQ_CONFIG := "user://config.cfg"
var nome := "Herói"
var classe_id := ""
var skin_id := ""
var mundo: Node = null
var jogadores_info := {}

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARQ_CONFIG) == OK:
		ip = str(cfg.get_value("rede", "servidor", ip))
		nome = str(cfg.get_value("rede", "nome", nome))
	multiplayer.peer_disconnected.connect(_on_desconectou)
	multiplayer.connected_to_server.connect(_on_conectado)
	multiplayer.connection_failed.connect(func(): if mundo: mundo.erro_rede("Não foi possível conectar em %s. Se for no Render, espere 1 minuto (ele está ligando) e tente de novo." % url_servidor()))
	multiplayer.server_disconnected.connect(func(): if mundo: mundo.erro_rede("O servidor fechou."))

func online() -> bool:
	var p := multiplayer.multiplayer_peer
	if p == null or p is OfflineMultiplayerPeer:
		return false
	return p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func eu() -> int:
	return multiplayer.get_unique_id()

func iniciar() -> Error:
	jogadores_info.clear()
	if modo == "solo":
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		jogadores_info[1] = {"nome": nome, "classe": classe_id, "skin": skin_id}
		return OK
	var p := WebSocketMultiplayerPeer.new()
	var e: Error
	if modo == "cliente":
		var cfg := ConfigFile.new()
		cfg.set_value("rede", "servidor", ip)
		cfg.set_value("rede", "nome", nome)
		cfg.save(ARQ_CONFIG)
		e = p.create_client(url_servidor())
	else:
		e = p.create_server(porta_servidor())
	if e != OK:
		return e
	multiplayer.multiplayer_peer = p
	if modo == "host":
		jogadores_info[1] = {"nome": nome, "classe": classe_id, "skin": skin_id}
	return OK

## Porta do servidor: a variável PORT (usada pelo Render) ou 7777.
func porta_servidor() -> int:
	var env := OS.get_environment("PORT")
	return int(env) if env.is_valid_int() else PORTA

## Transforma o que o jogador digitou num endereço WebSocket.
func url_servidor() -> String:
	var t := ip.strip_edges()
	if t.begins_with("ws://") or t.begins_with("wss://"):
		return t
	t = t.trim_prefix("https://").trim_prefix("http://").trim_suffix("/")
	var host := t.split(":")[0]
	var eh_ip := host == "localhost" or host.replace(".", "").is_valid_int()
	if eh_ip:
		return "ws://%s" % t if ":" in t else "ws://%s:%d" % [t, PORTA]
	return "wss://%s" % t

func encerrar() -> void:
	var p := multiplayer.multiplayer_peer
	if p and not (p is OfflineMultiplayerPeer):
		p.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	jogadores_info.clear()
	mundo = null

func _on_conectado() -> void:
	rpc_id(1, "_registrar", nome, classe_id, skin_id)
	if mundo:
		mundo.conectado()

func _on_desconectou(id: int) -> void:
	if multiplayer.is_server():
		jogadores_info.erase(id)
		rpc("_lista", jogadores_info)
		if mundo:
			mundo.sincronizar_jogadores()

@rpc("any_peer", "reliable")
func _registrar(n: String, c: String, s: String) -> void:
	if not multiplayer.is_server():
		return
	if not Dados.classes.has(c):
		c = Dados.ordem_classes[0]
	if not Dados.skins.has(s):
		s = ""
	jogadores_info[multiplayer.get_remote_sender_id()] = {"nome": n.substr(0, 16), "classe": c, "skin": s}
	rpc("_lista", jogadores_info)
	if mundo:
		mundo.sincronizar_jogadores()

@rpc("authority", "reliable")
func _lista(info: Dictionary) -> void:
	jogadores_info = info
	if mundo:
		mundo.sincronizar_jogadores()

# ---- estado dos heróis (cada um manda o seu, ~15x por segundo) ----
func enviar_estado(pos: Vector3, rot: float, anim: float, golpes: int, hp: float, hp_max: float, nivel: int, morto: bool) -> void:
	if online():
		rpc("_estado", pos, rot, anim, golpes, hp, hp_max, nivel, morto)

@rpc("any_peer", "unreliable_ordered")
func _estado(pos: Vector3, rot: float, anim: float, golpes: int, hp: float, hp_max: float, nivel: int, morto: bool) -> void:
	if mundo:
		mundo.estado_remoto(multiplayer.get_remote_sender_id(), pos, rot, anim, golpes, hp, hp_max, nivel, morto)

# ---- monstros (o servidor manda a lista ~10x por segundo) ----
func enviar_monstros(lista: Array) -> void:
	if online():
		rpc("_monstros", lista)

@rpc("authority", "unreliable_ordered")
func _monstros(lista: Array) -> void:
	if mundo:
		mundo.receber_monstros(lista)

# ---- dano ----
func dano_em_inimigo(id: int, valor: float, atordoa: float) -> void:
	if multiplayer.is_server():
		if mundo:
			mundo.aplicar_dano_inimigo(id, valor, atordoa, eu())
	elif online():
		rpc_id(1, "_dano_inimigo", id, valor, atordoa)

@rpc("any_peer", "reliable")
func _dano_inimigo(id: int, valor: float, atordoa: float) -> void:
	# O servidor limita os valores para dificultar trapaças simples.
	if multiplayer.is_server() and mundo:
		mundo.aplicar_dano_inimigo(id, clampf(valor, 0.0, 3000.0), clampf(atordoa, 0.0, 4.0), multiplayer.get_remote_sender_id())

func dano_em_jogador(peer: int, valor: float) -> void:
	if peer == eu():
		if mundo:
			mundo.dano_local(valor)
	elif online():
		rpc_id(peer, "_dano_jogador", valor)

@rpc("authority", "reliable")
func _dano_jogador(valor: float) -> void:
	if mundo:
		mundo.dano_local(valor)

func recompensa(peer: int, tipo: String, xp: int) -> void:
	if peer == eu():
		if mundo:
			mundo.abate_local(tipo, xp)
	elif online():
		rpc_id(peer, "_recompensa", tipo, xp)

@rpc("authority", "reliable")
func _recompensa(tipo: String, xp: int) -> void:
	if mundo:
		mundo.abate_local(tipo, xp)

# ---- efeitos visuais (só aparência) ----
func efeito(tipo: String, pos: Vector3, raio: float, cor: Color, dir := Vector3.ZERO, dur := 0.0, peer := 0) -> void:
	if online():
		rpc("_efeito", tipo, pos, raio, cor, dir, dur, peer)

@rpc("any_peer", "unreliable")
func _efeito(tipo: String, pos: Vector3, raio: float, cor: Color, dir: Vector3, dur: float, peer: int) -> void:
	if mundo:
		mundo.efeito_remoto(tipo, pos, raio, cor, dir, clampf(dur, 0.0, 20.0), peer)

func projetil_visual(origem: Vector3, dir: Vector3, vel: float, alcance: float, tamanho: float, cor: Color, visual := "orbe") -> void:
	if online():
		rpc("_projetil", origem, dir, vel, alcance, tamanho, cor, visual)

@rpc("any_peer", "unreliable")
func _projetil(origem: Vector3, dir: Vector3, vel: float, alcance: float, tamanho: float, cor: Color, visual: String) -> void:
	if mundo:
		mundo.criar_projetil_visual(origem, dir, vel, alcance, tamanho, cor, visual)

# ---- chat ----
func chat(texto: String) -> void:
	texto = texto.strip_edges().substr(0, 120)
	if texto == "":
		return
	if mundo:
		mundo.receber_chat(nome, texto)
	if online():
		rpc("_chat", texto)

@rpc("any_peer", "reliable")
func _chat(texto: String) -> void:
	var quem := str(jogadores_info.get(multiplayer.get_remote_sender_id(), {}).get("nome", "?"))
	if mundo:
		mundo.receber_chat(quem, texto.substr(0, 120))
