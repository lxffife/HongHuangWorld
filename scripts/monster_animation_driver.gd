extends RefCounted
class_name HHMonsterAnimationDriver

# Optional native-animation adapter for imported monster GLBs. The existing
# procedural archetype animation remains the fallback for missing clips.
const STATE_TOKENS := {
	"idle": ["idle", "stand", "breath", "wait", "rest"],
	"move": ["walk", "run", "move", "locomotion", "jog", "gallop", "fly", "flap", "hover"],
	"attack": ["attack", "atk", "slash", "swing", "bite", "cast", "strike", "kick", "kicks", "stomp", "pounce"],
	"hit": ["hit", "hurt", "damage", "react", "stagger"],
	"death": ["death", "die", "dead", "down", "fall"]
}

static func get_rank_profile(rank: String) -> Dictionary:
	# Presentation-only tuning. Never changes server attack cadence or damage.
	match rank:
		"elite":
			return {
				"stride_rate": 1.08,
				"attack_amplitude": 1.12,
				"hit_duration": 0.28,
				"hit_scale": 0.13,
				"death_duration": 1.35,
				"death_tilt": 0.50,
				"death_shrink": 0.76
			}
		"boss":
			return {
				"stride_rate": 0.82,
				"attack_amplitude": 1.28,
				"hit_duration": 0.34,
				"hit_scale": 0.16,
				"death_duration": 1.65,
				"death_tilt": 0.58,
				"death_shrink": 0.68
			}
		_:
			return {
				"stride_rate": 1.0,
				"attack_amplitude": 1.0,
				"hit_duration": 0.24,
				"hit_scale": 0.10,
				"death_duration": 1.15,
				"death_tilt": 0.42,
				"death_shrink": 0.72
			}


static func get_attack_clip_progress(phase: String, progress: float, attack_style: String = "melee", rank: String = "normal") -> float:
	var normalized := clampf(progress, 0.0, 1.0)
	var windup_end := 0.44
	var impact_end := 0.78
	match attack_style:
		"heavy_slam":
			windup_end = 0.56 if rank == "boss" else 0.52
			impact_end = 0.84 if rank == "boss" else 0.82
		"frost_bolt", "poison_bolt", "soul_bolt":
			windup_end = 0.36 if rank == "boss" else 0.32
			impact_end = 0.70 if rank == "boss" else 0.68
		_:
			windup_end = 0.46 if rank == "boss" else 0.42
			impact_end = 0.80 if rank == "boss" else 0.76
	match phase:
		"windup":
			return normalized * windup_end
		"impact":
			return lerpf(windup_end, impact_end, normalized)
		"recovery":
			return lerpf(impact_end, 1.0, normalized)
		_:
			return -1.0


static func _attack_clip_tokens(attack_style: String) -> Array[String]:
	match attack_style:
		"heavy_slam":
			return ["heavyslam", "slam", "smash", "stomp", "powerattack", "heavyattack", "attack"]
		"frost_bolt", "poison_bolt", "soul_bolt":
			return ["cast", "spell", "magic", "shoot", "ranged", "projectile", "attack"]
		_:
			return ["melee", "slash", "swing", "strike", "bite", "attack"]


static func inspect_animation_track_target(animation_player: AnimationPlayer, track_path: NodePath) -> Dictionary:
	# Animation track paths are relative to AnimationPlayer.root_node. Strip
	# subnames before resolving the scene node; subnames on Skeleton3D tracks
	# conventionally identify the animated bone.
	var node_path_text := str(track_path.get_concatenated_names())
	var target_node: Node = null
	if is_instance_valid(animation_player):
		var animation_root := animation_player.get_node_or_null(animation_player.root_node)
		if is_instance_valid(animation_root):
			var target_path := NodePath(node_path_text) if not node_path_text.is_empty() else NodePath(".")
			target_node = animation_root.get_node_or_null(target_path)
	var result := {
		"path": str(track_path),
		"node_path": node_path_text,
		"target_resolved": is_instance_valid(target_node),
		"target_type": target_node.get_class() if is_instance_valid(target_node) else "",
		"subnames": [],
		"bone_binding_checked": false,
		"bone_binding_valid": true,
		"bone_name": "",
		"reason": ""
	}
	var subnames: Array[String] = []
	for index in range(track_path.get_subname_count()):
		subnames.append(str(track_path.get_subname(index)))
	result["subnames"] = subnames
	if not is_instance_valid(target_node):
		result["reason"] = "unresolved_node_path"
		return result
	if target_node is Skeleton3D and not subnames.is_empty():
		var bone_name := subnames[0]
		result["bone_binding_checked"] = true
		result["bone_name"] = bone_name
		var skeleton := target_node as Skeleton3D
		var bone_index := skeleton.find_bone(bone_name)
		result["bone_binding_valid"] = bone_index >= 0
		if bone_index < 0:
			result["reason"] = "missing_skeleton_bone"
	return result


