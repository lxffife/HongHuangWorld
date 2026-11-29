extends RefCounted


## Validation shared by the login, registration and first-character forms.
## This class deliberately has no UI or network dependencies.

static func validate_api_base(raw_api_base: String) -> String:
	var api_base := raw_api_base.strip_edges().trim_suffix("/")
	if not api_base.begins_with("http://") and not api_base.begins_with("https://"):
		return "中心服地址必须以 http:// 或 https:// 开头。"
	return ""

static func validate_login(raw_api_base: String, username: String, password: String) -> String:
	var api_error := validate_api_base(raw_api_base)
	if not api_error.is_empty():
		return api_error
	if username.strip_edges().is_empty() or password.is_empty():
		return "请输入账号和密码。"
	return ""

static func validate_registration(raw_api_base: String, username: String, email: String, password: String) -> String:
	var api_error := validate_api_base(raw_api_base)
	if not api_error.is_empty():
		return api_error

	var normalized_username := username.strip_edges()
	var username_regex := RegEx.new()
	username_regex.compile("^[A-Za-z0-9_]{3,32}$")
	if username_regex.search(normalized_username) == null:
		return "账号格式不正确：请输入 3–32 位英文字母、数字或下划线。"
	if password.length() < 12 or password.length() > 72:
		return "密码长度必须为 12–72 个字符。"

	var normalized_email := email.strip_edges()
	if not normalized_email.is_empty() and (not normalized_email.contains("@") or normalized_email.length() > 254):
		return "邮箱格式不正确，或留空。"
	return ""

static func validate_character_name(character_name: String) -> String:
	var normalized_name := character_name.strip_edges()
	if normalized_name.length() < 2 or normalized_name.length() > 24:
		return "角色名长度必须为 2–24 个字符。"
	return ""
