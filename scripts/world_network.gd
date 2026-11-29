extends Node
class_name HHWorldNetwork

signal welcomed(snapshot: Dictionary)
signal rejected(reason: String)
signal disconnected
signal connection_error(message: String)
signal entities_updated(entities: Array)
signal player_joined(player: Dictionary)
signal player_left(character_id: String)
signal combat_event(event: Dictionary)
signal monster_action_event(event: Dictionary)
signal player_action_event(event: Dictionary)
signal pickup_event(event: Dictionary)
signal chat_event(event: Dictionary)
signal network_quality_updated(stats: Dictionary)

const BUILD := "0.1.0"
const EXTENSION_PATH := "res://bin/honghuang_native_net.gdextension"

var transport: Node
var expected_ticket := ""
var hello_sent := false
var world_ready := false
var heartbeat_timer: Timer
var heartbeat_watchdog_timer: Timer
var last_heartbeat_ack_msec := 0
var pending_heartbeat_msec: Array[int] = []
var pending_heartbeat_marked_missed := false
var network_rtt_ms := -1.0
var network_jitter_ms := -1.0
var heartbeat_ack_count := 0
var heartbeat_sent_count := 0
var heartbeat_missed_count := 0
var heartbeat_samples: Array[int] = []
var network_test_active := false
var network_test_failed := false
var network_test_samples: Array[float] = []
var pending_chat_frames: Dictionary = {}
var last_disconnect_reason := ""

func _ready() -> void:
	if not ClassDB.class_exists("EnetClient"):
		var load_status: int = GDExtensionManager.load_extension(EXTENSION_PATH)
		if load_status != 0 and not ClassDB.class_exists("EnetClient"):
			connection_error.emit("原生 ENet 扩展加载失败，状态码：" + str(load_status) + "。请先编译 NativeNet。")
			return
	if not ClassDB.class_exists("EnetClient"):
		connection_error.emit("扩展已加载但没有注册 EnetClient 类。")
		return
	var instance: Variant = ClassDB.instantiate("EnetClient")
	if not (instance is Node):
		connection_error.emit("无法创建 EnetClient 原生节点。")
		return
	transport = instance
	add_child(transport)
	transport.connected.connect(_on_connected)
	transport.connection_failed.connect(func():
		print("[WorldNetwork] connection_failed host_transport_connected=", transport.is_connected_to_server() if transport != null else false)
		connection_error.emit("无法连接世界服务器，请检查 UDP 地址、防火墙和服务状态。")
	)
	transport.disconnected.connect(_on_disconnected)
	transport.frame_received.connect(_on_frame_received)

func connect_with_ticket(host: String, port: int, ticket: String) -> Error:
	if transport == null:
		return ERR_UNCONFIGURED
	if ticket.is_empty() or ticket.length() > 128:
		return ERR_INVALID_PARAMETER
	expected_ticket = ticket
	last_disconnect_reason = ""
	print("[WorldNetwork] connect_requested host=", host, " port=", port, " ticket_length=", ticket.length())
	hello_sent = false
	world_ready = false
	last_heartbeat_ack_msec = 0
	pending_heartbeat_msec.clear()
	pending_heartbeat_marked_missed = false
	network_rtt_ms = -1.0
	network_jitter_ms = -1.0
	heartbeat_ack_count = 0
	heartbeat_sent_count = 0
	heartbeat_missed_count = 0
	heartbeat_samples.clear()
	network_test_active = false
	network_test_failed = false
	network_test_samples.clear()
	var error: Error = transport.connect_to_host(host, port)
	if error != OK:
		connection_error.emit("ENet 连接初始化失败，错误码：" + str(error))
		return error
	return OK

func _on_connected() -> void:
	print("[WorldNetwork] transport_connected; sending ClientHello")
	var frame := HHProtocolCodec.encode_client_hello(expected_ticket, BUILD)
	if frame.is_empty():
		rejected.emit("ClientHello 编码失败。")
		transport.disconnect_from_host()
		return
	var error: Error = transport.send_frame(frame)
	if error != OK:
		connection_error.emit("发送 ClientHello 失败，错误码：" + str(error))
		transport.disconnect_from_host()
		return
	hello_sent = true
	print("[WorldNetwork] ClientHello sent")