static func get_clip_quality(animation: Animation, animation_player: AnimationPlayer = null) -> Dictionary:
	if animation == null:
		return {"usable": false, "reason": "missing_animation", "length_seconds": 0.0, "track_count": 0, "keyed_track_count": 0, "key_count": 0, "value_key_count": 0}
	var track_count := animation.get_track_count()
	var keyed_track_count := 0
	var key_count := 0
	var value_key_count := 0
	var track_details: Array[Dictionary] = []
	var unresolved_target_count := 0
	var invalid_bone_binding_count := 0
	for track_index in range(track_count):
		var track_keys := animation.track_get_key_count(track_index)
		var track_type := int(animation.track_get_type(track_index))
		var track_path := animation.track_get_path(track_index)
		var track_detail := {
			"path": str(track_path),
			"type": track_type,
			"key_count": track_keys
		}
		if is_instance_valid(animation_player):
			var binding := inspect_animation_track_target(animation_player, track_path)
			track_detail["binding"] = binding
			if not bool(binding.get("target_resolved", false)):
				unresolved_target_count += 1
			if bool(binding.get("bone_binding_checked", false)) and not bool(binding.get("bone_binding_valid", true)):
				invalid_bone_binding_count += 1
		track_details.append(track_detail)
		if track_keys <= 0:
			continue
		keyed_track_count += 1
		key_count += track_keys
		if track_type in [Animation.TYPE_VALUE, Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D, Animation.TYPE_SCALE_3D, Animation.TYPE_BLEND_SHAPE, Animation.TYPE_BEZIER]:
			value_key_count += track_keys
	var valid_length := animation.length >= 0.05
	var rig_binding_valid := invalid_bone_binding_count == 0
	var usable := valid_length and keyed_track_count > 0 and value_key_count > 0 and rig_binding_valid
	var reason := ""
	if not valid_length:
		reason = "clip_too_short"
	elif keyed_track_count <= 0:
		reason = "no_keyframes"
	elif value_key_count <= 0:
		reason = "method_tracks_only"
	elif not rig_binding_valid:
		reason = "invalid_skeleton_bone_binding"
	return {
		"usable": usable,
		"reason": reason,
		"length_seconds": snappedf(animation.length, 0.001),
		"track_count": track_count,
		"keyed_track_count": keyed_track_count,
		"key_count": key_count,
		"value_key_count": value_key_count,
		"rig_binding_valid": rig_binding_valid,
		"unresolved_target_count": unresolved_target_count,
		"invalid_bone_binding_count": invalid_bone_binding_count,
		"tracks": track_details
	}


static func is_usable_clip(animation: Animation) -> bool:
	return bool(get_clip_quality(animation).get("usable", false))


static func _attack_clip_score(clip_name: String, attack_style: String) -> int:
	var normalized := clip_name.to_lower().replace("_", "").replace("-", "").replace(" ", "")
	var best_score := -1
	var tokens := _attack_clip_tokens(attack_style)
	for index in range(tokens.size()):
		var token := tokens[index]
		if normalized.contains(token):
			var specificity := 30 if index < tokens.size() - 1 else 5
			best_score = maxi(best_score, specificity + token.length())
	return best_score


