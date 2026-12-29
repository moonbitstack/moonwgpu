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