func is_world_ready() -> bool:
	return world_ready

func get_connection_diagnostics() -> Dictionary:
	var now := Time.get_ticks_msec()
	var ack_age := -1
	if last_heartbeat_ack_msec > 0:
		ack_age = maxi(0, now - last_heartbeat_ack_msec)
	return {
		"ready": world_ready,
		"rtt_ms": network_rtt_ms,
		"heartbeat_age_ms": ack_age,
		"heartbeat_ack_count": heartbeat_ack_count,
		"transport_connected": transport != null and transport.is_connected_to_server()
	}

func _process(_delta: float) -> void:
	if not world_ready or transport == null or pending_chat_frames.is_empty():
		return
	var now := Time.get_ticks_msec()
	for message_id in pending_chat_frames.keys():
		var pending: Dictionary = pending_chat_frames[message_id]
		var attempts := int(pending.get("attempts", 0))
		var delay_msec := mini(30000, 2000 * (1 << mini(attempts, 4)))
		if now - int(pending.get("last_sent_msec", now)) < delay_msec:
			continue
		var frame: PackedByteArray = pending.get("frame", PackedByteArray())
		if frame.is_empty():
			pending_chat_frames.erase(message_id)
			continue
		var send_error: Error = transport.send_frame(frame)
		pending["last_sent_msec"] = now
		if send_error == OK:
			pending["attempts"] = mini(attempts + 1, 5)
		pending_chat_frames[message_id] = pending

func send_input(move_x: float, move_z: float, sequence: int, jump: bool = false,
		flight_mode: bool = false, ascend: bool = false, descend: bool = false) -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	var payload := JSON.stringify({
		"sequence": sequence,
		"move_x": clampf(move_x, -1.0, 1.0),
		"move_z": clampf(move_z, -1.0, 1.0),
		"jump": jump,
		"flight_mode": flight_mode,
		"ascend": ascend,
		"descend": descend
	}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.INPUT_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame, false)

func send_attack(target_entity_id: String) -> Error:
	if not world_ready or transport == null or target_entity_id.is_empty() or target_entity_id.length() > 96:
		return ERR_INVALID_PARAMETER
	var payload := JSON.stringify({"target_entity_id": target_entity_id}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.ATTACK_COMMAND, payload)
	if frame.is_empty():
		push_error("[CombatAttack] frame encode failed target=" + target_entity_id)
		return ERR_INVALID_DATA
	print("[CombatAttack] client_send target=", target_entity_id, " world_ready=", world_ready)
	# Attack commands must be reliable: unlike continuous movement snapshots,
	# losing one attack packet makes a click appear to do nothing.
	var send_error: Error = transport.send_frame(frame, true)
	print("[CombatAttack] client_send_result target=", target_entity_id, " error=", send_error)
	return send_error


func send_spell_cast(spell_id: String, target_entity_id: String) -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	if spell_id not in ["fireball", "ice_bolt", "taunt", "revive", "life_mend", "guardian_aegis"] or target_entity_id.is_empty() or target_entity_id.length() > 96:
		return ERR_INVALID_PARAMETER
	var payload := JSON.stringify({"spell_id": spell_id, "target_entity_id": target_entity_id}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.SPELL_CAST_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame)

func send_consumable_use(item_id: String, quantity: int = 1) -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	if item_id.is_empty() or item_id.length() > 96 or quantity < 1 or quantity > 20:
		return ERR_INVALID_PARAMETER
	var raw_id := Crypto.new().generate_random_bytes(16).hex_encode()
	var request_id := "%s-%s-%s-%s-%s" % [raw_id.substr(0, 8), raw_id.substr(8, 4), raw_id.substr(12, 4), raw_id.substr(16, 4), raw_id.substr(20, 12)]
	var payload := JSON.stringify({"request_id": request_id, "item_id": item_id, "quantity": quantity}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.USE_CONSUMABLE_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame)

