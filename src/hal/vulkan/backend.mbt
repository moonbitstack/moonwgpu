// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A buffer as this backend holds it.
pub struct BufferRecord {
  handle : Int64
  descriptor : @types.BufferDescriptor
  mut destroyed : Bool
}

///|
/// A texture as this backend holds it, with the layout of each mip level.
///
/// The layout is the one piece of state Vulkan requires a caller to keep: a
/// barrier may only name the layout the subresource is already in, and a wrong
/// answer is undefined behaviour rather than an error the driver reports. So it
/// is kept here, next to the descriptor, and every transition goes through
/// `transition`.
pub struct TextureRecord {
  handle : Int64
  descriptor : @types.TextureDescriptor
  format : Int64
  layouts : Array[Int32]
  mut destroyed : Bool
}

///|
pub struct ViewRecord {
  handle : Int64
  texture : UInt64
  format : Int64
  descriptor : @types.TextureViewDescriptor
}

///|
pub struct SetLayoutRecord {
  handle : Int64
  descriptor : @types.BindGroupLayoutDescriptor
}

///|
pub struct SetRecord {
  handle : Int64
  layout : UInt64
  descriptor : @types.BindGroupDescriptor
}

///|
pub struct PipelineLayoutRecord {
  handle : Int64
  descriptor : @types.PipelineLayoutDescriptor
}

///|
pub struct PipelineRecord {
  handle : Int64
  label : String
  compute : Bool
}

///|
/// A shader module. A module written in WGSL arrives here without a Vulkan
/// module, because compiling WGSL is the shader compiler's job and this
/// backend has none; the messages say so, and a pipeline built on it refuses.
pub struct ShaderRecord {
  handle : Int64
  descriptor : @types.ShaderModuleDescriptor
  messages : Array[@types.CompilationMessage]
}

///|
pub struct QueryRecord {
  handle : Int64
  descriptor : @types.QuerySetDescriptor
}

///|
/// The Vulkan backend.
///
/// One `VkInstance` and one `VkDevice` per `Backend`, created on the first
/// adapter the loader reports. Every object the layer above makes has a record
/// here: the Vulkan handle, the descriptor it came from, and — for a texture —
/// the layout of each subresource.
pub struct Backend {
  mut instance : Int64
  mut device : Int64
  device_name : String
  driver_version : Int64
  api_version : Int64
  dynamic_rendering : Bool
  samplers_anisotropic : Bool
  reason : String
  buffers : Map[UInt64, BufferRecord]
  textures : Map[UInt64, TextureRecord]
  views : Map[UInt64, ViewRecord]
  samplers : Map[UInt64, Int64]
  shaders : Map[UInt64, ShaderRecord]
  set_layouts : Map[UInt64, SetLayoutRecord]
  sets : Map[UInt64, SetRecord]
  pipeline_layouts : Map[UInt64, PipelineLayoutRecord]
  pipelines : Map[UInt64, PipelineRecord]
  queries : Map[UInt64, QueryRecord]
  submissions : Array[Int32]
  mut next_id : UInt64
}

///|
/// Open the backend: the loader, the first device it reports, and the command
/// pool every submission goes through.
///
/// A machine without a Vulkan loader, without a device, or without dynamic
/// rendering gets a backend that says so and refuses every call, rather than a
/// panic at the first draw.
pub fn open() -> Backend {
  let backend = {
    instance: 0L,
    device: 0L,
    device_name: "",
    driver_version: 0L,
    api_version: 0L,
    dynamic_rendering: false,
    samplers_anisotropic: false,
    reason: "",
    buffers: Map([]),
    textures: Map([]),
    views: Map([]),
    samplers: Map([]),
    shaders: Map([]),
    set_layouts: Map([]),
    sets: Map([]),
    pipeline_layouts: Map([]),
    pipelines: Map([]),
    queries: Map([]),
    submissions: [],
    next_id: 1UL,
  }
  if vk_available() == 0 {
    return { ..backend, reason: "vulkan: \{last_error()}", }
  }
  let instance = vk_instance_create()
  if instance == 0L {
    return { ..backend, reason: "vulkan: \{last_error()}", }
  }
  if vk_device_count(instance) == 0 {
    vk_instance_destroy(instance)
    return {
      ..backend,
      reason: "vulkan: the loader reports no physical device",
    }
  }
  let info = FixedArray::make(512, b'\x00')
  let length = vk_physical_info(instance, 0, info).to_int()
  let name = if length > 0 {
    let bytes = FixedArray::make(length, b'\x00')
    for i in 0..<length {
      bytes[i] = info[i]
    }
    @utf8.decode_lossy(Bytes::from_array(bytes)[:])
  } else {
    ""
  }
  let numbers = FixedArray::make(4, 0L)
  for i in 0..<4 {
    let mut value = 0L
    for byte in 0..<8 {
      let shift = (byte * 8).to_int()
      value = value | (info[256 + i * 8 + byte].to_int64() << shift)
    }
    numbers[i] = value
  }
  let report = FixedArray::make(32, 0L)
  let device = vk_device_create(instance, 0, report)
  if device == 0L {
    let reason = last_error()
    vk_instance_destroy(instance)
    return { ..backend, reason: "vulkan: \{reason}", }
  }
  {
    ..backend,
    instance,
    device,
    device_name: name,
    driver_version: numbers[1],
    api_version: numbers[0],
    dynamic_rendering: report[0] != 0L,
    samplers_anisotropic: report[1] != 0L,
  }
}

