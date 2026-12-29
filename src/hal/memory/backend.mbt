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