func send_hell_gate_teleport() -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	var frame := HHProtocolCodec.encode_frame(
		HHProtocolCodec.MessageType.HELL_GATE_TELEPORT_COMMAND,
		"{}".to_utf8_buffer()
	)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame, true)

func send_hell_trial_soul_lantern(lantern_id: String) -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	if lantern_id not in ["west", "east"]:
		return ERR_INVALID_PARAMETER
	var payload := JSON.stringify({"action": "rescue_soul_lantern", "lantern_id": lantern_id}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.HELL_TRIAL_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame, true)

func send_hell_trial_evidence(evidence_id: String, option_id: String) -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	if evidence_id.is_empty() or evidence_id.length() > 48 or option_id.is_empty() or option_id.length() > 48:
		return ERR_INVALID_PARAMETER
	var payload := JSON.stringify({"evidence_id": evidence_id, "option_id": option_id}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.HELL_TRIAL_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame, true)

func send_pickup(drop_id: String) -> Error:
	if not world_ready or transport == null or drop_id.is_empty() or drop_id.length() > 64:
		return ERR_INVALID_PARAMETER
	var payload := JSON.stringify({"drop_id": drop_id}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.PICKUP_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	return transport.send_frame(frame)

func send_chat(channel: String, content: String) -> Error:
	if not world_ready or transport == null:
		return ERR_UNCONFIGURED
	var normalized := content.strip_edges()
	if normalized.is_empty() or normalized.length() > 200:
		return ERR_INVALID_PARAMETER
	if channel not in ["nearby", "world", "cross_world"]:
		return ERR_INVALID_PARAMETER
	var raw_id := Crypto.new().generate_random_bytes(16).hex_encode()
	var message_id := "%s-%s-%s-%s-%s" % [raw_id.substr(0, 8), raw_id.substr(8, 4), raw_id.substr(12, 4), raw_id.substr(16, 4), raw_id.substr(20, 12)]
	var payload := JSON.stringify({
		"client_message_id": message_id,
		"channel": channel,
		"content": normalized
	}).to_utf8_buffer()
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.CHAT_SEND_COMMAND, payload)
	if frame.is_empty():
		return ERR_INVALID_DATA
	if pending_chat_frames.size() >= 128:
		return ERR_BUSY
	var send_error: Error = transport.send_frame(frame)
	if send_error == OK:
		pending_chat_frames[message_id] = {
			"frame": frame,
			"last_sent_msec": Time.get_ticks_msec(),
			"attempts": 0
		}
	return send_error

