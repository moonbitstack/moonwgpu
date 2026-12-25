// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A Metal buffer and the handle the bridge holds for it.
pub struct BufferRecord {
  handle : Int64
  descriptor : @types.BufferDescriptor
  mut destroyed : Bool
}

///|
/// A Metal texture and the descriptor that produced it.
pub struct TextureRecord {
  handle : Int64
  descriptor : @types.TextureDescriptor
  storage_mode : UInt64
  mut destroyed : Bool
}

///|
/// A view of a Metal texture.
pub struct ViewRecord {
  handle : Int64
  texture : UInt64
  descriptor : @types.TextureViewDescriptor
}

///|
/// A shader module translated to MSL and compiled into one or more cached
/// Metal libraries keyed by binding plan and override values.
pub struct ShaderRecord {
  shader : @moonnaga.Module?
  info : @valid.ModuleInfo?
  libraries : Map[String, Int64]
  entry_names : Map[String, String]
  workgroup_sizes : Map[String, Array[Int32]]
  messages : Array[@types.CompilationMessage]
}

///|
/// A compute pipeline and the threadgroup size reflected from its entry point.
pub struct ComputePipelineRecord {
  handle : Int64
  workgroup_size : Array[Int32]
  priv plan : MetalBindingPlan
}

///|
pub struct RenderPipelineRecord {
  handle : Int64
  bias_constant : Int32
  bias_slope : Double
  bias_clamp : Double
  priv plan : MetalBindingPlan
}

///|
pub struct SamplerRecord {
  handle : Int64
  descriptor : @types.SamplerDescriptor
}

///|
/// A Metal query set backed by either an occlusion visibility buffer or a
/// timestamp `MTLCounterSampleBuffer`.
pub struct QuerySetRecord {
  handle : Int64
  descriptor : @types.QuerySetDescriptor
  mut destroyed : Bool
}

///|
/// An imported external texture backed by a Metal texture holding the decoded
/// host frame pixels.
pub struct ExternalTextureRecord {
  handle : Int64
  descriptor : @types.ExternalTextureDescriptor
  mut destroyed : Bool
}

///|
/// Capabilities probed directly from the open `MTLDevice`.
pub struct DeviceCaps {
  supports_bc : Bool
  supports_apple2 : Bool
  supports_apple3 : Bool
  supports_apple6 : Bool
  supports_mac2 : Bool
  supports_f32_filtering : Bool
  supports_timestamp_stage : Bool
  supports_timestamp_draw : Bool
  supports_timestamp_dispatch : Bool
  has_unified_memory : Bool
  max_buffer_length : Int64
  max_threads_per_threadgroup : Int64
  recommended_max_working_set : Int64
  supports_metal3 : Bool
  supports_metal4 : Bool
  supports_residency_sets : Bool
}

///|
fn empty_device_caps() -> DeviceCaps {
  {
    supports_bc: false,
    supports_apple2: false,
    supports_apple3: false,
    supports_apple6: false,
    supports_mac2: false,
    supports_f32_filtering: false,
    supports_timestamp_stage: false,
    supports_timestamp_draw: false,
    supports_timestamp_dispatch: false,
    has_unified_memory: false,
    max_buffer_length: 0L,
    max_threads_per_threadgroup: 0L,
    recommended_max_working_set: 0L,
    supports_metal3: false,
    supports_metal4: false,
    supports_residency_sets: false,
  }
}

///|
fn probe_device_caps(device : Int64) -> DeviceCaps {
  if device == 0L {
    return empty_device_caps()
  }
  let raw = FixedArray::make(16, 0L)
  if mtl_device_caps(device, raw) == 0 {
    return empty_device_caps()
  }
  {
    supports_bc: raw[0] != 0L,
    supports_apple2: raw[1] != 0L,
    supports_apple3: raw[2] != 0L,
    supports_apple6: raw[3] != 0L,
    supports_mac2: raw[4] != 0L,
    supports_f32_filtering: raw[5] != 0L,
    supports_timestamp_stage: raw[6] != 0L,
    supports_timestamp_draw: raw[7] != 0L,
    supports_timestamp_dispatch: raw[8] != 0L,
    has_unified_memory: raw[9] != 0L,
    max_buffer_length: raw[10],
    max_threads_per_threadgroup: raw[11],
    recommended_max_working_set: raw[12],
    supports_metal3: raw[13] != 0L,
    supports_metal4: raw[14] != 0L,
    supports_residency_sets: raw[15] != 0L,
  }
}

///|
/// The Metal backend. The device and command queue stay in the bridge; this
/// record holds only the metadata the WebGPU layer needs.
pub struct Backend {
  mut device : Int64
  mut queue : Int64
  reason : String
  caps : DeviceCaps
  buffers : Map[UInt64, BufferRecord]
  textures : Map[UInt64, TextureRecord]
  views : Map[UInt64, ViewRecord]
  shaders : Map[UInt64, ShaderRecord]
  bind_group_layouts : Map[UInt64, @types.BindGroupLayoutDescriptor]
  bind_groups : Map[UInt64, @types.BindGroupDescriptor]
  pipeline_layouts : Map[UInt64, @types.PipelineLayoutDescriptor]
  compute_pipelines : Map[UInt64, ComputePipelineRecord]
  render_pipelines : Map[UInt64, RenderPipelineRecord]
  samplers : Map[UInt64, SamplerRecord]
  query_sets : Map[UInt64, QuerySetRecord]
  external_textures : Map[UInt64, ExternalTextureRecord]
  pending_surface_textures : Map[UInt64, Int64]
  msl_library_cache : Map[String, Int64]
  compute_pipeline_cache : Map[String, Int64]
  render_pipeline_cache : Map[String, Int64]
  mut library_cache_hits : Int64
  mut pipeline_cache_hits : Int64
  mut next_id : UInt64
}

///|
/// Open Metal. A machine without a Metal device gets an object that reports
/// why it cannot work and refuses every call.
pub fn open() -> Backend {
  let device = mtl_device_create()
  if device == 0L {
    let detail = last_mtl_error()
    return {
      device: 0L,
      queue: 0L,
      reason: if detail.is_empty() {
        "metal: no Metal device is available"
      } else {
        detail
      },
      caps: empty_device_caps(),
      buffers: Map([]),
      textures: Map([]),
      views: Map([]),
      shaders: Map([]),
      bind_group_layouts: Map([]),
      bind_groups: Map([]),
      pipeline_layouts: Map([]),
      compute_pipelines: Map([]),
      render_pipelines: Map([]),
      samplers: Map([]),
      query_sets: Map([]),
      external_textures: Map([]),
      pending_surface_textures: Map([]),
      msl_library_cache: Map([]),
      compute_pipeline_cache: Map([]),
      render_pipeline_cache: Map([]),
      library_cache_hits: 0L,
      pipeline_cache_hits: 0L,
      next_id: 1UL,
    }
  }
  let queue = mtl_queue_create(device)
  if queue == 0L {
    let detail = last_mtl_error()
    mtl_device_destroy(device)
    return {
      device: 0L,
      queue: 0L,
      reason: if detail.is_empty() {
        "metal: failed to create a command queue"
      } else {
        detail
      },
      caps: empty_device_caps(),
      buffers: Map([]),
      textures: Map([]),
      views: Map([]),
      shaders: Map([]),
      bind_group_layouts: Map([]),
      bind_groups: Map([]),
      pipeline_layouts: Map([]),
      compute_pipelines: Map([]),
      render_pipelines: Map([]),
      samplers: Map([]),
      query_sets: Map([]),
      external_textures: Map([]),
      pending_surface_textures: Map([]),
      msl_library_cache: Map([]),
      compute_pipeline_cache: Map([]),
      render_pipeline_cache: Map([]),
      library_cache_hits: 0L,
      pipeline_cache_hits: 0L,
      next_id: 1UL,
    }
  }
  let caps = probe_device_caps(device)
  {
    device,
    queue,
    reason: "",
    caps,
    buffers: Map([]),
    textures: Map([]),
    views: Map([]),
    shaders: Map([]),
    bind_group_layouts: Map([]),
    bind_groups: Map([]),
    pipeline_layouts: Map([]),
    compute_pipelines: Map([]),
    render_pipelines: Map([]),
    samplers: Map([]),
    query_sets: Map([]),
    external_textures: Map([]),
    pending_surface_textures: Map([]),
    msl_library_cache: Map([]),
    compute_pipeline_cache: Map([]),
    render_pipeline_cache: Map([]),
    library_cache_hits: 0L,
    pipeline_cache_hits: 0L,
    next_id: 1UL,
  }
}

///|
/// Whether Metal is ready to execute work.
pub fn Backend::available(self : Backend) -> Bool {
  self.device != 0L && self.queue != 0L
}

///|
/// Why Metal is unavailable, or `""` when it is.
pub fn Backend::reason(self : Backend) -> String {
  if self.reason.is_empty() && !self.available() {
    "metal: the backend was never opened"
  } else {
    self.reason
  }
}

///|
/// The name of the physical Metal device, or `""` when none is open.
pub fn Backend::device_name(self : Backend) -> String {
  device_name_of(self.device)
}

///|
fn Backend::queue_stats_raw(self : Backend) -> FixedArray[Int64] {
  let stats = FixedArray::make(6, 0L)
  if self.queue != 0L {
    mtl_queue_stats(self.queue, stats) |> ignore
  }
  stats
}

///|
/// Total number of command buffers committed to this Metal queue.
pub fn Backend::submissions(self : Backend) -> Int64 {
  self.queue_stats_raw()[0]
}

///|
/// Highest monotonically increasing submission sequence completed on the GPU.
pub fn Backend::completed_submissions(self : Backend) -> Int64 {
  self.queue_stats_raw()[1]
}

///|
/// Number of command buffers currently in flight on this Metal queue.
pub fn Backend::pending_submissions(self : Backend) -> Int64 {
  self.queue_stats_raw()[2]
}

///|
/// Number of buffers suballocated from the queue's shared `MTLHeap` pool.
pub fn Backend::heap_allocations(self : Backend) -> Int64 {
  self.queue_stats_raw()[3]
}

///|
/// Number of times the reusable blit staging buffer avoided a new allocation.
pub fn Backend::staging_reuses(self : Backend) -> Int64 {
  self.queue_stats_raw()[4]
}

///|
/// Whether an `MTLResidencySet` is active and bound to this command queue.
pub fn Backend::residency_set_active(self : Backend) -> Bool {
  self.queue_stats_raw()[5] != 0L
}

