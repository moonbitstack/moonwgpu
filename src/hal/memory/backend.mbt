// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A buffer as this backend keeps it: its descriptor, its bytes, and whether
/// it has been destroyed.
pub struct BufferRecord {
  descriptor : @types.BufferDescriptor
  data : Array[Byte]
  mut destroyed : Bool
}

///|
/// A texture as this backend keeps it: its descriptor and one tightly packed
/// array of bytes per mip level, all array layers one after another.
pub struct TextureRecord {
  descriptor : @types.TextureDescriptor
  levels : Array[Array[Byte]]
  mut destroyed : Bool
}

///|
/// The texture formats and limits a `Backend` was built with.
pub(all) struct Capabilities {
  limits : @types.Limits
  features : @types.Features
}

///|
/// A compiled shader module together with its compiler diagnostics.
pub struct ShaderModuleRecord {
  descriptor : @types.ShaderModuleDescriptor
  messages : Array[@types.CompilationMessage]
}

///|
/// A backend that holds everything in memory.
///
/// Pipelines, layouts and shader modules are stored as they were described;
/// nothing is compiled, because this backend has no shader compiler. What it
/// does execute is every command that moves bytes: clears and the four copies,
/// which is what makes the read-back path testable without a GPU.
pub struct Backend {
  limits : @types.Limits
  features : @types.Features
  buffers : @stlseq.SlotMap[BufferRecord]
  textures : @stlseq.SlotMap[TextureRecord]
  surface_textures : Map[UInt64, TextureRecord]
  views : @stlseq.SlotMap[@types.TextureViewDescriptor]
  samplers : @stlseq.SlotMap[@types.SamplerDescriptor]
  shader_modules : @stlseq.SlotMap[ShaderModuleRecord]
  bind_group_layouts : @stlseq.SlotMap[@types.BindGroupLayoutDescriptor]
  bind_groups : @stlseq.SlotMap[@types.BindGroupDescriptor]
  pipeline_layouts : @stlseq.SlotMap[@types.PipelineLayoutDescriptor]
  render_pipelines : @stlseq.SlotMap[@types.RenderPipelineDescriptor]
  compute_pipelines : @stlseq.SlotMap[@types.ComputePipelineDescriptor]
  query_sets : @stlseq.SlotMap[@types.QuerySetDescriptor]
  external_textures : @stlseq.SlotMap[@types.ExternalTextureDescriptor]
  submitted : Array[Array[@types.Command]]
}

///|
fn[T] pack_key(key : @stlseq.SlotKey[T]) -> UInt64 {
  ((key.generation.to_uint64() + 1UL) << 32) |
  key.index.reinterpret_as_uint().to_uint64()
}

///|
fn[T] unpack_key(raw : UInt64) -> @stlseq.SlotKey[T]? {
  let hi = raw >> 32
  if hi == 0UL {
    return None
  }
  let generation = (hi - 1UL).to_uint()
  let index = (raw & 0xFFFF_FFFFUL).to_uint().reinterpret_as_int()
  Some({ index, generation, })
}

///|
fn[T] slot_get(map : @stlseq.SlotMap[T], raw : UInt64) -> T? {
  match unpack_key(raw) {
    Some(key) => map.get(key)
    None => None
  }
}

///|
fn Backend::texture_record(self : Backend, raw : UInt64) -> TextureRecord? {
  match slot_get(self.textures, raw) {
    Some(record) => Some(record)
    None => self.surface_textures.get(raw)
  }
}

///|
/// A backend offering the limits and features every WebGPU implementation must
/// offer, and nothing optional.
pub fn Backend::new() -> Backend {
  Backend::with_capabilities({
    limits: @types.Limits::webgpu(),
    features: @types.Features::none(),
  })
}

///|
/// A backend that advertises the given limits and features, so that a test can
/// exercise the paths an adapter with those capabilities would take.
pub fn Backend::with_capabilities(capabilities : Capabilities) -> Backend {
  {
    limits: capabilities.limits,
    features: capabilities.features,
    buffers: @stlseq.SlotMap::new(),
    textures: @stlseq.SlotMap::new(),
    surface_textures: Map([]),
    views: @stlseq.SlotMap::new(),
    samplers: @stlseq.SlotMap::new(),
    shader_modules: @stlseq.SlotMap::new(),
    bind_group_layouts: @stlseq.SlotMap::new(),
    bind_groups: @stlseq.SlotMap::new(),
    pipeline_layouts: @stlseq.SlotMap::new(),
    render_pipelines: @stlseq.SlotMap::new(),
    compute_pipelines: @stlseq.SlotMap::new(),
    query_sets: @stlseq.SlotMap::new(),
    external_textures: @stlseq.SlotMap::new(),
    submitted: [],
  }
}