func _on_frame_received(bytes: PackedByteArray) -> void:
	var decoded := HHProtocolCodec.decode_frame(bytes)
	if not decoded.get("ok", false):
		rejected.emit("收到无效协议帧：" + str(decoded.get("error", "unknown")))
		transport.disconnect_from_host()
		return
	var message_type := int(decoded.get("type", 0))
	var payload: PackedByteArray = decoded.get("payload", PackedByteArray())
	match message_type:
		HHProtocolCodec.MessageType.SERVER_WELCOME:
			if not hello_sent:
				rejected.emit("收到未预期的 ServerWelcome。")
				transport.disconnect_from_host()
				return
			var parsed: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if parsed is Dictionary and not str(parsed.get("character_id", "")).strip_edges().is_empty() and not str(parsed.get("world_id", "")).strip_edges().is_empty() and not str(parsed.get("instance_id", "")).strip_edges().is_empty():
				world_ready = true
				last_disconnect_reason = ""
				print("[WorldNetwork] ServerWelcome accepted world=", str(parsed.get("world_id", "")), " character=", str(parsed.get("character_id", "")), " instance=", str(parsed.get("instance_id", "")))
				last_heartbeat_ack_msec = Time.get_ticks_msec()
				_start_heartbeat()
				welcomed.emit(parsed)
			else:
				rejected.emit("ServerWelcome 缺少有效的角色 ID、世界 ID 或实例 ID。")
				transport.disconnect_from_host()
		HHProtocolCodec.MessageType.SERVER_REJECT:
			var parsed_reject: Variant = JSON.parse_string(payload.get_string_from_utf8())
			var reason := str(parsed_reject.get("reason", "世界服务器拒绝进入。")) if parsed_reject is Dictionary else payload.get_string_from_utf8()
			print("[WorldNetwork] ServerReject reason=", reason)
			rejected.emit(reason)
			transport.disconnect_from_host()
		HHProtocolCodec.MessageType.HEARTBEAT_ACK:
			last_heartbeat_ack_msec = Time.get_ticks_msec()
			_record_heartbeat_ack(last_heartbeat_ack_msec)
		HHProtocolCodec.MessageType.ENTITY_SNAPSHOT:
			var snapshot: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if snapshot is Dictionary and snapshot.get("entities", []) is Array:
				entities_updated.emit(snapshot.get("entities", []))
		HHProtocolCodec.MessageType.PLAYER_JOINED:
			var joined: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if joined is Dictionary and not str(joined.get("character_id", "")).is_empty():
				player_joined.emit(joined)
			else:
				rejected.emit("收到无效的 PlayerJoined 事件。")
		HHProtocolCodec.MessageType.PLAYER_LEFT:
			var left: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if left is Dictionary and not str(left.get("character_id", "")).is_empty():
				player_left.emit(str(left.get("character_id", "")))
			else:
				rejected.emit("收到无效的 PlayerLeft 事件。")
		HHProtocolCodec.MessageType.COMBAT_EVENT:
			var combat: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if combat is Dictionary:
				if combat.has("accepted") or combat.has("damage"):
					print("[CombatAttack] server_event ", JSON.stringify(combat))
				combat_event.emit(combat)
			else:
				rejected.emit("收到无效的 CombatEvent。")
		HHProtocolCodec.MessageType.PLAYER_ACTION_EVENT:
			var player_action: Variant = JSON.parse_string(payload.get_string_from_utf8())
			var character_id := str(player_action.get("character_id", "")) if player_action is Dictionary else ""
			var action := str(player_action.get("action", "")) if player_action is Dictionary else ""
			if player_action is Dictionary and not character_id.is_empty() and character_id.length() <= 96 and action in ["attack", "hit", "cast"]:
				player_action_event.emit(player_action)
			else:
				rejected.emit("收到无效的 PlayerActionEvent。")
		HHProtocolCodec.MessageType.MONSTER_ACTION_EVENT:
			var monster_action: Variant = JSON.parse_string(payload.get_string_from_utf8())
			var source_id := str(monster_action.get("source_entity_id", "")) if monster_action is Dictionary else ""
			var target_id := str(monster_action.get("target_character_id", "")) if monster_action is Dictionary else ""
			var source := str(monster_action.get("source", "")) if monster_action is Dictionary else ""
			var action := str(monster_action.get("action", "")) if monster_action is Dictionary else ""
			var phase := str(monster_action.get("phase", "")) if monster_action is Dictionary else ""
			if monster_action is Dictionary and not source_id.is_empty() and source_id.length() <= 96 and not target_id.is_empty() and target_id.length() <= 96 and source == "monster" and action == "attack" and phase in ["windup", "impact"]:
				monster_action_event.emit(monster_action)
			else:
				rejected.emit("收到无效的 MonsterActionEvent。")
		HHProtocolCodec.MessageType.CHAT_EVENT:
			var chat: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if chat is Dictionary:
				var acknowledged_id := str(chat.get("client_message_id", ""))
				if not acknowledged_id.is_empty():
					pending_chat_frames.erase(acknowledged_id)
				chat_event.emit(chat)
			else:
				rejected.emit("收到无效的 ChatEvent。")
		HHProtocolCodec.MessageType.PICKUP_EVENT:
			var pickup: Variant = JSON.parse_string(payload.get_string_from_utf8())
			if pickup is Dictionary:
				pickup_event.emit(pickup)
			else:
				rejected.emit("收到无效的 PickupEvent。")
		_:
			rejected.emit("收到未知服务端消息类型：" + str(message_type))
			transport.disconnect_from_host()


func request_network_test() -> Error:
	return start_network_test()