///|
/// Number of `MTLLibrary` compilations served from the MSL compilation cache.
pub fn Backend::library_cache_hits(self : Backend) -> Int64 {
  self.library_cache_hits
}

///|
/// Number of compute/render pipeline creations served from the pipeline cache.
pub fn Backend::pipeline_cache_hits(self : Backend) -> Int64 {
  self.pipeline_cache_hits
}

///|
/// Probe Metal 4 runtime readiness on the open `MTLDevice`.
///
/// Bitmask: bit 0 (`1`) = `MTL4CommandQueue`, bit 1 (`2`) =
/// `MTL4CommandAllocator`, bit 2 (`4`) = `MTL4CommandBuffer`, bit 3 (`8`) =
/// `MTL4Compiler`, bit 4 (`16`) = `MTL4ArgumentTable`. Returns `0` when Metal 4
/// is unavailable.
pub fn Backend::metal4_capabilities(self : Backend) -> Int32 {
  if self.device == 0L {
    0
  } else {
    mtl_probe_metal4(self.device)
  }
}

///|
/// Read back the whole contents of a buffer, matching the helper on the Vulkan
/// and GLES backends.
pub fn Backend::buffer_bytes(
  self : Backend,
  id : @types.BufferId,
) -> Array[Byte] raise @hal.HalError {
  let record = self.buffer(id)
  let bytes = self.read_buffer(id, 0, record.descriptor.size)
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}

///|
/// Read back mip 0 of a texture packed row by row, matching the helper on the
/// Vulkan and GLES backends.
pub fn Backend::texture_bytes(
  self : Backend,
  id : @types.TextureId,
) -> Array[Byte] raise @hal.HalError {
  let record = self.texture(id)
  let bytes = self.read_texture(
    id,
    @types.Origin3d::new(),
    record.descriptor.size,
    0,
  )
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}

///|
/// Release every resource and the command queue.
pub fn Backend::close(self : Backend) -> Unit {
  if self.queue != 0L {
    mtl_queue_wait(self.queue) |> ignore
  }
  let freed_compute : Map[Int64, Bool] = Map([])
  for _, pipeline in self.compute_pipelines {
    if pipeline.handle != 0L && !freed_compute.contains(pipeline.handle) {
      mtl_compute_pipeline_destroy(pipeline.handle)
      freed_compute[pipeline.handle] = true
    }
  }
  self.compute_pipeline_cache.clear()
  let freed_render : Map[Int64, Bool] = Map([])
  for _, pipeline in self.render_pipelines {
    if pipeline.handle != 0L && !freed_render.contains(pipeline.handle) {
      mtl_render_pipeline_destroy(pipeline.handle)
      freed_render[pipeline.handle] = true
    }
  }
  self.render_pipeline_cache.clear()
  for _, sampler in self.samplers {
    if sampler.handle != 0L {
      mtl_sampler_destroy(sampler.handle)
    }
  }
  for _, qs in self.query_sets {
    if !qs.destroyed && qs.handle != 0L {
      mtl_query_set_destroy(qs.handle)
      qs.destroyed = true
    }
  }
  for _, ext in self.external_textures {
    if !ext.destroyed && ext.handle != 0L {
      mtl_texture_destroy_deferred(self.queue, ext.handle)
      ext.destroyed = true
    }
  }
  let freed_libraries : Map[Int64, Bool] = Map([])
  for _, shader in self.shaders {
    for _, library in shader.libraries {
      if library != 0L && !freed_libraries.contains(library) {
        mtl_library_destroy(library)
        freed_libraries[library] = true
      }
    }
  }
  for _, library in self.msl_library_cache {
    if library != 0L && !freed_libraries.contains(library) {
      mtl_library_destroy(library)
      freed_libraries[library] = true
    }
  }
  self.msl_library_cache.clear()
  for _, buffer in self.buffers {
    if !buffer.destroyed && buffer.handle != 0L {
      mtl_buffer_destroy_deferred(self.queue, buffer.handle)
      buffer.destroyed = true
    }
  }
  for _, view in self.views {
    if view.handle != 0L {
      mtl_texture_destroy_deferred(self.queue, view.handle)
    }
  }
  for _, texture in self.textures {
    if !texture.destroyed && texture.handle != 0L {
      mtl_texture_destroy_deferred(self.queue, texture.handle)
      texture.destroyed = true
    }
  }
  for _, handle in self.pending_surface_textures {
    if handle != 0L {
      mtl_texture_destroy(handle)
    }
  }
  self.pending_surface_textures.clear()
  if self.queue != 0L {
    mtl_queue_destroy(self.queue)
    self.queue = 0L
  }
  if self.device != 0L {
    mtl_device_destroy(self.device)
    self.device = 0L
  }
}

///|
fn Backend::allocate(self : Backend) -> UInt64 {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  id
}

///|
fn Backend::buffer(
  self : Backend,
  id : @types.BufferId,
) -> BufferRecord raise @hal.HalError {
  match self.buffers.get(id.raw()) {
    Some(record) if !record.destroyed => record
    _ => raise @hal.HalError::missing("metal buffer \{id.raw()}")
  }
}

///|
fn Backend::texture(
  self : Backend,
  id : @types.TextureId,
) -> TextureRecord raise @hal.HalError {
  match self.textures.get(id.raw()) {
    Some(record) if !record.destroyed => record
    _ => raise @hal.HalError::missing("metal texture \{id.raw()}")
  }
}

///|
fn Backend::texture_for_view(
  self : Backend,
  id : @types.TextureViewId,
) -> TextureRecord raise @hal.HalError {
  match self.views.get(id.raw()) {
    Some(view) =>
      match self.textures.get(view.texture) {
        Some(texture) if !texture.destroyed => texture
        _ => raise @hal.HalError::missing("metal texture for view \{id.raw()}")
      }
    None => raise @hal.HalError::missing("metal texture view \{id.raw()}")
  }
}

///|
fn Backend::view(
  self : Backend,
  id : @types.TextureViewId,
) -> ViewRecord raise @hal.HalError {
  match self.views.get(id.raw()) {
    Some(view) => view
    None => raise @hal.HalError::missing("metal texture view \{id.raw()}")
  }
}

///|
fn Backend::sampler(
  self : Backend,
  id : @types.SamplerId,
) -> SamplerRecord raise @hal.HalError {
  match self.samplers.get(id.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("metal sampler \{id.raw()}")
  }
}

///|
fn Backend::query_set(
  self : Backend,
  id : @types.QuerySetId,
) -> QuerySetRecord raise @hal.HalError {
  match self.query_sets.get(id.raw()) {
    Some(record) if !record.destroyed => record
    _ => raise @hal.HalError::missing("metal query set \{id.raw()}")
  }
}

///|
/// The hardware capabilities probed from this Metal device.
pub fn Backend::capabilities(self : Backend) -> DeviceCaps {
  self.caps
}

///|
fn Backend::require_available(self : Backend) -> Unit raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
}

///|
pub impl @hal.Hal for Backend with fn name(_self) {
  "metal"
}

///|
pub impl @hal.Hal for Backend with fn limits(self) {
  let base = @types.Limits::webgpu()
  if !self.available() {
    return base
  }
  let max_threads = if self.caps.max_threads_per_threadgroup >= 1024L {
    1024
  } else if self.caps.max_threads_per_threadgroup >= 512L {
    512
  } else {
    base.max_compute_invocations_per_workgroup
  }
  {
    ..base,
    max_compute_invocations_per_workgroup: max_threads,
    max_compute_workgroup_size_x: max_threads,
    max_compute_workgroup_size_y: max_threads,
  }
}

///|
pub impl @hal.Hal for Backend with fn features(self) {
  if !self.available() {
    return @types.Features::none()
  }
  let mut feats = @types.Features::of(@types.FeatureName::CoreFeaturesAndLimits) |
    @types.Features::of(@types.FeatureName::DepthClipControl) |
    @types.Features::of(@types.FeatureName::Depth32floatStencil8) |
    @types.Features::of(@types.FeatureName::Rg11b10ufloatRenderable) |
    @types.Features::of(@types.FeatureName::Bgra8unormStorage) |
    @types.Features::of(@types.FeatureName::Float32Blendable) |
    @types.Features::of(@types.FeatureName::ClipDistances) |
    @types.Features::of(@types.FeatureName::PrimitiveIndex) |
    @types.Features::of(@types.FeatureName::TextureComponentSwizzle)
  if self.caps.supports_bc {
    feats = feats |
      @types.Features::of(@types.FeatureName::TextureCompressionBc)
    if self.caps.supports_apple2 || self.caps.supports_mac2 {
      feats = feats |
        @types.Features::of(@types.FeatureName::TextureCompressionBcSliced3d)
    }
  }
  if self.caps.supports_apple2 {
    feats = feats |
      @types.Features::of(@types.FeatureName::TextureCompressionEtc2) |
      @types.Features::of(@types.FeatureName::TextureCompressionAstc)
  }
  if self.caps.supports_apple3 {
    feats = feats |
      @types.Features::of(@types.FeatureName::TextureCompressionAstcSliced3d)
  }
  if self.caps.supports_apple3 || self.caps.supports_mac2 {
    feats = feats |
      @types.Features::of(@types.FeatureName::ShaderF16) |
      @types.Features::of(@types.FeatureName::IndirectFirstInstance)
  }
  if self.caps.supports_f32_filtering {
    feats = feats | @types.Features::of(@types.FeatureName::Float32Filterable)
  }
  if self.caps.supports_apple6 || self.caps.supports_mac2 {
    feats = feats | @types.Features::of(@types.FeatureName::Subgroups)
  }
  if self.caps.supports_timestamp_stage {
    feats = feats | @types.Features::of(@types.FeatureName::TimestampQuery)
  }
  feats
}

