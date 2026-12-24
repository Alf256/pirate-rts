class_name NetSession
extends Node
## Connexion entre l'hôte et ses invités, du salon à la fin de la partie.
## Ce nœud doit avoir le même chemin chez tous : c'est par lui que passent les
## appels distants.

signal lobby_changed(lobby: Lobby)
## Émis avant la première vue : l'affichage a le temps de se brancher.
signal match_started(client: MatchClient)
## Raison à montrer au joueur, vide s'il est parti de lui-même.
signal session_ended(reason: String)

const PORT: int = 24816
const HOST_PEER: int = 1
const CONNECT_TIMEOUT: float = 8.0
const REFUSAL_DELAY: float = 1.0
## Au-delà des 3 joueurs, pour pouvoir expliquer le refus à ceux qui arrivent.
const MAX_CONNECTIONS: int = 8
const MAX_VIEW_BYTES: int = 1 << 20

## Modifiable par les tests seulement.
var version: String = GameVersion.current()

var _lobby: Lobby
var _host: MatchHost
var _client: MatchClient
## Joueur de la partie associé à chaque connexion ; rempli chez l'hôte au départ.
var _player_ids: Dictionary[int, int] = {}
## Distingue les sessions successives pour ignorer les minuteurs périmés.
var _session: int = 0


func _ready() -> void:
	# Les versions se comparent avant tout appel distant : entre deux versions
	# différentes, ces appels pourraient échouer sans explication.
	var api: SceneMultiplayer = multiplayer
	api.auth_callback = _on_version_received
	api.peer_authenticating.connect(_on_peer_authenticating)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _exit_tree() -> void:
	_close()


## Renvoie "" si le salon est ouvert, sinon l'erreur à montrer.
func host(port: int = PORT) -> String:
	_close()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, MAX_CONNECTIONS) != OK:
		return "Impossible d'ouvrir le salon : le port %d est déjà utilisé." % port
	multiplayer.multiplayer_peer = peer
	_lobby = Lobby.new()
	_lobby.add_peer(HOST_PEER)
	lobby_changed.emit(_lobby)
	return ""


## Renvoie "" si la tentative commence, sinon l'erreur à montrer. La suite
## arrive par lobby_changed ou session_ended.
func join(address: String, port: int = PORT, timeout: float = CONNECT_TIMEOUT) -> String:
	_close()
	if not address.is_valid_ip_address():
		return "Cette adresse IP n'est pas valable."
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return "Impossible de se connecter à cette adresse."
	multiplayer.multiplayer_peer = peer
	var session: int = _session
	get_tree().create_timer(timeout).timeout.connect(
		func() -> void:
			if session == _session and _lobby == null:
				_on_connection_failed()
	)
	return ""


func leave() -> void:
	_end("")


func is_host() -> bool:
	return multiplayer.multiplayer_peer is ENetMultiplayerPeer and multiplayer.is_server()


func own_peer_id() -> int:
	return multiplayer.get_unique_id()


func choose_faction(faction: int) -> void:
	if is_host():
		_choose_faction_for(HOST_PEER, faction)
	else:
		_request_faction.rpc_id(HOST_PEER, faction)


## Réservé à l'hôte.
func set_target_score(score: int) -> void:
	if is_host() and _host == null:
		_lobby.set_target_score(score)
		_share_lobby()


## Réservé à l'hôte.
func start_match() -> void:
	if not is_host() or _host != null or not _lobby.can_start():
		return
	for peer_id: int in _lobby.factions:
		_player_ids[peer_id] = _lobby.player_id_of(peer_id)
	_host = MatchHost.new(Simulation.new(_lobby.match_config()))
	_host.view_ready.connect(_on_view_ready)
	_host.event_ready.connect(_on_event_ready)
	for peer_id: int in _remote_players():
		_receive_start.rpc_id(peer_id)
	_open_match(LocalMatchClient.new(_host, _player_ids[HOST_PEER]))
	# L'hôte vient en dernier : il publie la première vue dès son arrivée.
	add_child(_host)


func _on_peer_authenticating(peer_id: int) -> void:
	(multiplayer as SceneMultiplayer).send_auth(peer_id, version.to_utf8_buffer())


## Sans accord des deux côtés, la connexion n'aboutit pas. L'invité, qui reçoit
## aussi la version de l'hôte, explique le refus.
func _on_version_received(peer_id: int, data: PackedByteArray) -> void:
	var other: String = data.get_string_from_utf8()
	if other == version:
		(multiplayer as SceneMultiplayer).complete_auth(peer_id)
	elif peer_id == HOST_PEER:
		_end.call_deferred(
			"L'hôte a la version %s et vous la version %s. Prenez le même fichier."
			% [other.left(40), version]
		)


func _open_match(client: MatchClient) -> void:
	_client = client
	add_child(_client)
	match_started.emit(_client)


func _end(reason: String) -> void:
	_close()
	session_ended.emit(reason)