func start_network_test() -> Error:
	if not world_ready or transport == null or not transport.is_connected_to_server():
		return ERR_UNCONFIGURED
	if network_test_active or not pending_heartbeat_msec.is_empty():
		return ERR_BUSY
	network_test_samples.clear()
	network_test_failed = false
	network_test_active = true
	var error := _send_heartbeat()
	if error != OK:
		network_test_active = false
		network_test_failed = true
		_emit_network_quality()
	return error


func get_network_stats() -> Dictionary:
	var connected: bool = world_ready and transport != null and is_instance_valid(transport) and transport.is_connected_to_server()
	var sample_count := heartbeat_samples.size()
	var minimum_rtt := -1
	var maximum_rtt := -1
	var average_rtt := -1.0
	var jitter := network_jitter_ms
	if sample_count > 0:
		minimum_rtt = heartbeat_samples[0]
		maximum_rtt = heartbeat_samples[0]
		var total := 0.0
		var jitter_total := 0.0
		for index in range(sample_count):
			var sample := heartbeat_samples[index]
			minimum_rtt = mini(minimum_rtt, sample)
			maximum_rtt = maxi(maximum_rtt, sample)
			total += float(sample)
			if index > 0:
				jitter_total += absf(float(sample - heartbeat_samples[index - 1]))
		average_rtt = total / float(sample_count)
		if sample_count > 1:
			jitter = jitter_total / float(sample_count - 1)
	var ack_age := -1
	if last_heartbeat_ack_msec > 0:
		ack_age = maxi(Time.get_ticks_msec() - last_heartbeat_ack_msec, 0)
	var loss_percent := 0.0
	if heartbeat_sent_count > 0:
		loss_percent = minf(100.0, float(heartbeat_missed_count) * 100.0 / float(heartbeat_sent_count))
	return {
		"connected": connected,
		"world_ready": world_ready,
		"rtt_ms": network_rtt_ms if connected else -1.0,
		"average_rtt_ms": average_rtt,
		"min_rtt_ms": minimum_rtt,
		"max_rtt_ms": maximum_rtt,
		"jitter_ms": jitter,
		"sample_count": sample_count,
		"missed_probes": heartbeat_missed_count,
		"ack_age_ms": ack_age,
		"test_pending": not pending_heartbeat_msec.is_empty(),
		"test_active": network_test_active,
		"test_failed": network_test_failed,
		"test_samples": network_test_samples.size(),
		"test_average_ms": _network_test_average(),
		"test_min_ms": _network_test_min(),
		"test_max_ms": _network_test_max(),
		"sent": heartbeat_sent_count,
		"acks": heartbeat_ack_count,
		"heartbeat_loss_percent": loss_percent
	}


func _start_heartbeat() -> void:
	if heartbeat_timer == null:
		heartbeat_timer = Timer.new()
		heartbeat_timer.wait_time = 3.0
		heartbeat_timer.one_shot = false
		heartbeat_timer.timeout.connect(_send_heartbeat)
		add_child(heartbeat_timer)
	if heartbeat_watchdog_timer == null:
		heartbeat_watchdog_timer = Timer.new()
		heartbeat_watchdog_timer.wait_time = 5.0
		heartbeat_watchdog_timer.one_shot = false
		heartbeat_watchdog_timer.timeout.connect(_check_heartbeat_timeout)
		add_child(heartbeat_watchdog_timer)
	heartbeat_timer.start()
	heartbeat_watchdog_timer.start()


func _check_heartbeat_timeout() -> void:
	if not world_ready or last_heartbeat_ack_msec <= 0:
		return
	if Time.get_ticks_msec() - last_heartbeat_ack_msec <= 30000:
		return
	world_ready = false
	last_disconnect_reason = "heartbeat_timeout_30s"
	print("[WorldNetwork] heartbeat_timeout age_ms=", Time.get_ticks_msec() - last_heartbeat_ack_msec, " sent=", heartbeat_sent_count, " ack=", heartbeat_ack_count, " missed=", heartbeat_missed_count)
	connection_error.emit("世界服务器超过 30 秒未响应心跳，正在断开连接以便重新连接。")
	if transport != null:
		transport.disconnect_from_host()