///|
pub impl @hal.Hal for Backend with fn create_buffer(self, descriptor) -> @types.BufferId raise @hal.HalError {
  self.require_available()
  let storage = 0UL
  let handle = mtl_buffer_create_pooled(
    self.queue,
    descriptor.size.reinterpret_as_uint().to_uint64(),
    storage,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create a buffer"
      } else {
        detail
      },
    )
  }
  let id = self.allocate()
  self.buffers[id] = { handle, descriptor, destroyed: false, }
  @types.BufferId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn destroy_buffer(self, id) {
  match self.buffers.get(id.raw()) {
    Some(record) =>
      if !record.destroyed {
        mtl_buffer_destroy_deferred(self.queue, record.handle)
        record.destroyed = true
      }
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  self.require_available()
  let record = self.buffer(id)
  if mtl_buffer_write(
      record.handle,
      offset.reinterpret_as_uint().to_uint64(),
      data,
      data.length().reinterpret_as_uint().to_uint64(),
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
pub impl @hal.Hal for Backend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  self.require_available()
  self.wait_now()
  let record = self.buffer(id)
  let out = FixedArray::make(size, b'\x00')
  if mtl_buffer_read(
      record.handle,
      offset.reinterpret_as_uint().to_uint64(),
      out,
      size.reinterpret_as_uint().to_uint64(),
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  Bytes::from_array(out)
}

///|
pub impl @hal.Hal for Backend with fn create_texture(self, descriptor) -> @types.TextureId raise @hal.HalError {
  self.require_available()
  let format = match mtl_pixel_format(descriptor.format) {
    Some(format) => format
    None =>
      raise @hal.HalError::unsupported(
        "metal: texture format \{descriptor.format.name()} is not implemented yet",
      )
  }
  let storage_mode = mtl_texture_storage_mode(descriptor)
  let handle = mtl_texture_create(
    self.device,
    descriptor.size.width.reinterpret_as_uint().to_uint64(),
    descriptor.size.height.reinterpret_as_uint().to_uint64(),
    descriptor.size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
    descriptor.mip_level_count.reinterpret_as_uint().to_uint64(),
    descriptor.sample_count.reinterpret_as_uint().to_uint64(),
    format,
    mtl_texture_type(descriptor),
    mtl_texture_usage(descriptor),
    storage_mode,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create a texture"
      } else {
        detail
      },
    )
  }
  let id = self.allocate()
  self.textures[id] = { handle, descriptor, storage_mode, destroyed: false, }
  @types.TextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn adopt_texture(self, id, descriptor) -> Unit raise @hal.HalError {
  self.require_available()
  match self.pending_surface_textures.get(id.raw()) {
    Some(handle) => {
      self.pending_surface_textures.remove(id.raw())
      self.textures[id.raw()] = {
        handle,
        descriptor,
        storage_mode: 2UL,
        destroyed: false,
      }
    }
    None =>
      raise @hal.HalError::missing(
        "metal: surface texture \{id.raw()} was not acquired from this backend",
      )
  }
}

///|
pub impl @hal.Hal for Backend with fn destroy_texture(self, id) -> Unit {
  match self.textures.get(id.raw()) {
    Some(record) =>
      if !record.destroyed {
        mtl_texture_destroy_deferred(self.queue, record.handle)
        record.destroyed = true
      }
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn create_texture_view(
  self,
  texture,
  descriptor,
) -> @types.TextureViewId raise @hal.HalError {
  self.require_available()
  let record = self.texture(texture)
  let format = match
    mtl_view_pixel_format(record.descriptor.format, descriptor) {
    Some(format) => format
    None =>
      raise @hal.HalError::unsupported(
        "metal: texture view format is not implemented",
      )
  }
  let dimension = match descriptor.dimension {
    Some(dimension) => dimension
    None =>
      match record.descriptor.dimension {
        @types.TextureDimension::D1 => @types.TextureViewDimension::D1
        @types.TextureDimension::D3 => @types.TextureViewDimension::D3
        @types.TextureDimension::D2 =>
          if record.descriptor.size.depth_or_array_layers > 1 {
            @types.TextureViewDimension::D2Array
          } else {
            @types.TextureViewDimension::D2
          }
      }
  }
  let base_mip = descriptor.base_mip_level
  let mip_count = descriptor.mip_level_count.unwrap_or(
    record.descriptor.mip_level_count - base_mip,
  )
  let total_slices = match record.descriptor.dimension {
    @types.TextureDimension::D1 | @types.TextureDimension::D3 => 1
    @types.TextureDimension::D2 => record.descriptor.size.depth_or_array_layers
  }
  let base_slice = descriptor.base_array_layer
  let slice_count = match descriptor.array_layer_count {
    Some(count) => count
    None =>
      match dimension {
        @types.TextureViewDimension::D1
        | @types.TextureViewDimension::D2
        | @types.TextureViewDimension::D3 => 1
        @types.TextureViewDimension::Cube => 6
        @types.TextureViewDimension::D2Array
        | @types.TextureViewDimension::CubeArray => total_slices - base_slice
      }
  }
  let (sw_r, sw_g, sw_b, sw_a) = mtl_swizzle_channels(descriptor.swizzle)
  let handle = mtl_texture_view_create_swizzle(
    record.handle,
    format,
    mtl_view_type(dimension, sample_count=record.descriptor.sample_count),
    base_mip.reinterpret_as_uint().to_uint64(),
    mip_count.reinterpret_as_uint().to_uint64(),
    base_slice.reinterpret_as_uint().to_uint64(),
    slice_count.reinterpret_as_uint().to_uint64(),
    sw_r,
    sw_g,
    sw_b,
    sw_a,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create a texture view"
      } else {
        detail
      },
    )
  }
  let id = self.allocate()
  self.views[id] = { handle, texture: texture.raw(), descriptor, }
  @types.TextureViewId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_sampler(self, descriptor) -> @types.SamplerId raise @hal.HalError {
  self.require_available()
  let compare = match descriptor.compare {
    Some(compare) => mtl_compare_function(compare)
    None => -1
  }
  let handle = mtl_sampler_create(
    self.device,
    mtl_address_mode(descriptor.address_mode_u),
    mtl_address_mode(descriptor.address_mode_v),
    mtl_address_mode(descriptor.address_mode_w),
    mtl_filter_mode(descriptor.mag_filter),
    mtl_filter_mode(descriptor.min_filter),
    mtl_mip_filter(descriptor.mipmap_filter),
    descriptor.lod_min_clamp,
    descriptor.lod_max_clamp,
    descriptor.max_anisotropy,
    compare,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create a sampler"
      } else {
        detail
      },
    )
  }
  let id = self.allocate()
  self.samplers[id] = { handle, descriptor, }
  @types.SamplerId::from_raw(id)
}

///|
fn Backend::shader_error(
  self : Backend,
  id : UInt64,
  message : String,
  line_num~ : Int32 = 1,
  line_pos~ : Int32 = 1,
) -> @types.ShaderModuleId {
  self.shaders[id] = {
    shader: None,
    info: None,
    libraries: Map([]),
    entry_names: Map([]),
    workgroup_sizes: Map([]),
    messages: [
      @types.CompilationMessage::new(
        message~,
        kind=@types.CompilationMessageType::Error,
        line_num~,
        line_pos~,
      ),
    ],
  }
  @types.ShaderModuleId::from_raw(id)
}

///|
fn Backend::compile_or_cache_library(
  self : Backend,
  source : String,
) -> Result[Int64, String] {
  match self.msl_library_cache.get(source) {
    Some(library) if library != 0L => {
      self.library_cache_hits += 1L
      return Ok(library)
    }
    _ => ()
  }
  let source_bytes = @utf8.encode(source)
  let library = mtl_library_create(
    self.device,
    source_bytes,
    source_bytes.length().reinterpret_as_uint().to_uint64(),
  )
  if library == 0L {
    let detail = last_mtl_error()
    return Err(
      if detail.is_empty() {
        "metal: failed to compile the shader library"
      } else {
        detail
      },
    )
  }
  self.msl_library_cache[source] = library
  Ok(library)
}

///|
/// Builtins carried by struct fields are not part of an entry point's
/// argument/result binding, so the compiler's own validation cannot see them.
/// Check them here against the features enabled on the device.
fn shader_binding_feature_error(
  shader : @moonnaga.Module,
  enabled : @types.Features,
) -> String? {
  let mut uses_clip = false
  let mut uses_primitive = false
  for i in 0..<shader.types.len() {
    match shader.type_inner(@moonnaga.Handle::new(i)) {
      @moonnaga.Struct(structure) =>
        for field in structure.members {
          match field.binding {
            Some(@moonnaga.BuiltIn(@moonnaga.ClipDistance)) => uses_clip = true
            Some(@moonnaga.BuiltIn(@moonnaga.PrimitiveIndex)) =>
              uses_primitive = true
            _ => ()
          }
        }
      _ => ()
    }
  }
  for i in 0..<shader.functions.len() {
    let function = shader.functions.get(@moonnaga.Handle::new(i))
    for argument in function.arguments {
      match argument.binding {
        Some(@moonnaga.BuiltIn(@moonnaga.ClipDistance)) => uses_clip = true
        Some(@moonnaga.BuiltIn(@moonnaga.PrimitiveIndex)) =>
          uses_primitive = true
        _ => ()
      }
    }
    match function.result.binding {
      Some(@moonnaga.BuiltIn(@moonnaga.ClipDistance)) => uses_clip = true
      Some(@moonnaga.BuiltIn(@moonnaga.PrimitiveIndex)) => uses_primitive = true
      _ => ()
    }
  }
  if uses_clip && !enabled.contains(@types.FeatureName::ClipDistances) {
    return Some("metal: `clip_distances` requires the clip-distances feature")
  }
  if uses_primitive && !enabled.contains(@types.FeatureName::PrimitiveIndex) {
    return Some("metal: `primitive_index` requires the primitive-index feature")
  }
  None
}

///|
fn Backend::library_for_plan(
  self : Backend,
  record : ShaderRecord,
  plan : MetalBindingPlan,
  overrides : Map[String, Double],
) -> Int64 raise @hal.HalError {
  let (shader, info) = match (record.shader, record.info) {
    (Some(shader), Some(info)) => (shader, info)
    _ =>
      raise @hal.HalError::failed(
        if record.messages.is_empty() {
          "metal: shader module has compilation errors"
        } else {
          record.messages[0].message
        },
      )
  }
  let key = plan_cache_key(shader, plan, overrides)
  match record.libraries.get(key) {
    Some(library) if library != 0L => {
      self.library_cache_hits += 1L
      return library
    }
    _ => ()
  }
  let output = write_msl_with_plan(shader, info, plan, overrides) catch {
    MslError::Unsupported(message) => raise @hal.HalError::unsupported(message)
  }
  let library = match self.compile_or_cache_library(output.source) {
    Ok(lib) => lib
    Err(message) => raise @hal.HalError::failed(message)
  }
  record.libraries[key] = library
  library
}

///|
pub impl @hal.Hal for Backend with fn create_shader_module(
  self,
  descriptor,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  self.require_available()
  let enabled = features.unwrap_or(self.features())
  let id = self.allocate()
  match descriptor.code {
    @types.ShaderSource::SpirV(_) =>
      return self.shader_error(
        id, "metal: SPIR-V input is not supported; pass WGSL",
      )
    @types.ShaderSource::Wgsl(source) =>
      match @compile.parse(source) {
        Err(e) =>
          return self.shader_error(
            id,
            e.message,
            line_num=e.line,
            line_pos=e.column,
          )
        Ok(shader) => {
          match shader_binding_feature_error(shader, enabled) {
            Some(message) => return self.shader_error(id, message)
            None => ()
          }
          let shader_caps : @valid.Capabilities = {
            f16: enabled.contains(@types.FeatureName::ShaderF16),
            f64: false,
            int64: false,
            push_constant: true,
            clip_distances: enabled.contains(@types.FeatureName::ClipDistances),
            dual_source_blending: false,
            subgroups: enabled.contains(@types.FeatureName::Subgroups),
          }
          match @valid.validate(shader, capabilities=shader_caps) {
            Err(e) =>
              return self.shader_error(id, e.message + " (" + e.subject + ")")
            Ok(info) => {
              let default_plan = default_binding_plan([shader])
              let empty_overrides : Map[String, Double] = Map([])
              let generated : Result[MslOutput, String] = Ok(
                write_msl_with_plan(shader, info, default_plan, empty_overrides),
              ) catch {
                MslError::Unsupported(message) => Err(message)
              }
              let output = match generated {
                Ok(output) => output
                Err(message) => return self.shader_error(id, message)
              }
              let library = match self.compile_or_cache_library(output.source) {
                Ok(lib) => lib
                Err(message) => return self.shader_error(id, message)
              }
              let libraries : Map[String, Int64] = Map([])
              libraries[plan_cache_key(shader, default_plan, empty_overrides)] = library
              self.shaders[id] = {
                shader: Some(shader),
                info: Some(info),
                libraries,
                entry_names: output.entry_names,
                workgroup_sizes: output.workgroup_sizes,
                messages: [],
              }
            }
          }
        }
      }
  }
  @types.ShaderModuleId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn compilation_info(self, id) {
  match self.shaders.get(id.raw()) {
    Some(shader) => shader.messages
    None => []
  }
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(self, descriptor) -> @types.BindGroupLayoutId raise @hal.HalError {
  self.require_available()
  let id = self.allocate()
  self.bind_group_layouts[id] = descriptor
  @types.BindGroupLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, descriptor) -> @types.BindGroupId raise @hal.HalError {
  self.require_available()
  if !self.bind_group_layouts.contains(descriptor.layout.raw()) {
    raise @hal.HalError::missing(
      "metal bind group layout \{descriptor.layout.raw()}",
    )
  }
  for entry in descriptor.entries {
    match entry.resource {
      @types.BindingResource::Buffer(binding) =>
        self.buffer(binding.buffer) |> ignore
      @types.BindingResource::Sampler(sampler) =>
        self.sampler(sampler) |> ignore
      @types.BindingResource::TextureView(view) => {
        self.view(view) |> ignore
        self.texture_for_view(view) |> ignore
      }
    }
  }
  let id = self.allocate()
  self.bind_groups[id] = descriptor
  @types.BindGroupId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  self.require_available()
  for layout in descriptor.bind_group_layouts {
    if !self.bind_group_layouts.contains(layout.raw()) {
      raise @hal.HalError::missing("metal bind group layout \{layout.raw()}")
    }
  }
  let id = self.allocate()
  self.pipeline_layouts[id] = descriptor
  @types.PipelineLayoutId::from_raw(id)
}

///|

///|
fn render_pipeline_stream(
  descriptor : @types.RenderPipelineDescriptor,
) -> Array[Int32] raise @hal.HalError {
  let stream : Array[Int32] = []
  stream.push(mtl_primitive_topology(descriptor.primitive.topology))
  stream.push(mtl_front_face(descriptor.primitive.front_face))
  stream.push(mtl_cull_mode(descriptor.primitive.cull_mode))
  stream.push(if descriptor.primitive.unclipped_depth { 1 } else { 0 })
  stream.push(descriptor.vertex.buffers.length())
  for buffer in descriptor.vertex.buffers {
    stream.push(buffer.array_stride)
    stream.push(
      match buffer.step_mode {
        @types.VertexStepMode::Vertex => 0
        @types.VertexStepMode::Instance => 1
      },
    )
    stream.push(buffer.attributes.length())
    for attribute in buffer.attributes {
      stream.push(attribute.shader_location)
      stream.push(mtl_vertex_format(attribute.format).to_int())
      stream.push(attribute.offset)
    }
  }
  let targets = match descriptor.fragment {
    Some(fragment) => fragment.targets
    None => []
  }
  stream.push(targets.length())
  for target in targets {
    let pixel_format = match mtl_pixel_format(target.format) {
      Some(format) => format.to_int()
      None =>
        raise @hal.HalError::unsupported(
          "metal: colour target format \{target.format.name()} is not implemented",
        )
    }
    stream.push(pixel_format)
    match target.blend {
      Some(blend) => {
        stream.push(1)
        stream.push(mtl_blend_factor(blend.color.src_factor))
        stream.push(mtl_blend_factor(blend.color.dst_factor))
        stream.push(mtl_blend_operation(blend.color.operation))
        stream.push(mtl_blend_factor(blend.alpha.src_factor))
        stream.push(mtl_blend_factor(blend.alpha.dst_factor))
        stream.push(mtl_blend_operation(blend.alpha.operation))
      }
      None => {
        stream.push(0)
        stream.push(1)
        stream.push(0)
        stream.push(0)
        stream.push(1)
        stream.push(0)
        stream.push(0)
      }
    }
    stream.push(mtl_write_mask(target.write_mask))
  }
  match descriptor.depth_stencil {
    Some(state) => {
      let format = match mtl_pixel_format(state.format) {
        Some(format) => format.to_int()
        None =>
          raise @hal.HalError::unsupported(
            "metal: depth-stencil format \{state.format.name()} is not implemented",
          )
      }
      let info = state.format.info()
      let has_depth = info.aspect == @types.FormatAspect::DepthOnly ||
        info.aspect == @types.FormatAspect::DepthStencil
      let has_stencil = info.aspect == @types.FormatAspect::StencilOnly ||
        info.aspect == @types.FormatAspect::DepthStencil
      stream.push(1)
      stream.push(if has_depth { format } else { 0 })
      stream.push(if has_stencil { format } else { 0 })
      stream.push(if state.depth_write_enabled { 1 } else { 0 })
      stream.push(mtl_compare_function(state.depth_compare))
      stream.push(mtl_compare_function(state.stencil.front.compare))
      stream.push(mtl_stencil_operation(state.stencil.front.fail_op))
      stream.push(mtl_stencil_operation(state.stencil.front.depth_fail_op))
      stream.push(mtl_stencil_operation(state.stencil.front.pass_op))
      stream.push(mtl_compare_function(state.stencil.back.compare))
      stream.push(mtl_stencil_operation(state.stencil.back.fail_op))
      stream.push(mtl_stencil_operation(state.stencil.back.depth_fail_op))
      stream.push(mtl_stencil_operation(state.stencil.back.pass_op))
      stream.push(state.stencil.read_mask)
      stream.push(state.stencil.write_mask)
    }
    None => {
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(7)
      stream.push(7)
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(7)
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(0xff)
      stream.push(0xff)
    }
  }
  stream.push(descriptor.multisample.count)
  stream.push(
    if descriptor.multisample.alpha_to_coverage_enabled {
      1
    } else {
      0
    },
  )
  stream
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  self.require_available()
  let vertex = match self.shaders.get(descriptor.vertex.shader.raw()) {
    Some(shader) if shader.shader is Some(_) => shader
    Some(shader) =>
      raise @hal.HalError::failed(
        if shader.messages.is_empty() {
          "metal: vertex shader module has errors"
        } else {
          shader.messages[0].message
        },
      )
    None =>
      raise @hal.HalError::missing(
        "metal vertex shader \{descriptor.vertex.shader.raw()}",
      )
  }
  let vertex_entry = match
    vertex.entry_names.get(descriptor.vertex.entry_point) {
    Some(name) => name
    None =>
      raise @hal.HalError::missing(
        "metal vertex entry point \{descriptor.vertex.entry_point}",
      )
  }
  let mut fragment_record : ShaderRecord? = None
  let mut fragment_entry = ""
  match descriptor.fragment {
    Some(fragment) => {
      let shader = match self.shaders.get(fragment.shader.raw()) {
        Some(shader) if shader.shader is Some(_) => shader
        Some(shader) =>
          raise @hal.HalError::failed(
            if shader.messages.is_empty() {
              "metal: fragment shader module has errors"
            } else {
              shader.messages[0].message
            },
          )
        None =>
          raise @hal.HalError::missing(
            "metal fragment shader \{fragment.shader.raw()}",
          )
      }
      fragment_entry = match shader.entry_names.get(fragment.entry_point) {
        Some(name) => name
        None =>
          raise @hal.HalError::missing(
            "metal fragment entry point \{fragment.entry_point}",
          )
      }
      fragment_record = Some(shader)
    }
    None => ()
  }
  let plan = match descriptor.layout {
    Some(layout_id) =>
      match self.pipeline_layouts.get(layout_id.raw()) {
        Some(layout) => build_binding_plan(layout, self.bind_group_layouts)
        None =>
          raise @hal.HalError::missing(
            "metal pipeline layout \{layout_id.raw()}",
          )
      }
    None => {
      let modules : Array[@moonnaga.Module] = [vertex.shader.unwrap()]
      match fragment_record {
        Some(frag) => modules.push(frag.shader.unwrap())
        None => ()
      }
      default_binding_plan(modules)
    }
  }
  let empty_overrides : Map[String, Double] = Map([])
  let vertex_library = self.library_for_plan(vertex, plan, empty_overrides)
  let fragment_library = match fragment_record {
    Some(frag) => self.library_for_plan(frag, plan, empty_overrides)
    None => 0L
  }
  let stream = render_pipeline_stream(descriptor)
  let key_buf = StringBuilder()
  key_buf.write_string(
    "\{vertex_library}:\{vertex_entry}:\{fragment_library}:\{fragment_entry}:",
  )
  for v in stream {
    key_buf.write_string("\{v},")
  }
  let cache_key = key_buf.to_string()
  let handle = match self.render_pipeline_cache.get(cache_key) {
    Some(cached) if cached != 0L => {
      self.pipeline_cache_hits += 1L
      cached
    }
    _ => {
      let vertex_bytes = @utf8.encode(vertex_entry)
      let fragment_bytes = @utf8.encode(fragment_entry)
      let created = mtl_render_pipeline_create(
        self.device,
        vertex_library,
        vertex_bytes,
        vertex_bytes.length().reinterpret_as_uint().to_uint64(),
        fragment_library,
        fragment_bytes,
        if fragment_library == 0L {
          0UL
        } else {
          fragment_bytes.length().reinterpret_as_uint().to_uint64()
        },
        FixedArray::from_array(stream),
        stream.length(),
      )
      if created == 0L {
        let detail = last_mtl_error()
        raise @hal.HalError::failed(
          if detail.is_empty() {
            "metal: failed to create the render pipeline"
          } else {
            detail
          },
        )
      }
      self.render_pipeline_cache[cache_key] = created
      created
    }
  }
  let id = self.allocate()
  let bias = match descriptor.depth_stencil {
    Some(state) => state.bias
    None => @types.DepthBiasState::new()
  }
  self.render_pipelines[id] = {
    handle,
    bias_constant: bias.constant,
    bias_slope: bias.slope_scale,
    bias_clamp: bias.clamp,
    plan,
  }
  @types.RenderPipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  self.require_available()
  let shader = match self.shaders.get(descriptor.shader.raw()) {
    Some(shader) if shader.shader is Some(_) => shader
    Some(shader) =>
      raise @hal.HalError::failed(
        if shader.messages.is_empty() {
          "metal: shader module has compilation errors"
        } else {
          shader.messages[0].message
        },
      )
    None =>
      raise @hal.HalError::missing(
        "metal shader module \{descriptor.shader.raw()}",
      )
  }
  let plan = match descriptor.layout {
    Some(layout_id) =>
      match self.pipeline_layouts.get(layout_id.raw()) {
        Some(layout) => build_binding_plan(layout, self.bind_group_layouts)
        None =>
          raise @hal.HalError::missing(
            "metal pipeline layout \{layout_id.raw()}",
          )
      }
    None => default_binding_plan([shader.shader.unwrap()])
  }
  let overrides : Map[String, Double] = Map([])
  for entry in descriptor.constants {
    overrides[entry.0] = entry.1
  }
  let library = self.library_for_plan(shader, plan, overrides)
  let entry_name = match shader.entry_names.get(descriptor.entry_point) {
    Some(name) => name
    None =>
      raise @hal.HalError::missing(
        "metal compute entry point \{descriptor.entry_point}",
      )
  }
  let cache_key = "\{library}:\{entry_name}"
  let handle = match self.compute_pipeline_cache.get(cache_key) {
    Some(cached) if cached != 0L => {
      self.pipeline_cache_hits += 1L
      cached
    }
    _ => {
      let entry_bytes = @utf8.encode(entry_name)
      let created = mtl_compute_pipeline_create(
        self.device,
        library,
        entry_bytes,
        entry_bytes.length().reinterpret_as_uint().to_uint64(),
      )
      if created == 0L {
        let detail = last_mtl_error()
        raise @hal.HalError::failed(
          if detail.is_empty() {
            "metal: failed to create the compute pipeline"
          } else {
            detail
          },
        )
      }
      self.compute_pipeline_cache[cache_key] = created
      created
    }
  }
  let id = self.allocate()
  let workgroup_size = match
    shader.workgroup_sizes.get(descriptor.entry_point) {
    Some(size) if size.length() == 3 => size
    _ =>
      raise @hal.HalError::failed(
        "metal: compute entry point has no workgroup size",
      )
  }
  self.compute_pipelines[id] = { handle, workgroup_size, plan, }
  @types.ComputePipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_query_set(self, descriptor) -> @types.QuerySetId raise @hal.HalError {
  self.require_available()
  let kind = match descriptor.kind {
    @types.QueryType::Occlusion => 0
    @types.QueryType::Timestamp => {
      if !self.caps.supports_timestamp_stage {
        raise @hal.HalError::unsupported(
          "metal: timestamp queries are not supported by this device",
        )
      }
      1
    }
  }
  let handle = mtl_query_set_create(
    self.device,
    kind,
    descriptor.count.reinterpret_as_uint().to_uint64(),
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create query set"
      } else {
        detail
      },
    )
  }
  let id = self.allocate()
  self.query_sets[id] = { handle, descriptor, destroyed: false, }
  @types.QuerySetId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_external_texture(self, descriptor) -> @types.ExternalTextureId raise @hal.HalError {
  self.require_available()
  let image = descriptor.image
  let format = match mtl_pixel_format(image.format) {
    Some(format) => format
    None =>
      raise @hal.HalError::unsupported(
        "metal: external texture format \{image.format.name()} is not supported",
      )
  }
  let handle = mtl_texture_create(
    self.device,
    image.size.width.reinterpret_as_uint().to_uint64(),
    image.size.height.reinterpret_as_uint().to_uint64(),
    1UL,
    1UL,
    1UL,
    format,
    2UL,
    0x0001UL,
    0UL,
  )
  if handle == 0L {
    raise @hal.HalError::failed(last_mtl_error())
  }
  let row_bytes = image.row_bytes()
  let image_bytes = row_bytes * image.size.height
  if mtl_texture_write(
      handle,
      0UL,
      0UL,
      0UL,
      0UL,
      0UL,
      image.size.width.reinterpret_as_uint().to_uint64(),
      image.size.height.reinterpret_as_uint().to_uint64(),
      1UL,
      image.data,
      row_bytes.reinterpret_as_uint().to_uint64(),
      image_bytes.reinterpret_as_uint().to_uint64(),
    ) ==
    0 {
    mtl_texture_destroy(handle)
    raise @hal.HalError::failed(last_mtl_error())
  }
  let id = self.allocate()
  self.external_textures[id] = { handle, descriptor, destroyed: false, }
  @types.ExternalTextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn destroy_external_texture(self, id) -> Unit {
  match self.external_textures.get(id.raw()) {
    Some(record) =>
      if !record.destroyed {
        mtl_texture_destroy_deferred(self.queue, record.handle)
        record.destroyed = true
      }
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn submit(self, commands) -> Unit raise @hal.HalError {
  self.require_available()
  if mtl_command_begin(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  errdefer mtl_command_abort(self.queue) |> ignore
  for command in commands {
    match command {
      @types.Command::CopyBufferToBuffer(copy) => {
        let source = self.buffer(copy.source)
        let destination = self.buffer(copy.destination)
        if mtl_blit_copy_buffer(
            self.queue,
            source.handle,
            copy.source_offset.reinterpret_as_uint().to_uint64(),
            destination.handle,
            copy.destination_offset.reinterpret_as_uint().to_uint64(),
            copy.size.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::ClearBuffer(clear) => {
        let buffer = self.buffer(clear.buffer)
        if mtl_blit_fill_buffer(
            self.queue,
            buffer.handle,
            clear.offset.reinterpret_as_uint().to_uint64(),
            clear.size.reinterpret_as_uint().to_uint64(),
            b'\x00',
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::CopyBufferToTexture(copy) => {
        let buffer = self.buffer(copy.source.buffer)
        let texture = self.texture(copy.destination.texture)
        let row_bytes = match copy.source.layout.bytes_per_row {
          Some(value) => value
          None =>
            texture.descriptor.format.bytes_per_row(width=copy.copy_size.width)
        }
        let image_bytes = row_bytes *
          copy.source.layout.rows_per_image.unwrap_or(copy.copy_size.height)
        if texture.descriptor.dimension == @types.TextureDimension::D3 {
          if mtl_blit_copy_buffer_to_texture(
              self.queue,
              buffer.handle,
              copy.source.layout.offset.reinterpret_as_uint().to_uint64(),
              row_bytes.reinterpret_as_uint().to_uint64(),
              image_bytes.reinterpret_as_uint().to_uint64(),
              copy.copy_size.width.reinterpret_as_uint().to_uint64(),
              copy.copy_size.height.reinterpret_as_uint().to_uint64(),
              copy.copy_size.depth_or_array_layers
              .reinterpret_as_uint()
              .to_uint64(),
              texture.handle,
              0UL,
              copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.z.reinterpret_as_uint().to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<copy.copy_size.depth_or_array_layers {
            let offset = copy.source.layout.offset + layer * image_bytes
            let slice = copy.destination.origin.z + layer
            if mtl_blit_copy_buffer_to_texture(
                self.queue,
                buffer.handle,
                offset.reinterpret_as_uint().to_uint64(),
                row_bytes.reinterpret_as_uint().to_uint64(),
                image_bytes.reinterpret_as_uint().to_uint64(),
                copy.copy_size.width.reinterpret_as_uint().to_uint64(),
                copy.copy_size.height.reinterpret_as_uint().to_uint64(),
                1UL,
                texture.handle,
                slice.reinterpret_as_uint().to_uint64(),
                copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
                0UL,
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::CopyTextureToBuffer(copy) => {
        let texture = self.texture(copy.source.texture)
        let buffer = self.buffer(copy.destination.buffer)
        let row_bytes = match copy.destination.layout.bytes_per_row {
          Some(value) => value
          None =>
            texture.descriptor.format.bytes_per_row(width=copy.copy_size.width)
        }
        let image_bytes = row_bytes *
          copy.destination.layout.rows_per_image.unwrap_or(
            copy.copy_size.height,
          )
        if texture.descriptor.dimension == @types.TextureDimension::D3 {
          if mtl_blit_copy_texture_to_buffer(
              self.queue,
              texture.handle,
              0UL,
              copy.source.mip_level.reinterpret_as_uint().to_uint64(),
              copy.source.origin.x.reinterpret_as_uint().to_uint64(),
              copy.source.origin.y.reinterpret_as_uint().to_uint64(),
              copy.source.origin.z.reinterpret_as_uint().to_uint64(),
              copy.copy_size.width.reinterpret_as_uint().to_uint64(),
              copy.copy_size.height.reinterpret_as_uint().to_uint64(),
              copy.copy_size.depth_or_array_layers
              .reinterpret_as_uint()
              .to_uint64(),
              buffer.handle,
              copy.destination.layout.offset.reinterpret_as_uint().to_uint64(),
              row_bytes.reinterpret_as_uint().to_uint64(),
              image_bytes.reinterpret_as_uint().to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<copy.copy_size.depth_or_array_layers {
            let offset = copy.destination.layout.offset + layer * image_bytes
            let slice = copy.source.origin.z + layer
            if mtl_blit_copy_texture_to_buffer(
                self.queue,
                texture.handle,
                slice.reinterpret_as_uint().to_uint64(),
                copy.source.mip_level.reinterpret_as_uint().to_uint64(),
                copy.source.origin.x.reinterpret_as_uint().to_uint64(),
                copy.source.origin.y.reinterpret_as_uint().to_uint64(),
                0UL,
                copy.copy_size.width.reinterpret_as_uint().to_uint64(),
                copy.copy_size.height.reinterpret_as_uint().to_uint64(),
                1UL,
                buffer.handle,
                offset.reinterpret_as_uint().to_uint64(),
                row_bytes.reinterpret_as_uint().to_uint64(),
                image_bytes.reinterpret_as_uint().to_uint64(),
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::CopyTextureToTexture(copy) => {
        let source = self.texture(copy.source.texture)
        let destination = self.texture(copy.destination.texture)
        let src_3d = source.descriptor.dimension == @types.TextureDimension::D3
        let dst_3d = destination.descriptor.dimension ==
          @types.TextureDimension::D3
        if src_3d && dst_3d {
          if mtl_blit_copy_texture_to_texture(
              self.queue,
              source.handle,
              0UL,
              copy.source.mip_level.reinterpret_as_uint().to_uint64(),
              copy.source.origin.x.reinterpret_as_uint().to_uint64(),
              copy.source.origin.y.reinterpret_as_uint().to_uint64(),
              copy.source.origin.z.reinterpret_as_uint().to_uint64(),
              destination.handle,
              0UL,
              copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
              copy.destination.origin.z.reinterpret_as_uint().to_uint64(),
              copy.copy_size.width.reinterpret_as_uint().to_uint64(),
              copy.copy_size.height.reinterpret_as_uint().to_uint64(),
              copy.copy_size.depth_or_array_layers
              .reinterpret_as_uint()
              .to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<copy.copy_size.depth_or_array_layers {
            let src_slice = if src_3d {
              0
            } else {
              copy.source.origin.z + layer
            }
            let src_z = if src_3d { copy.source.origin.z + layer } else { 0 }
            let dst_slice = if dst_3d {
              0
            } else {
              copy.destination.origin.z + layer
            }
            let dst_z = if dst_3d {
              copy.destination.origin.z + layer
            } else {
              0
            }
            if mtl_blit_copy_texture_to_texture(
                self.queue,
                source.handle,
                src_slice.reinterpret_as_uint().to_uint64(),
                copy.source.mip_level.reinterpret_as_uint().to_uint64(),
                copy.source.origin.x.reinterpret_as_uint().to_uint64(),
                copy.source.origin.y.reinterpret_as_uint().to_uint64(),
                src_z.reinterpret_as_uint().to_uint64(),
                destination.handle,
                dst_slice.reinterpret_as_uint().to_uint64(),
                copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
                copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
                dst_z.reinterpret_as_uint().to_uint64(),
                copy.copy_size.width.reinterpret_as_uint().to_uint64(),
                copy.copy_size.height.reinterpret_as_uint().to_uint64(),
                1UL,
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::ClearTexture(clear) => {
        let texture = self.texture(clear.texture)
        let row_bytes = texture.descriptor.format.bytes_per_row(
          width=clear.size.width,
        )
        if texture.descriptor.dimension == @types.TextureDimension::D3 {
          if mtl_blit_clear_texture(
              self.queue,
              texture.handle,
              clear.mip_level.reinterpret_as_uint().to_uint64(),
              0UL,
              clear.origin.x.reinterpret_as_uint().to_uint64(),
              clear.origin.y.reinterpret_as_uint().to_uint64(),
              clear.origin.z.reinterpret_as_uint().to_uint64(),
              clear.size.width.reinterpret_as_uint().to_uint64(),
              clear.size.height.reinterpret_as_uint().to_uint64(),
              clear.size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
              row_bytes.reinterpret_as_uint().to_uint64(),
            ) ==
            0 {
            raise @hal.HalError::failed(last_mtl_error())
          }
        } else {
          for layer in 0..<clear.size.depth_or_array_layers {
            let slice = clear.origin.z + layer
            if mtl_blit_clear_texture(
                self.queue,
                texture.handle,
                clear.mip_level.reinterpret_as_uint().to_uint64(),
                slice.reinterpret_as_uint().to_uint64(),
                clear.origin.x.reinterpret_as_uint().to_uint64(),
                clear.origin.y.reinterpret_as_uint().to_uint64(),
                0UL,
                clear.size.width.reinterpret_as_uint().to_uint64(),
                clear.size.height.reinterpret_as_uint().to_uint64(),
                1UL,
                row_bytes.reinterpret_as_uint().to_uint64(),
              ) ==
              0 {
              raise @hal.HalError::failed(last_mtl_error())
            }
          }
        }
      }
      @types.Command::ResolveQuerySet(resolve) => {
        let qs = self.query_set(resolve.query_set)
        let dst = self.buffer(resolve.destination)
        if mtl_blit_resolve_query_set(
            self.queue,
            qs.handle,
            resolve.first_query.reinterpret_as_uint().to_uint64(),
            resolve.query_count.reinterpret_as_uint().to_uint64(),
            dst.handle,
            resolve.destination_offset.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::RenderPass(pass) => self.submit_render_pass(pass)
      @types.Command::ComputePass(pass) => self.submit_compute_pass(pass)
    }
  }
  if mtl_command_end(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
priv struct RenderEncodingState {
  mut pipeline : RenderPipelineRecord?
  bound_groups : Map[Int32, @types.SetBindGroup]
  mut bindings_dirty : Bool
  immediates : FixedArray[Byte]
  mut immediates_len : Int32
  mut immediates_dirty : Bool
  mut index_buffer : Int64?
  mut index_format : @types.IndexFormat
  mut index_offset : UInt64
}

///|
fn dynamic_offsets_map(
  plan : MetalBindingPlan,
  group_index : Int32,
  dynamic_offsets : Array[Int32],
) -> Map[Int32, Int32] {
  let out : Map[Int32, Int32] = Map([])
  match plan.dynamic_bindings.get(group_index) {
    Some(bindings) =>
      for i, binding in bindings {
        if i < dynamic_offsets.length() {
          out[binding] = dynamic_offsets[i]
        }
      }
    None => ()
  }
  out
}

///|
fn Backend::flush_render_bindings(
  self : Backend,
  state : RenderEncodingState,
) -> Unit raise @hal.HalError {
  if state.immediates_dirty && state.immediates_len > 0 {
    let slice : Array[Byte] = []
    for i in 0..<state.immediates_len {
      slice.push(state.immediates[i])
    }
    let data = Bytes::from_array(slice)
    let slot = mtl_immediates_slot.reinterpret_as_uint().to_uint64()
    if mtl_render_set_bytes(
        self.queue,
        1,
        data,
        data.length().reinterpret_as_uint().to_uint64(),
        slot,
      ) ==
      0 ||
      mtl_render_set_bytes(
        self.queue,
        0,
        data,
        data.length().reinterpret_as_uint().to_uint64(),
        slot,
      ) ==
      0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
    state.immediates_dirty = false
  }
  if !state.bindings_dirty {
    return
  }
  let pipeline = match state.pipeline {
    Some(pipeline) => pipeline
    None => return
  }
  let plan = pipeline.plan
  for _, group in state.bound_groups {
    let bind_group = match self.bind_groups.get(group.group.raw()) {
      Some(bind_group) => bind_group
      None =>
        raise @hal.HalError::missing("metal bind group \{group.group.raw()}")
    }
    let dyn_offsets = dynamic_offsets_map(
      plan,
      group.index,
      group.dynamic_offsets,
    )
    for entry in bind_group.entries {
      let key = binding_key(group.index, entry.binding)
      let vis = plan.visibilities
        .get(key)
        .unwrap_or(
          @types.ShaderStages::vertex() | @types.ShaderStages::fragment(),
        )
      let for_vertex = vis.contains(@types.ShaderStages::vertex())
      let for_fragment = vis.contains(@types.ShaderStages::fragment())
      match entry.resource {
        @types.BindingResource::Buffer(binding) =>
          match plan.buffer_slots.get(key) {
            Some(slot) => {
              let buffer = self.buffer(binding.buffer)
              let offset = (binding.offset +
                dyn_offsets.get(entry.binding).unwrap_or(0))
                .reinterpret_as_uint()
                .to_uint64()
              let slot_u64 = slot.reinterpret_as_uint().to_uint64()
              if for_vertex &&
                mtl_render_set_buffer(
                  self.queue,
                  1,
                  buffer.handle,
                  offset,
                  slot_u64,
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
              if for_fragment &&
                mtl_render_set_buffer(
                  self.queue,
                  0,
                  buffer.handle,
                  offset,
                  slot_u64,
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
        @types.BindingResource::TextureView(view_id) =>
          match plan.texture_slots.get(key) {
            Some(slot) => {
              let view = self.view(view_id)
              self.texture_for_view(view_id) |> ignore
              let slot_u64 = slot.reinterpret_as_uint().to_uint64()
              if for_vertex &&
                mtl_render_set_texture(self.queue, 1, view.handle, slot_u64) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
              if for_fragment &&
                mtl_render_set_texture(self.queue, 0, view.handle, slot_u64) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
        @types.BindingResource::Sampler(sampler_id) =>
          match plan.sampler_slots.get(key) {
            Some(slot) => {
              let sampler = self.sampler(sampler_id)
              let slot_u64 = slot.reinterpret_as_uint().to_uint64()
              if for_vertex &&
                mtl_render_set_sampler(self.queue, 1, sampler.handle, slot_u64) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
              if for_fragment &&
                mtl_render_set_sampler(self.queue, 0, sampler.handle, slot_u64) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
      }
    }
  }
  state.bindings_dirty = false
}

///|
fn write_immediates_bytes(
  staging : FixedArray[Byte],
  current_len : Int32,
  immediates : @types.SetImmediates,
) -> Int32 raise @hal.HalError {
  let end = immediates.range_offset + immediates.data.length()
  if immediates.range_offset < 0 || end > staging.length() {
    raise @hal.HalError::unsupported(
      "metal: immediates range \{immediates.range_offset}..\{end} exceeds 128 bytes",
    )
  }
  for i in 0..<immediates.data.length() {
    staging[immediates.range_offset + i] = immediates.data[i]
  }
  if end > current_len {
    end
  } else {
    current_len
  }
}

///|
fn Backend::encode_render_command(
  self : Backend,
  command : @types.RenderCommand,
  state : RenderEncodingState,
) -> Unit raise @hal.HalError {
  match command {
    @types.RenderCommand::SetPipeline(id) => {
      let pipeline = match self.render_pipelines.get(id.raw()) {
        Some(pipeline) => pipeline
        None =>
          raise @hal.HalError::missing("metal render pipeline \{id.raw()}")
      }
      if mtl_render_set_pipeline(self.queue, pipeline.handle) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
      if mtl_render_set_depth_bias(
          self.queue,
          pipeline.bias_constant.to_double(),
          pipeline.bias_slope,
          pipeline.bias_clamp,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
      state.pipeline = Some(pipeline)
      state.bindings_dirty = true
    }
    @types.RenderCommand::SetBindGroup(group) => {
      state.bound_groups[group.index] = group
      state.bindings_dirty = true
    }
    @types.RenderCommand::SetImmediates(imm) => {
      state.immediates_len = write_immediates_bytes(
        state.immediates,
        state.immediates_len,
        imm,
      )
      state.immediates_dirty = true
    }
    @types.RenderCommand::SetVertexBuffer(binding) => {
      let buffer = self.buffer(binding.buffer)
      if mtl_render_set_vertex_buffer(
          self.queue,
          buffer.handle,
          binding.offset.reinterpret_as_uint().to_uint64(),
          mtl_vertex_buffer_slot(binding.slot).reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::SetIndexBuffer(binding) => {
      let buffer = self.buffer(binding.buffer)
      state.index_buffer = Some(buffer.handle)
      state.index_format = binding.format
      state.index_offset = binding.offset.reinterpret_as_uint().to_uint64()
    }
    @types.RenderCommand::Draw(arguments) => {
      self.flush_render_bindings(state)
      if mtl_render_draw(
          self.queue,
          arguments.vertex_count.reinterpret_as_uint().to_uint64(),
          arguments.instance_count.reinterpret_as_uint().to_uint64(),
          arguments.first_vertex.reinterpret_as_uint().to_uint64(),
          arguments.first_instance.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::DrawIndexed(arguments) => {
      self.flush_render_bindings(state)
      let index_buffer = match state.index_buffer {
        Some(handle) => handle
        None =>
          raise @hal.HalError::failed(
            "metal: drawIndexed without an index buffer",
          )
      }
      if mtl_render_draw_indexed(
          self.queue,
          arguments.index_count.reinterpret_as_uint().to_uint64(),
          arguments.instance_count.reinterpret_as_uint().to_uint64(),
          arguments.first_index.reinterpret_as_uint().to_uint64(),
          arguments.base_vertex,
          arguments.first_instance.reinterpret_as_uint().to_uint64(),
          index_buffer,
          mtl_index_type(state.index_format),
          state.index_offset,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::DrawIndirect(indirect) => {
      self.flush_render_bindings(state)
      let buffer = self.buffer(indirect.buffer)
      if mtl_render_draw_indirect(
          self.queue,
          buffer.handle,
          indirect.offset.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::DrawIndexedIndirect(indirect) => {
      self.flush_render_bindings(state)
      let buffer = self.buffer(indirect.buffer)
      let index_buffer = match state.index_buffer {
        Some(handle) => handle
        None =>
          raise @hal.HalError::failed(
            "metal: drawIndexedIndirect without an index buffer",
          )
      }
      if mtl_render_draw_indexed_indirect(
          self.queue,
          index_buffer,
          state.index_offset,
          mtl_index_type(state.index_format),
          buffer.handle,
          indirect.offset.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::SetViewport(viewport) =>
      if mtl_render_set_viewport(
          self.queue,
          viewport.x,
          viewport.y,
          viewport.width,
          viewport.height,
          viewport.min_depth,
          viewport.max_depth,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::SetScissorRect(rect) =>
      if mtl_render_set_scissor(
          self.queue,
          rect.x.reinterpret_as_uint().to_uint64(),
          rect.y.reinterpret_as_uint().to_uint64(),
          rect.width.reinterpret_as_uint().to_uint64(),
          rect.height.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::SetBlendConstant(color) =>
      if mtl_render_set_blend_color(
          self.queue,
          color.r,
          color.g,
          color.b,
          color.a,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::SetStencilReference(reference) =>
      if mtl_render_set_stencil_reference(self.queue, reference) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::BeginOcclusionQuery(query_index) =>
      if mtl_render_set_visibility_mode(
          self.queue,
          1,
          (query_index * 8).reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::EndOcclusionQuery =>
      if mtl_render_set_visibility_mode(self.queue, 0, 0UL) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    @types.RenderCommand::WriteTimestamp(wt) => {
      if !self.caps.supports_timestamp_draw {
        raise @hal.HalError::unsupported(
          "metal: per-draw render timestamp writes are not supported on this GPU; use pass timestamp_writes",
        )
      }
      let qs = self.query_set(wt.query_set)
      if mtl_render_write_timestamp(
          self.queue,
          qs.handle,
          wt.query_index.reinterpret_as_uint().to_uint64(),
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    @types.RenderCommand::ExecuteBundles(bundles) =>
      for bundle in bundles {
        for inner in bundle.commands {
          self.encode_render_command(inner, state)
        }
      }
    @types.RenderCommand::InsertDebugMarker(_)
    | @types.RenderCommand::PushDebugGroup(_)
    | @types.RenderCommand::PopDebugGroup => ()
  }
}

///|
fn Backend::submit_render_pass(
  self : Backend,
  pass : @types.RenderPassCommand,
) -> Unit raise @hal.HalError {
  let pass_handle = mtl_render_pass_create()
  if pass_handle == 0L {
    raise @hal.HalError::failed(last_mtl_error())
  }
  let mut pass_alive = true
  errdefer (if pass_alive { mtl_render_pass_destroy(pass_handle) })
  match pass.occlusion_query_set {
    Some(qs_id) => {
      let qs = self.query_set(qs_id)
      if mtl_render_pass_set_occlusion(pass_handle, qs.handle) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None => ()
  }
  match pass.timestamp_writes {
    Some(ts) => {
      let qs = self.query_set(ts.query_set)
      let begin_idx = ts.beginning_of_pass_write_index.unwrap_or(-1)
      let end_idx = ts.end_of_pass_write_index.unwrap_or(-1)
      if mtl_render_pass_set_timestamps(
          pass_handle,
          qs.handle,
          begin_idx,
          end_idx,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None => ()
  }
  let mut width = 0
  let mut height = 0
  for index, attachment in pass.color_attachments {
    let view = self.view(attachment.view)
    let texture = self.texture_for_view(attachment.view)
    if index == 0 {
      let size = texture.descriptor.size.physical_size(
        mip_level=view.descriptor.base_mip_level,
        format=texture.descriptor.format,
      )
      width = size.width
      height = size.height
    }
    let (resolve_handle, resolve_level, resolve_slice) = match
      attachment.resolve_target {
      Some(target) => {
        let resolve = self.view(target)
        self.texture_for_view(target) |> ignore
        (resolve.handle, 0UL, 0UL)
      }
      None => (0L, 0UL, 0UL)
    }
    let load_action = match attachment.load_op {
      @types.LoadOp::Clear => 2
      @types.LoadOp::Load => 1
    }
    let store_action = match attachment.store {
      @types.StoreOp::Store => 1
      @types.StoreOp::Discard => 0
    }
    if mtl_render_pass_set_color(
        pass_handle,
        index,
        view.handle,
        0UL,
        0UL,
        load_action,
        store_action,
        attachment.clear_value.r,
        attachment.clear_value.g,
        attachment.clear_value.b,
        attachment.clear_value.a,
        resolve_handle,
        resolve_level,
        resolve_slice,
      ) ==
      0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
  }
  match pass.depth_stencil_attachment {
    Some(attachment) => {
      let view = self.view(attachment.view)
      let texture = self.texture_for_view(attachment.view)
      if pass.color_attachments.is_empty() {
        let size = texture.descriptor.size.physical_size(
          mip_level=view.descriptor.base_mip_level,
          format=texture.descriptor.format,
        )
        width = size.width
        height = size.height
      }
      let aspect = texture.descriptor.format.info().aspect
      let has_depth = aspect == @types.FormatAspect::DepthOnly ||
        aspect == @types.FormatAspect::DepthStencil
      let has_stencil = aspect == @types.FormatAspect::StencilOnly ||
        aspect == @types.FormatAspect::DepthStencil
      let depth_load = match attachment.depth_load_op {
        @types.LoadOp::Clear => 2
        @types.LoadOp::Load => 1
      }
      let depth_store = match attachment.depth_store {
        @types.StoreOp::Store => 1
        @types.StoreOp::Discard => 0
      }
      let stencil_load = match attachment.stencil_load_op {
        @types.LoadOp::Clear => 2
        @types.LoadOp::Load => 1
      }
      let stencil_store = match attachment.stencil_store {
        @types.StoreOp::Store => 1
        @types.StoreOp::Discard => 0
      }
      if mtl_render_pass_set_depth(
          pass_handle,
          view.handle,
          0UL,
          0UL,
          if has_depth {
            1
          } else {
            0
          },
          if has_stencil {
            1
          } else {
            0
          },
          depth_load,
          depth_store,
          attachment.depth_clear_value,
          stencil_load,
          stencil_store,
          attachment.stencil_clear_value,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None => ()
  }
  if mtl_render_begin(
      self.queue,
      pass_handle,
      width.reinterpret_as_uint().to_uint64(),
      height.reinterpret_as_uint().to_uint64(),
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  pass_alive = false
  let state : RenderEncodingState = {
    pipeline: None,
    bound_groups: Map([]),
    bindings_dirty: false,
    immediates: FixedArray::make(128, b'\x00'),
    immediates_len: 0,
    immediates_dirty: false,
    index_buffer: None,
    index_format: @types.IndexFormat::Uint16,
    index_offset: 0UL,
  }
  for command in pass.commands {
    self.encode_render_command(command, state)
  }
  if mtl_render_end(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
priv struct ComputeEncodingState {
  mut pipeline : ComputePipelineRecord?
  bound_groups : Map[Int32, @types.SetBindGroup]
  mut bindings_dirty : Bool
  immediates : FixedArray[Byte]
  mut immediates_len : Int32
  mut immediates_dirty : Bool
}

///|
fn Backend::flush_compute_bindings(
  self : Backend,
  state : ComputeEncodingState,
) -> Unit raise @hal.HalError {
  if state.immediates_dirty && state.immediates_len > 0 {
    let slice : Array[Byte] = []
    for i in 0..<state.immediates_len {
      slice.push(state.immediates[i])
    }
    let data = Bytes::from_array(slice)
    if mtl_compute_set_bytes(
        self.queue,
        data,
        data.length().reinterpret_as_uint().to_uint64(),
        mtl_immediates_slot.reinterpret_as_uint().to_uint64(),
      ) ==
      0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
    state.immediates_dirty = false
  }
  if !state.bindings_dirty {
    return
  }
  let pipeline = match state.pipeline {
    Some(pipeline) => pipeline
    None => return
  }
  let plan = pipeline.plan
  for _, group in state.bound_groups {
    let bind_group = match self.bind_groups.get(group.group.raw()) {
      Some(bind_group) => bind_group
      None =>
        raise @hal.HalError::missing("metal bind group \{group.group.raw()}")
    }
    let dyn_offsets = dynamic_offsets_map(
      plan,
      group.index,
      group.dynamic_offsets,
    )
    for entry in bind_group.entries {
      let key = binding_key(group.index, entry.binding)
      let vis = plan.visibilities
        .get(key)
        .unwrap_or(@types.ShaderStages::compute())
      if !vis.contains(@types.ShaderStages::compute()) {
        continue
      }
      match entry.resource {
        @types.BindingResource::Buffer(binding) =>
          match plan.buffer_slots.get(key) {
            Some(slot) => {
              let buffer = self.buffer(binding.buffer)
              let offset = (binding.offset +
                dyn_offsets.get(entry.binding).unwrap_or(0))
                .reinterpret_as_uint()
                .to_uint64()
              if mtl_compute_set_buffer(
                  self.queue,
                  buffer.handle,
                  offset,
                  slot.reinterpret_as_uint().to_uint64(),
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
        @types.BindingResource::TextureView(view_id) =>
          match plan.texture_slots.get(key) {
            Some(slot) => {
              let view = self.view(view_id)
              self.texture_for_view(view_id) |> ignore
              if mtl_compute_set_texture(
                  self.queue,
                  view.handle,
                  slot.reinterpret_as_uint().to_uint64(),
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
        @types.BindingResource::Sampler(sampler_id) =>
          match plan.sampler_slots.get(key) {
            Some(slot) => {
              let sampler = self.sampler(sampler_id)
              if mtl_compute_set_sampler(
                  self.queue,
                  sampler.handle,
                  slot.reinterpret_as_uint().to_uint64(),
                ) ==
                0 {
                raise @hal.HalError::failed(last_mtl_error())
              }
            }
            None => ()
          }
      }
    }
  }
  state.bindings_dirty = false
}

///|
fn Backend::submit_compute_pass(
  self : Backend,
  pass : @types.ComputePassCommand,
) -> Unit raise @hal.HalError {
  match pass.timestamp_writes {
    Some(ts) => {
      let qs = self.query_set(ts.query_set)
      let begin_idx = ts.beginning_of_pass_write_index.unwrap_or(-1)
      let end_idx = ts.end_of_pass_write_index.unwrap_or(-1)
      if mtl_compute_begin_with_timestamps(
          self.queue,
          qs.handle,
          begin_idx,
          end_idx,
        ) ==
        0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
    None =>
      if mtl_compute_begin(self.queue) == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
  }
  let state : ComputeEncodingState = {
    pipeline: None,
    bound_groups: Map([]),
    bindings_dirty: false,
    immediates: FixedArray::make(128, b'\x00'),
    immediates_len: 0,
    immediates_dirty: false,
  }
  for command in pass.commands {
    match command {
      @types.ComputeCommand::SetPipeline(id) => {
        let record = match self.compute_pipelines.get(id.raw()) {
          Some(record) => record
          None =>
            raise @hal.HalError::missing("metal compute pipeline \{id.raw()}")
        }
        if mtl_compute_set_pipeline(self.queue, record.handle) == 0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
        state.pipeline = Some(record)
        state.bindings_dirty = true
      }
      @types.ComputeCommand::SetBindGroup(group) => {
        state.bound_groups[group.index] = group
        state.bindings_dirty = true
      }
      @types.ComputeCommand::DispatchWorkgroups(arguments) => {
        let current = match state.pipeline {
          Some(record) => record
          None =>
            raise @hal.HalError::failed(
              "metal: dispatch without a compute pipeline",
            )
        }
        self.flush_compute_bindings(state)
        if mtl_compute_dispatch(
            self.queue,
            arguments.x.reinterpret_as_uint().to_uint64(),
            arguments.y.reinterpret_as_uint().to_uint64(),
            arguments.z.reinterpret_as_uint().to_uint64(),
            current.workgroup_size[0].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[1].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[2].reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.ComputeCommand::InsertDebugMarker(_)
      | @types.ComputeCommand::PushDebugGroup(_)
      | @types.ComputeCommand::PopDebugGroup => ()
      @types.ComputeCommand::SetImmediates(imm) => {
        state.immediates_len = write_immediates_bytes(
          state.immediates,
          state.immediates_len,
          imm,
        )
        state.immediates_dirty = true
      }
      @types.ComputeCommand::DispatchWorkgroupsIndirect(indirect) => {
        let current = match state.pipeline {
          Some(record) => record
          None =>
            raise @hal.HalError::failed(
              "metal: indirect dispatch without a compute pipeline",
            )
        }
        self.flush_compute_bindings(state)
        let buffer = self.buffer(indirect.buffer)
        if mtl_compute_dispatch_indirect(
            self.queue,
            buffer.handle,
            indirect.offset.reinterpret_as_uint().to_uint64(),
            current.workgroup_size[0].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[1].reinterpret_as_uint().to_uint64(),
            current.workgroup_size[2].reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.ComputeCommand::WriteTimestamp(wt) => {
        if !self.caps.supports_timestamp_dispatch {
          raise @hal.HalError::unsupported(
            "metal: per-dispatch compute timestamp writes are not supported on this GPU; use pass timestamp_writes",
          )
        }
        let qs = self.query_set(wt.query_set)
        if mtl_compute_write_timestamp(
            self.queue,
            qs.handle,
            wt.query_index.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
    }
  }
  if mtl_compute_end(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
fn Backend::wait_now(self : Backend) -> Unit raise @hal.HalError {
  if mtl_queue_wait(self.queue) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
pub impl @hal.Hal for Backend with fn wait(self) -> Unit raise @hal.HalError {
  self.require_available()
  self.wait_now()
}

///|
pub impl @hal.Hal for Backend with fn read_texture(
  self,
  id,
  origin,
  size,
  mip_level,
) -> Bytes raise @hal.HalError {
  self.require_available()
  self.wait_now()
  let record = self.texture(id)
  let info = record.descriptor.format.info()
  let row_bytes = record.descriptor.format.bytes_per_row(width=size.width)
  let block_rows = (size.height + info.block_height - 1) / info.block_height
  let image_bytes = row_bytes * block_rows
  let total = image_bytes * size.depth_or_array_layers
  let packed : Array[Byte] = []
  let use_blit = record.storage_mode != 0UL
  if record.descriptor.dimension == @types.TextureDimension::D3 {
    let out = FixedArray::make(total, b'\x00')
    let ok = if use_blit {
      mtl_texture_read_blit(
        self.queue,
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        out,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    } else {
      mtl_texture_read(
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        out,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    }
    if ok == 0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
    for i in 0..<total {
      packed.push(out[i])
    }
  } else {
    let slice_buf = FixedArray::make(image_bytes, b'\x00')
    for layer in 0..<size.depth_or_array_layers {
      let slice = origin.z + layer
      let ok = if use_blit {
        mtl_texture_read_blit(
          self.queue,
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_buf,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      } else {
        mtl_texture_read(
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_buf,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      }
      if ok == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
      for i in 0..<image_bytes {
        packed.push(slice_buf[i])
      }
    }
  }
  Bytes::from_array(packed)
}

///|
pub impl @hal.Hal for Backend with fn write_texture(
  self,
  id,
  origin,
  size,
  mip_level,
  data,
) -> Unit raise @hal.HalError {
  self.require_available()
  let record = self.texture(id)
  let info = record.descriptor.format.info()
  let row_bytes = record.descriptor.format.bytes_per_row(width=size.width)
  let block_rows = (size.height + info.block_height - 1) / info.block_height
  let image_bytes = row_bytes * block_rows
  let use_blit = record.storage_mode != 0UL
  if record.descriptor.dimension == @types.TextureDimension::D3 {
    let ok = if use_blit {
      mtl_texture_write_blit(
        self.queue,
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        data,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    } else {
      mtl_texture_write(
        record.handle,
        mip_level.reinterpret_as_uint().to_uint64(),
        0UL,
        origin.x.reinterpret_as_uint().to_uint64(),
        origin.y.reinterpret_as_uint().to_uint64(),
        origin.z.reinterpret_as_uint().to_uint64(),
        size.width.reinterpret_as_uint().to_uint64(),
        size.height.reinterpret_as_uint().to_uint64(),
        size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
        data,
        row_bytes.reinterpret_as_uint().to_uint64(),
        image_bytes.reinterpret_as_uint().to_uint64(),
      )
    }
    if ok == 0 {
      raise @hal.HalError::failed(last_mtl_error())
    }
  } else {
    for layer in 0..<size.depth_or_array_layers {
      let slice = origin.z + layer
      let slice_data = if size.depth_or_array_layers == 1 {
        data
      } else {
        let start = layer * image_bytes
        data[start:start + image_bytes].to_owned()
      }
      let ok = if use_blit {
        mtl_texture_write_blit(
          self.queue,
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_data,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      } else {
        mtl_texture_write(
          record.handle,
          mip_level.reinterpret_as_uint().to_uint64(),
          slice.reinterpret_as_uint().to_uint64(),
          origin.x.reinterpret_as_uint().to_uint64(),
          origin.y.reinterpret_as_uint().to_uint64(),
          0UL,
          size.width.reinterpret_as_uint().to_uint64(),
          size.height.reinterpret_as_uint().to_uint64(),
          1UL,
          slice_data,
          row_bytes.reinterpret_as_uint().to_uint64(),
          image_bytes.reinterpret_as_uint().to_uint64(),
        )
      }
      if ok == 0 {
        raise @hal.HalError::failed(last_mtl_error())
      }
    }
  }
}

///|
#doc(hidden)
pub extend Backend with @hal.Hal::{
  name,
  limits,
  features,
  create_buffer,
  destroy_buffer,
  write_buffer,
  read_buffer,
  create_texture,
  adopt_texture,
  destroy_texture,
  create_texture_view,
  create_sampler,
  create_shader_module,
  compilation_info,
  create_bind_group_layout,
  create_bind_group,
  create_pipeline_layout,
  create_render_pipeline,
  create_compute_pipeline,
  create_query_set,
  create_external_texture,
  destroy_external_texture,
  submit,
  wait,
  read_texture,
  write_texture,
}
