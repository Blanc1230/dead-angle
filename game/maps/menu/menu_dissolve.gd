extends CompositorEffect
## Dissolve between two camera moves of one camera: keeps the last picture of the old move and lets it fade over the
## new one. Works on the 3D picture before enlarging and tone mapping, so the interface above is never part of it and
## it costs two small compute passes instead of a second view of the house.
var _rd: RenderingDevice
var _shader := RID()
var _pipe := RID()
var _held := RID()
var _size := Vector2i.ZERO
var _amount := 0.0
var _keep := false

const SHADER := "res://maps/shaders/menu_dissolve.glsl"
static func supported() -> bool: return ResourceLoader.exists(SHADER) and DisplayServer.get_name() != "headless" and RenderingServer.get_rendering_device() != null

func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT; access_resolved_color = true; enabled = false
	RenderingServer.call_on_render_thread(_prepare)

## The picture of this frame is stored and shown unchanged.
func keep() -> void: enabled = true; RenderingServer.call_on_render_thread(_order.bind(true, 0.0))
## 1 shows only the stored picture, 0 only the new one.
func show_held(amount: float) -> void: enabled = amount > 0.0; RenderingServer.call_on_render_thread(_order.bind(false, amount))
func _order(store: bool, amount: float) -> void: _keep = store; _amount = amount

func _prepare() -> void:
	_rd = RenderingServer.get_rendering_device(); var spirv := (load(SHADER) as RDShaderFile).get_spirv()
	_shader = _rd.shader_create_from_spirv(spirv); _pipe = _rd.compute_pipeline_create(_shader)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE: RenderingServer.call_on_render_thread(_free_all.bind(_rd, _held, _shader))
static func _free_all(rd: RenderingDevice, held: RID, shader: RID) -> void:
	if rd == null: return
	if held.is_valid(): rd.free_rid(held)
	if shader.is_valid(): rd.free_rid(shader)            # the pipeline goes with it

func _render_callback(_type: int, data: RenderData) -> void:
	var b := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if b == null or not _pipe.is_valid(): return
	var size := b.get_internal_size()
	if size.x < 8 or size.y < 8: return
	if _keep and size != _size: _allocate(size)
	if size != _size: return                             # the window changed during the dissolve: show the new picture
	var sets: Array[RDUniform] = []
	for t: RID in [b.get_color_layer(0), _held]:
		var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.binding = sets.size(); u.add_id(t); sets.append(u)
	var push := PackedByteArray(); push.resize(16); push.encode_s32(0, size.x); push.encode_s32(4, size.y); push.encode_float(8, _amount); push.encode_float(12, 1.0 if _keep else 0.0)
	var l := _rd.compute_list_begin(); _rd.compute_list_bind_compute_pipeline(l, _pipe); _rd.compute_list_bind_uniform_set(l, UniformSetCacheRD.get_cache(_shader, 0, sets), 0)
	_rd.compute_list_set_push_constant(l, push, push.size()); _rd.compute_list_dispatch(l, ceili(size.x / 8.0), ceili(size.y / 8.0), 1); _rd.compute_list_end()

func _allocate(size: Vector2i) -> void:
	if _held.is_valid(): _rd.free_rid(_held)
	var f := RDTextureFormat.new(); f.width = size.x; f.height = size.y; f.format = RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT; f.usage_bits = RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	_held = _rd.texture_create(f, RDTextureView.new()); _size = size