func _close() -> void:
	_session += 1
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	for node: Node in [_host, _client]:
		if node != null:
			node.queue_free()
	_host = null
	_client = null
	_lobby = null
	_player_ids.clear()


#region Chez l'hôte


func _on_peer_connected(peer_id: int) -> void:
	if not is_host():
		return
	if _host != null:
		_refuse(peer_id, "La partie a déjà commencé.")
	elif _lobby.is_full():
		_refuse(peer_id, "Le salon est complet.")
	else:
		_lobby.add_peer(peer_id)
		_share_lobby()


## L'invité se déconnecte en recevant la raison ; sinon l'hôte le fait.
func _refuse(peer_id: int, reason: String) -> void:
	_receive_refusal.rpc_id(peer_id, reason)
	var session: int = _session
	get_tree().create_timer(REFUSAL_DELAY).timeout.connect(
		func() -> void:
			if session == _session and peer_id in multiplayer.get_peers():
				multiplayer.multiplayer_peer.disconnect_peer(peer_id)
	)


func _on_peer_disconnected(peer_id: int) -> void:
	if not is_host():
		return
	_player_ids.erase(peer_id)
	if _host == null and _lobby.factions.has(peer_id):
		_lobby.remove_peer(peer_id)
		_share_lobby()


func _choose_faction_for(peer_id: int, faction: int) -> void:
	if _host == null and _lobby.choose_faction(peer_id, faction):
		_share_lobby()


func _share_lobby() -> void:
	for peer_id: int in _lobby.factions:
		if peer_id != HOST_PEER:
			_receive_lobby.rpc_id(peer_id, _lobby.to_dict())
	lobby_changed.emit(_lobby)


func _remote_players() -> Array[int]:
	var peers: Array[int] = _player_ids.keys()
	peers.erase(HOST_PEER)
	return peers


func _on_view_ready(player_id: int, data: Dictionary) -> void:
	for peer_id: int in _remote_players():
		if _player_ids[peer_id] == player_id:
			# Les vues répètent les mêmes clés : compressées, elles tiennent
			# en général dans un seul paquet.
			var raw: PackedByteArray = var_to_bytes(data)
			_receive_view.rpc_id(
				peer_id, raw.size(), raw.compress(FileAccess.COMPRESSION_ZSTD)
			)


func _on_event_ready(player_id: int, data: Dictionary) -> void:
	for peer_id: int in _remote_players():
		if _player_ids[peer_id] == player_id:
			_receive_event.rpc_id(peer_id, data)


@rpc("any_peer", "call_remote", "reliable")
func _request_faction(faction: int) -> void:
	if is_host():
		_choose_faction_for(multiplayer.get_remote_sender_id(), faction)


## Le joueur est déduit de la connexion, jamais du contenu du message.
@rpc("any_peer", "call_remote", "reliable")
func _request_order(data: Dictionary) -> void:
	var sender: int = multiplayer.get_remote_sender_id()
	if _host == null or not _player_ids.has(sender):
		return
	var rejection: String = _host.receive_order(_player_ids[sender], data)
	if not rejection.is_empty():
		_receive_rejection.rpc_id(sender, rejection)


#endregion

#region Chez l'invité


func _on_connected_to_server() -> void:
	# Un hôte disparu sans prévenir est détecté en 5 à 10 secondes.
	var peer: ENetMultiplayerPeer = multiplayer.multiplayer_peer
	peer.get_peer(HOST_PEER).set_timeout(32, 5000, 10000)


func _on_connection_failed() -> void:
	_end.call_deferred("Aucune partie trouvée à cette adresse.")


func _on_server_disconnected() -> void:
	_end.call_deferred("L'hôte a quitté la partie.")


@rpc("authority", "call_remote", "reliable")
func _receive_refusal(reason: String) -> void:
	_end.call_deferred(reason)


@rpc("authority", "call_remote", "reliable")
func _receive_lobby(data: Dictionary) -> void:
	_lobby = Lobby.from_dict(data)
	lobby_changed.emit(_lobby)


@rpc("authority", "call_remote", "reliable")
func _receive_start() -> void:
	var client := RemoteMatchClient.new()
	client.order_sent.connect(
		func(data: Dictionary) -> void: _request_order.rpc_id(HOST_PEER, data)
	)
	_open_match(client)


## Une vue perdue est remplacée par la suivante : inutile de la renvoyer.
@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _receive_view(raw_size: int, compressed: PackedByteArray) -> void:
	if _client == null or raw_size > MAX_VIEW_BYTES:
		return
	var raw: PackedByteArray = compressed.decompress(raw_size, FileAccess.COMPRESSION_ZSTD)
	_client.view_received.emit(PlayerView.from_dict(bytes_to_var(raw) as Dictionary))


@rpc("authority", "call_remote", "reliable")
func _receive_event(data: Dictionary) -> void:
	if _client != null:
		_client.event_received.emit(MatchEvent.from_dict(data))


@rpc("authority", "call_remote", "reliable")
func _receive_rejection(reason: String) -> void:
	if _client != null:
		_client.order_rejected.emit(reason)

#endregion