///|
/// The command batches this backend has executed, oldest first.
pub fn Backend::submitted(self : Backend) -> Array[Array[@types.Command]] {
  self.submitted
}

///|
/// The bytes of one buffer, for a test that wants to look at them without
/// going through a mapping.
pub fn Backend::buffer_bytes(
  self : Backend,
  id : @types.BufferId,
) -> Array[Byte] raise @hal.HalError {
  match slot_get(self.buffers, id.raw()) {
    Some(record) => record.data
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
  }
}

///|
/// The bytes of one mip level of one texture, packed row by row.
pub fn Backend::texture_bytes(
  self : Backend,
  id : @types.TextureId,
  mip_level~ : Int32 = 0,
) -> Array[Byte] raise @hal.HalError {
  match self.texture_record(id.raw()) {
    Some(record) =>
      if mip_level < 0 || mip_level >= record.levels.length() {
        raise @hal.HalError::missing("mip \{mip_level} of texture \{id.raw()}")
      } else {
        record.levels[mip_level]
      }
    None => raise @hal.HalError::missing("texture \{id.raw()}")
  }
}

///|
/// How many bytes one row of `width` texels occupies, with no padding.
fn row_bytes(format : @types.TextureFormat, width : Int32) -> Int32 {
  let info = format.info()
  let blocks = (width + info.block_width - 1) / info.block_width
  blocks * info.bytes_per_block
}

///|
/// How many bytes one mip level of a texture occupies, all layers included.
fn level_bytes(
  format : @types.TextureFormat,
  width : Int32,
  height : Int32,
  layers : Int32,
) -> Int32 {
  let info = format.info()
  let rows = (height + info.block_height - 1) / info.block_height
  row_bytes(format, width) * rows * layers
}

///|
/// A fresh buffer of `size` zero bytes.
fn make_buffer(descriptor : @types.BufferDescriptor) -> BufferRecord {
  { descriptor, data: Array::make(descriptor.size, b'\x00'), destroyed: false, }
}

///|
/// A fresh texture: every mip level allocated and zeroed.
fn make_texture(descriptor : @types.TextureDescriptor) -> TextureRecord {
  let levels = []
  for mip in 0..<descriptor.mip_level_count {
    let size = descriptor.size.physical_size(
      mip_level=mip,
      format=descriptor.format,
    )
    levels.push(
      Array::make(
        level_bytes(
          descriptor.format,
          size.width,
          size.height,
          size.depth_or_array_layers,
        ),
        b'\x00',
      ),
    )
  }
  { descriptor, levels, destroyed: false, }
}

///|
pub impl @hal.Hal for Backend with fn name(_self) {
  "memory"
}

///|
pub impl @hal.Hal for Backend with fn limits(self) {
  self.limits
}

///|
pub impl @hal.Hal for Backend with fn features(self) {
  self.features
}

