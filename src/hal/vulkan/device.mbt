// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
