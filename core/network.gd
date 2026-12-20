extends Node
# Autoload "Network": login por HTTP e conexão WebSocket com o servidor.
# Reconecta sozinho com espera crescente enquanto houver sessão.
signal message_received(msg: Dictionary)
signal connection_changed(connected: bool)
signal auth_failed
signal replaced
const SETTINGS := "user://combatentes.cfg"
var server_url := "http://localhost:3000"
var token := ""
var username := ""
var connected := false
var wants_connection := false
var socket: WebSocketPeer
var retry_in := 0.0
var retry_delay := 1.0
func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		server_url = cfg.get_value("server", "url", server_url)
		token = cfg.get_value("session", "token", "")
		username = cfg.get_value("session", "username", "")
func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("server", "url", server_url)
	cfg.set_value("session", "token", token)
	cfg.set_value("session", "username", username)
	cfg.save(SETTINGS)
func set_server_url(value: String) -> void:
	server_url = value.strip_edges().trim_suffix("/")
	_save()
func has_session() -> bool:
	return token != ""
func logout() -> void:
	close_socket()
	token = ""
	username = ""
	_save()
# Retorna {"ok": bool, "message": String}.
func authenticate(path: String, user: String, password: String) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 10.0
	add_child(req)
	var body := JSON.stringify({"username": user, "password": password})
	if req.request(server_url + path, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body) != OK:
		req.queue_free()
		return {"ok": false, "message": "Endereço do servidor inválido."}
	var res: Array = await req.request_completed
	req.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS:
		return {"ok": false, "message": "Não foi possível conectar ao servidor."}
	var data = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if res[1] >= 200 and res[1] < 300 and data is Dictionary:
		token = data.token
		username = data.user.username
		_save()
		return {"ok": true, "message": ""}
	var message := "Erro inesperado (%d)." % res[1]
	if data is Dictionary and data.has("message"):
		message = str(data.message)
	return {"ok": false, "message": message}
func open_socket() -> void:
	wants_connection = true
	if socket == null:
		_connect()
func close_socket() -> void:
	wants_connection = false
	if socket:
		socket.close(1000)
func _connect() -> void:
	socket = WebSocketPeer.new()
	socket.heartbeat_interval = 15.0
	socket.connect_to_url(server_url.replace("http", "ws") + "/ws?token=" + token.uri_encode())
func send(msg: Dictionary) -> bool:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	socket.send_text(JSON.stringify(msg))
	return true
func _set_connected(value: bool) -> void:
	if connected != value:
		connected = value
		connection_changed.emit(value)
func _process(delta: float) -> void:
	if socket == null:
		if wants_connection:
			retry_in -= delta
			if retry_in <= 0.0:
				_connect()
		return
	socket.poll()
	match socket.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			retry_delay = 1.0
			_set_connected(true)
			while socket and socket.get_available_packet_count() > 0:
				var data = JSON.parse_string(socket.get_packet().get_string_from_utf8())
				if data is Dictionary:
					message_received.emit(data)
		WebSocketPeer.STATE_CLOSED:
			var code := socket.get_close_code()
			socket = null
			_set_connected(false)
			if code == 4401:
				token = ""
				_save()
				wants_connection = false
				auth_failed.emit()
			elif code == 4000:
				wants_connection = false
				replaced.emit()
			elif wants_connection:
				retry_in = retry_delay
				retry_delay = minf(retry_delay * 2.0, 10.0)
