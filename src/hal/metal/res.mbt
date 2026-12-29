// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
