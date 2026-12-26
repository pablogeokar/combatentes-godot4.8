extends Node
# Autoload "Network": login por HTTP e conexão WebSocket com o servidor.
# Reconecta sozinho com espera crescente enquanto houver sessão.
signal message_received(msg: Dictionary)
signal connection_changed(connected: bool)
signal auth_failed
signal replaced
const SETTINGS := "user://combatentes.cfg"
var server_url := ""
var custom_url := ""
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
		custom_url = AppConfig.normalize_url(str(cfg.get_value("server", "custom_url", "")))
		token = cfg.get_value("session", "token", "")
		username = cfg.get_value("session", "username", "")
	server_url = custom_url if custom_url != "" else AppConfig.default_server_url()
func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("server", "custom_url", custom_url)
	cfg.set_value("session", "token", token)
	cfg.set_value("session", "username", username)
	cfg.save(SETTINGS)
# Salva um endereço personalizado. Retorna false se o endereço for inválido.
# Trocar de servidor encerra a sessão, pois o token só vale no servidor que o emitiu.
func set_server_url(value: String) -> bool:
	var url := AppConfig.normalize_url(value)
	if url == "":
		return false
	if url != server_url:
		logout()
	custom_url = "" if url == AppConfig.default_server_url() else url
	server_url = url
	_save()
	return true
func reset_server_url() -> void:
	set_server_url(AppConfig.default_server_url())
func is_default_server() -> bool:
	return custom_url == ""
func websocket_url() -> String:
	var rest := server_url.substr(server_url.find("://") + 3)
	return ("wss://" if server_url.begins_with("https") else "ws://") + rest + "/ws?token=" + token.uri_encode()
func has_session() -> bool:
	return token != ""
func logout() -> void:
	close_socket()
	token = ""
	username = ""
	_save()
# Retorna {"ok": bool, "message": String}.
func authenticate(path: String, user: String, password: String, active := Callable()) -> Dictionary:
	var req := HTTPRequest.new()
	req.timeout = 70.0 # o plano gratuito do Render leva cerca de 1 min para acordar
	add_child(req)
	var body := JSON.stringify({"username": user, "password": password})
	if req.request(server_url + path, ["Content-Type: application/json"], HTTPClient.METHOD_POST, body) != OK:
		req.queue_free()
		return {"ok": false, "message": "Endereço do servidor inválido."}
	var res: Array = await req.request_completed
	req.queue_free()
	if not active.is_null() and (not active.is_valid() or not active.call()):
		return {"ok": false, "message": "Login cancelado."}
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
	socket.connect_to_url(websocket_url())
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

# Read or save the authenticated user's formations, independently of the match socket.
func formations(payload := {}) -> Dictionary:
	if not has_session():
		return {"ok": false, "status": 401, "message": "Entre na sua conta."}
	var session := token
	var req := HTTPRequest.new()
	req.timeout = 70.0
	add_child(req)
	var headers := PackedStringArray(["Authorization: Bearer " + session, "Content-Type: application/json"])
	var method := HTTPClient.METHOD_GET if payload.is_empty() else HTTPClient.METHOD_POST
	var body := "" if payload.is_empty() else JSON.stringify(payload)
	var failure := {"ok": false, "message": "Servidor indisponível. Tente novamente ou use o dispositivo."}
	var route := "/formations/edit" if payload.has("action") else "/formations"
	if req.request(server_url + route, headers, method, body) != OK:
		req.queue_free()
		return failure
	var res: Array = await req.request_completed
	req.queue_free()
	if session != token or res[0] != HTTPRequest.RESULT_SUCCESS:
		return failure
	if res[1] == 401:
		return {"ok": false, "status": 401, "message": "Sessão expirada. Entre novamente."}
	var data = JSON.parse_string((res[3] as PackedByteArray).get_string_from_utf8())
	if not data is Dictionary:
		return failure
	if res[1] == 400:
		return {"ok": false, "message": "Verifique o nome e o posicionamento das peças."}
	if res[1] == 412:
		return {"ok": false, "status": 412, "message": "A formação mudou ou foi excluída. Atualize a lista."}
	if res[1] == 409:
		return {"ok": false, "status": 409, "message": "Este nome já existe na conta."}
	if res[1] != 200:
		return failure
	return {"ok": true, "entries": data.get("formations", [])}