func _send_heartbeat() -> Error:
	if transport == null or not transport.is_connected_to_server():
		return ERR_UNCONFIGURED
	var now := Time.get_ticks_msec()
	# HEARTBEAT_ACK has no request ID. Keep one probe outstanding so a delayed
	# acknowledgement cannot be attributed to a newer heartbeat.
	if not pending_heartbeat_msec.is_empty():
		var pending_age := now - pending_heartbeat_msec[0]
		if pending_age >= 10000 and not pending_heartbeat_marked_missed:
			heartbeat_missed_count += 1
			pending_heartbeat_marked_missed = true
			if network_test_active:
				network_test_active = false
				network_test_failed = true
			_emit_network_quality()
		return ERR_BUSY
	var frame := HHProtocolCodec.encode_frame(HHProtocolCodec.MessageType.HEARTBEAT, PackedByteArray())
	if frame.is_empty():
		return ERR_INVALID_DATA
	var error: Error = transport.send_frame(frame)
	if error == OK:
		pending_heartbeat_msec.append(now)
		pending_heartbeat_marked_missed = false
		heartbeat_sent_count += 1
		_emit_network_quality()
	else:
		if network_test_active:
			network_test_active = false
			network_test_failed = true
		_emit_network_quality()
		connection_error.emit("发送心跳失败，错误码：" + str(error))
	return error


func _record_heartbeat_ack(now: int) -> void:
	if pending_heartbeat_msec.is_empty():
		_emit_network_quality()
		return
	var sent_at: int = pending_heartbeat_msec.pop_front()
	pending_heartbeat_marked_missed = false
	var sample := maxi(0, now - sent_at)
	if network_rtt_ms < 0.0:
		network_rtt_ms = float(sample)
	else:
		var previous := network_rtt_ms
		network_rtt_ms = previous * 0.8 + float(sample) * 0.2
		var delta := absf(float(sample) - previous)
		network_jitter_ms = delta if network_jitter_ms < 0.0 else network_jitter_ms * 0.8 + delta * 0.2
	heartbeat_ack_count += 1
	heartbeat_samples.append(sample)
	if heartbeat_samples.size() > 20:
		heartbeat_samples.pop_front()
	if network_test_active:
		network_test_samples.append(float(sample))
		if network_test_samples.size() >= 5:
			network_test_active = false
			network_test_failed = false
		else:
			call_deferred("_send_heartbeat")
	_emit_network_quality()


func _emit_network_quality() -> void:
	network_quality_updated.emit(get_network_stats())


func _network_test_average() -> float:
	if network_test_samples.is_empty():
		return -1.0
	var total := 0.0
	for sample in network_test_samples:
		total += sample
	return total / float(network_test_samples.size())


func _network_test_min() -> float:
	if network_test_samples.is_empty():
		return -1.0
	var result := network_test_samples[0]
	for sample in network_test_samples:
		result = minf(result, sample)
	return result


func _network_test_max() -> float:
	if network_test_samples.is_empty():
		return -1.0
	var result := network_test_samples[0]
	for sample in network_test_samples:
		result = maxf(result, sample)
	return result


func _on_disconnected() -> void:
	print("[WorldNetwork] transport_disconnected reason=", last_disconnect_reason, " hello_sent=", hello_sent, " heartbeat_sent=", heartbeat_sent_count, " heartbeat_ack=", heartbeat_ack_count, " heartbeat_missed=", heartbeat_missed_count)
	world_ready = false
	network_test_active = false
	network_test_failed = false
	network_test_samples.clear()
	pending_heartbeat_marked_missed = false
	pending_heartbeat_msec.clear()
	_emit_network_quality()
	if heartbeat_timer != null:
		heartbeat_timer.stop()
	if heartbeat_watchdog_timer != null:
		heartbeat_watchdog_timer.stop()
	disconnected.emit()


func close() -> void:
	if heartbeat_timer != null:
		heartbeat_timer.stop()
	if heartbeat_watchdog_timer != null:
		heartbeat_watchdog_timer.stop()
	if transport != null:
		transport.disconnect_from_host()


