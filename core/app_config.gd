class_name AppConfig
extends RefCounted
# DEBUG=true usa o servidor local; DEBUG=false usa o servidor de produção (Render).
# Em builds exportados (Web, iOS...) não existe variável de ambiente em tempo de execução,
# então vale a constante abaixo. No editor e no desktop, a variável de ambiente DEBUG
# (true/false) tem prioridade:  DEBUG=true godot --path .
const DEBUG := false
const PRODUCTION_URL := "https://combatentes.onrender.com"
const LOCAL_URL := "http://localhost:3000"
static func is_debug() -> bool:
	var value := OS.get_environment("DEBUG").strip_edges().to_lower()
	if value != "":
		return value in ["true", "1", "yes"]
	return DEBUG
static func default_server_url() -> String:
	return LOCAL_URL if is_debug() else PRODUCTION_URL
# Aceita apenas http(s) e remove a barra final. Retorna "" se inválida.
static func normalize_url(value: String) -> String:
	var url := value.strip_edges().trim_suffix("/")
	if (url.begins_with("http://") or url.begins_with("https://")) and url.length() > 9 and not url.contains(" "):
		return url
	return ""