///|
pub impl @hal.Hal for Backend with fn create_buffer(self, descriptor) -> @types.BufferId raise @hal.HalError {
  let id = pack_key(self.buffers.insert(make_buffer(descriptor)))
  @types.BufferId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn destroy_buffer(self, id) {
  match slot_get(self.buffers, id.raw()) {
    Some(record) => record.destroyed = true
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  match slot_get(self.buffers, id.raw()) {
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
    Some(record) => {
      let end = offset + data.length()
      if offset < 0 || end > record.data.length() {
        raise @hal.HalError::failed(
          "write of \{data.length()} bytes at \{offset}",
        )
      }
      for i in 0..<data.length() {
        record.data[offset + i] = data[i]
      }
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  match slot_get(self.buffers, id.raw()) {
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
    Some(record) => {
      if offset < 0 || offset + size > record.data.length() {
        raise @hal.HalError::failed("read of \{size} bytes at \{offset}")
      }
      Bytes::from_array(record.data[offset:offset + size])
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn create_texture(self, descriptor) -> @types.TextureId raise @hal.HalError {
  let id = pack_key(self.textures.insert(make_texture(descriptor)))
  @types.TextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn adopt_texture(self, id, descriptor) -> Unit raise @hal.HalError {
  if slot_get(self.textures, id.raw()) is Some(_) {
    raise @hal.HalError::failed("memory: texture \{id.raw()} already exists")
  }
  match self.surface_textures.get(id.raw()) {
    Some(record) if !record.destroyed =>
      raise @hal.HalError::failed("memory: texture \{id.raw()} is still in use")
    _ => ()
  }
  self.surface_textures[id.raw()] = make_texture(descriptor)
}

///|
pub impl @hal.Hal for Backend with fn destroy_texture(self, id) {
  match slot_get(self.textures, id.raw()) {
    Some(record) => record.destroyed = true
    None =>
      match self.surface_textures.get(id.raw()) {
        Some(record) => record.destroyed = true
        None => ()
      }
  }
}

///|
pub impl @hal.Hal for Backend with fn create_texture_view(
  self,
  texture,
  descriptor,
) -> @types.TextureViewId raise @hal.HalError {
  if self.texture_record(texture.raw()) is None {
    raise @hal.HalError::missing("texture \{texture.raw()}")
  }
  let id = pack_key(self.views.insert(descriptor))
  @types.TextureViewId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_sampler(self, descriptor) -> @types.SamplerId raise @hal.HalError {
  let id = pack_key(self.samplers.insert(descriptor))
  @types.SamplerId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_shader_module(
  self,
  descriptor,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  let enabled = features.unwrap_or(self.features)
  let msgs : Array[@types.CompilationMessage] = match descriptor.code {
    @types.ShaderSource::Wgsl(source) =>
      match @compile.parse(source) {
        Err(e) =>
          [
            @types.CompilationMessage::new(
              message=e.message,
              kind=@types.CompilationMessageType::Error,
              line_num=e.line,
              line_pos=e.column,
            ),
          ]
        Ok(shader) =>
          match
            @valid.validate(shader, capabilities={
              f16: enabled.contains(@types.ShaderF16),
              f64: false,
              int64: false,
              push_constant: true,
              clip_distances: enabled.contains(@types.ClipDistances),
              dual_source_blending: enabled.contains(@types.DualSourceBlending),
              subgroups: enabled.contains(@types.Subgroups),
            }) {
            Err(e) =>
              [
                @types.CompilationMessage::new(
                  message=e.message,
                  kind=@types.CompilationMessageType::Error,
                ),
              ]
            Ok(_) => []
          }
      }
    @types.ShaderSource::SpirV(_) => []
  }
  let id = pack_key(self.shader_modules.insert({ descriptor, messages: msgs, }))
  @types.ShaderModuleId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(self, descriptor) -> @types.BindGroupLayoutId raise @hal.HalError {
  let id = pack_key(self.bind_group_layouts.insert(descriptor))
  @types.BindGroupLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, descriptor) -> @types.BindGroupId raise @hal.HalError {
  let id = pack_key(self.bind_groups.insert(descriptor))
  @types.BindGroupId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  let id = pack_key(self.pipeline_layouts.insert(descriptor))
  @types.PipelineLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  let id = pack_key(self.render_pipelines.insert(descriptor))
  @types.RenderPipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  let id = pack_key(self.compute_pipelines.insert(descriptor))
  @types.ComputePipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_query_set(self, descriptor) -> @types.QuerySetId raise @hal.HalError {
  let id = pack_key(self.query_sets.insert(descriptor))
  @types.QuerySetId::from_raw(id)
}

///|
/// This backend has no shader compiler, so it has nothing to say about a
/// module. A backend that compiles WGSL reports its diagnostics here.
pub impl @hal.Hal for Backend with fn compilation_info(self, id) -> Array[
  @types.CompilationMessage,
] {
  match slot_get(self.shader_modules, id.raw()) {
    Some(rec) => rec.messages
    None => []
  }
}

///|
pub impl @hal.Hal for Backend with fn create_external_texture(self, descriptor) -> @types.ExternalTextureId raise @hal.HalError {
  let id = pack_key(self.external_textures.insert(descriptor))
  @types.ExternalTextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn destroy_external_texture(self, id) {
  match unpack_key(id.raw()) {
    Some(key) => self.external_textures.remove(key) |> ignore
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_texture(
  self,
  id,
  origin,
  extent,
  mip_level,
  data,
) -> Unit raise @hal.HalError {
  match self.texture_record(id.raw()) {
    None => raise @hal.HalError::missing("texture \{id.raw()}")
    Some(record) => write_texels(record, origin, extent, mip_level, data)
  }
}

///|
pub impl @hal.Hal for Backend with fn read_texture(
  self,
  id,
  origin,
  extent,
  mip_level,
) -> Bytes raise @hal.HalError {
  match self.texture_record(id.raw()) {
    None => raise @hal.HalError::missing("texture \{id.raw()}")
    Some(record) =>
      Bytes::from_array(read_texels(record, origin, extent, mip_level))
  }
}