static func apply_attack_phase(root: Node3D, phase: String, progress: float, fade_seconds: float = 0.08, attack_style: String = "melee", rank: String = "normal") -> bool:
	if not is_instance_valid(root):
		return false
	var clip_progress := get_attack_clip_progress(phase, progress, attack_style, rank)
	if clip_progress < 0.0:
		return false
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return false
	var cache: Dictionary = root.get_meta("monster_animation_clip_cache", {})
	var cache_key := "attack:" + attack_style
	var selected_clip := str(cache.get(cache_key, ""))
	var selected_player: AnimationPlayer
	if not selected_clip.is_empty():
		for candidate in players:
			var player := candidate as AnimationPlayer
			if is_instance_valid(player) and player.has_animation(selected_clip) and is_usable_clip(player.get_animation(selected_clip)):
				selected_player = player
				break
	if not is_instance_valid(selected_player):
		if not selected_clip.is_empty():
			cache.erase(cache_key)
		var best_score := -1
		for candidate in players:
			var player := candidate as AnimationPlayer
			if not is_instance_valid(player):
				continue
			for animation_name in player.get_animation_list():
				var clip := str(animation_name)
				var animation := player.get_animation(clip)
				if not is_usable_clip(animation):
					continue
				var score := _attack_clip_score(clip, attack_style)
				var quality := get_clip_quality(animation)
				score += mini(int(quality.get("key_count", 0)), 20)
				if score > best_score:
					best_score = score
					selected_player = player
					selected_clip = clip
		if not is_instance_valid(selected_player) or selected_clip.is_empty() or best_score < 0:
			return false
		cache[cache_key] = selected_clip
		root.set_meta("monster_animation_clip_cache", cache)
	var animation := selected_player.get_animation(selected_clip)
	if not is_usable_clip(animation):
		cache.erase(cache_key)
		root.set_meta("monster_animation_clip_cache", cache)
		return false
	if selected_player.current_animation != selected_clip:
		selected_player.play(selected_clip, maxf(fade_seconds, 0.0))
	selected_player.pause()
	selected_player.seek(animation.length * clip_progress, true)
	root.set_meta("monster_attack_clip_name", selected_clip)
	root.set_meta("monster_attack_clip_style", attack_style)
	root.set_meta("monster_attack_clip_progress", clip_progress)
	return true


static func apply_state(root: Node3D, state: String, fade_seconds: float = 0.14) -> bool:
	if not is_instance_valid(root) or not STATE_TOKENS.has(state):
		return false
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return false
	var cache: Dictionary = root.get_meta("monster_animation_clip_cache", {})
	var selected_player: AnimationPlayer
	var selected_clip := str(cache.get(state, ""))
	if not selected_clip.is_empty():
		for candidate in players:
			var animation_player := candidate as AnimationPlayer
			if is_instance_valid(animation_player) and animation_player.has_animation(selected_clip) and is_usable_clip(animation_player.get_animation(selected_clip)):
				selected_player = animation_player
				break
	if not is_instance_valid(selected_player):
		if not selected_clip.is_empty():
			cache.erase(state)
		var best_score := -1
		for candidate in players:
			var animation_player := candidate as AnimationPlayer
			if not is_instance_valid(animation_player):
				continue
			var clip := _find_clip(animation_player, state)
			if clip.is_empty():
				continue
			var animation := animation_player.get_animation(clip)
			if not is_usable_clip(animation):
				continue
			var quality := get_clip_quality(animation)
			var score := _clip_score(clip, state) + mini(int(quality.get("key_count", 0)), 20)
			if score > best_score:
				best_score = score
				selected_player = animation_player
				selected_clip = clip
		if not is_instance_valid(selected_player) or selected_clip.is_empty():
			return false
		cache[state] = selected_clip
		root.set_meta("monster_animation_clip_cache", cache)
	if selected_player.current_animation == selected_clip:
		return true
	selected_player.play(selected_clip, maxf(fade_seconds, 0.0))
	return true


static func _find_clip(player: AnimationPlayer, state: String) -> String:
	var best_name := ""
	var best_score := -1
	for animation_name in player.get_animation_list():
		var clip := str(animation_name)
		var normalized := clip.to_lower().replace("_", "").replace("-", "").replace(" ", "")
		if normalized in ["reset", "default", "tpose", "bindpose"]:
			continue
		var animation := player.get_animation(clip)
		if not is_usable_clip(animation):
			continue
		var quality := get_clip_quality(animation)
		var score := _clip_score(clip, state) + mini(int(quality.get("key_count", 0)), 20)
		if score > best_score:
			best_score = score
			best_name = clip
	return best_name if best_score >= 0 else ""


static func _clip_score(clip_name: String, state: String) -> int:
	var normalized := clip_name.to_lower().replace("_", "").replace("-", "").replace(" ", "")
	var best_score := -1
	for token in STATE_TOKENS[state]:
		if normalized.contains(token):
			best_score = maxi(best_score, 10 + token.length())
	return best_score
