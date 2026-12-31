class_name UiValues
extends RefCounted
## Turns raw option values into what the player reads.
const PERCENT := ["render_scale", "brightness", "gamma", "ui_scale", "subtitle_size", "subtitle_backing", "motion_blur", "head_bob", "shake", "grain", "chromatic", "distortion", "vignette", "dof", "exposure_adapt", "smoothing"]
static func t(k: String) -> String: return TranslationServer.translate(StringName(k))
static func text(v: Variant, key: StringName) -> String:
	var group := String(key).get_slice("/", 0); var name := String(key).get_slice("/", 1)
	if v is bool: return t("UI_ON") if v else t("UI_OFF")
	match name:
		"fov": return "%d°" % roundi(v)
		"sensitivity", "ads_sensitivity": return "%.2f" % v
		"fps_limit": return t("OPT_UNLIMITED") if str(v) == "0" else str(v)
		"resolution": return t("OPT_NATIVE") if v == "native" else str(v).replace("x", " × ")
		"language": return {"en": "English", "zh_TW": "繁體中文"}[v]
	if group == "audio" and v is float: return UiText.percent(v)
	if name in PERCENT: return UiText.percent(v)
	return t("OPT_" + str(v).to_upper())