///|
/// Whether this backend can do anything at all.
pub fn Backend::available(self : Backend) -> Bool {
  self.device != 0L
}

///|
/// Why it cannot, in the words of whoever opened it.
pub fn Backend::reason(self : Backend) -> String {
  if self.reason.is_empty() && !self.available() {
    "vulkan: the backend was never opened"
  } else {
    self.reason
  }
}

///|
/// The name the driver gave the device, as in `"llvmpipe (LLVM 21.1.8, 256
/// bits)"`.
pub fn Backend::device_name(self : Backend) -> String {
  self.device_name
}

///|
/// The API version the driver reports, as `major << 22 | minor << 12 | patch`.
pub fn Backend::api_version(self : Backend) -> Int64 {
  self.api_version
}

///|
/// The driver version, whose meaning the vendor decides.
pub fn Backend::driver_version(self : Backend) -> Int64 {
  self.driver_version
}

///|
/// Release everything this backend made, then the device and the instance.
///
/// A WebGPU object has no destructor of its own beyond `destroy`, so this is
/// where a test's resources go when it is finished with them.
pub fn Backend::close(self : Backend) -> Unit {
  if self.device != 0L {
    ignore(vk_device_wait(self.device))
    for _, record in self.pipelines {
      vk_pipeline_destroy(record.handle)
    }
    for _, record in self.sets {
      vk_set_destroy(record.handle)
    }
    for _, record in self.pipeline_layouts {
      vk_pipeline_layout_destroy(record.handle)
    }
    for _, record in self.set_layouts {
      vk_set_layout_destroy(record.handle)
    }
    for _, record in self.shaders {
      if record.handle != 0L {
        vk_shader_destroy(record.handle)
      }
    }
    for _, handle in self.samplers {
      vk_sampler_destroy(handle)
    }
    for _, record in self.views {
      vk_view_destroy(record.handle)
    }
    for _, record in self.textures {
      if !record.destroyed {
        vk_texture_destroy(record.handle)
      }
    }
    for _, record in self.buffers {
      if !record.destroyed {
        vk_buffer_destroy(record.handle)
      }
    }
    for _, record in self.queries {
      vk_queries_destroy(record.handle)
    }
    vk_device_destroy(self.device)
    self.device = 0L
  }
  if self.instance != 0L {
    vk_instance_destroy(self.instance)
    self.instance = 0L
  }
}

///|
/// How many submissions this backend has completed. A test that asks whether a
/// command buffer reached the device asks this.
pub fn Backend::submissions(self : Backend) -> Int32 {
  self.submissions.length()
}

///|
fn Backend::allocate(self : Backend) -> UInt64 {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  id
}

///|
/// The record of a texture, or a refusal naming the identity.
fn Backend::texture(
  self : Backend,
  id : @types.TextureId,
) -> TextureRecord raise @hal.HalError {
  match self.textures.get(id.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("texture \{id.raw()}")
  }
}

///|
fn Backend::buffer(
  self : Backend,
  id : @types.BufferId,
) -> BufferRecord raise @hal.HalError {
  match self.buffers.get(id.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("buffer \{id.raw()}")
  }
}

///|
fn Backend::view(
  self : Backend,
  id : @types.TextureViewId,
) -> ViewRecord raise @hal.HalError {
  match self.views.get(id.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("texture view \{id.raw()}")
  }
}

///|
/// Move one subresource to `wanted`, if it is not already there.
///
/// The barrier names both layouts and both uses; `use_of_layout` says what the
/// old one was last read by, which is what the source stage has to wait for.
fn Backend::transition(
  self : Backend,
  record : TextureRecord,
  mip : Int32,
  wanted : Int32,
) -> Unit {
  if mip < 0 || mip >= record.layouts.length() {
    return
  }
  let current = record.layouts[mip]
  if current == wanted {
    return
  }
  let layers = record.descriptor.size.depth_or_array_layers
  vk_barrier(
    self.device,
    record.handle,
    mip,
    0,
    layers,
    current,
    wanted,
    use_of_layout(current),
    use_of_layout(wanted),
  )
  record.layouts[mip] = wanted
}

///|
pub impl @hal.Hal for Backend with fn name(self) {
  ignore(self)
  "vulkan"
}

///|
pub impl @hal.Hal for Backend with fn limits(self) {
  ignore(self)
  @types.Limits::webgpu()
}

///|
pub impl @hal.Hal for Backend with fn features(self) {
  ignore(self)
  @types.Features::none()
}

///|
pub impl @hal.Hal for Backend with fn create_buffer(self, descriptor) -> @types.BufferId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let handle = vk_buffer_create(
    self.device,
    descriptor.size,
    descriptor.usage.bits().reinterpret_as_int(),
    1,
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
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
        vk_buffer_destroy(record.handle)
        record.destroyed = true
      }
    None => ()
  }
}

///|
pub impl @hal.Hal for Backend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  let record = self.buffer(id)
  if vk_buffer_write(record.handle, offset, data, data.length()) == 0 {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
}

///|
pub impl @hal.Hal for Backend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  let record = self.buffer(id)
  let dst = FixedArray::make(size, b'\x00')
  if vk_buffer_read(record.handle, offset, dst, size) == 0 {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  Bytes::from_array(dst)
}

///|
/// The contract's own names, lifted so that a caller can ask a `Backend`
/// directly without importing the trait.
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

///|
/// Every byte of a buffer.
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
