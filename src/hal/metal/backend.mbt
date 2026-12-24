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
/// The Metal backend. The device and command queue stay in the bridge; this
/// record holds only the metadata the WebGPU layer needs.
pub struct Backend {
  mut device : Int64
  mut queue : Int64
  reason : String
  buffers : Map[UInt64, BufferRecord]
  textures : Map[UInt64, TextureRecord]
  views : Map[UInt64, ViewRecord]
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
      buffers: Map([]),
      textures: Map([]),
      views: Map([]),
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
      buffers: Map([]),
      textures: Map([]),
      views: Map([]),
      next_id: 1UL,
    }
  }
  {
    device,
    queue,
    reason: "",
    buffers: Map([]),
    textures: Map([]),
    views: Map([]),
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
/// Release every resource and the command queue.
pub fn Backend::close(self : Backend) -> Unit {
  if self.queue != 0L {
    mtl_queue_wait(self.queue) |> ignore
  }
  for _, buffer in self.buffers {
    if !buffer.destroyed && buffer.handle != 0L {
      mtl_buffer_destroy(buffer.handle)
      buffer.destroyed = true
    }
  }
  for _, view in self.views {
    if view.handle != 0L {
      mtl_texture_destroy(view.handle)
    }
  }
  for _, texture in self.textures {
    if !texture.destroyed && texture.handle != 0L {
      mtl_texture_destroy(texture.handle)
      texture.destroyed = true
    }
  }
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
pub impl @hal.Hal for Backend with fn limits(_self) {
  @types.Limits::webgpu()
}

///|
pub impl @hal.Hal for Backend with fn features(_self) {
  @types.Features::none()
}

///|
pub impl @hal.Hal for Backend with fn create_buffer(self, descriptor) -> @types.BufferId raise @hal.HalError {
  self.require_available()
  let storage = 0UL
  let handle = mtl_buffer_create(
    self.device,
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
        mtl_buffer_destroy(record.handle)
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
  let handle = mtl_texture_create(
    self.device,
    descriptor.size.width.reinterpret_as_uint().to_uint64(),
    descriptor.size.height.reinterpret_as_uint().to_uint64(),
    descriptor.size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
    descriptor.mip_level_count.reinterpret_as_uint().to_uint64(),
    descriptor.sample_count.reinterpret_as_uint().to_uint64(),
    format,
    mtl_texture_type(descriptor),
    mtl_texture_usage(descriptor.usage),
    0UL,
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
  self.textures[id] = { handle, descriptor, destroyed: false, }
  @types.TextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn adopt_texture(self, _id, _descriptor) -> Unit raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported(
    "metal: surface textures are not implemented yet",
  )
}

///|
pub impl @hal.Hal for Backend with fn destroy_texture(self, id) -> Unit {
  match self.textures.get(id.raw()) {
    Some(record) =>
      if !record.destroyed {
        mtl_texture_destroy(record.handle)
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
  let format = match descriptor.format {
    Some(format) =>
      match mtl_pixel_format(format) {
        Some(format) => format
        None =>
          raise @hal.HalError::unsupported(
            "metal: texture view format \{format.name()} is not implemented",
          )
      }
    None =>
      match mtl_pixel_format(record.descriptor.format) {
        Some(format) => format
        None =>
          raise @hal.HalError::unsupported(
            "metal: texture view format is not implemented",
          )
      }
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
  let base_slice = descriptor.base_array_layer
  let slice_count = descriptor.array_layer_count.unwrap_or(
    record.descriptor.size.depth_or_array_layers - base_slice,
  )
  let handle = mtl_texture_view_create(
    record.handle,
    format,
    mtl_view_type(dimension),
    base_mip.reinterpret_as_uint().to_uint64(),
    mip_count.reinterpret_as_uint().to_uint64(),
    base_slice.reinterpret_as_uint().to_uint64(),
    slice_count.reinterpret_as_uint().to_uint64(),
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
pub impl @hal.Hal for Backend with fn create_sampler(self, _descriptor) -> @types.SamplerId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported("metal: samplers are not implemented yet")
}

///|
pub impl @hal.Hal for Backend with fn create_shader_module(self, _descriptor) -> @types.ShaderModuleId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported(
    "metal: shader compilation is not implemented yet",
  )
}

///|
pub impl @hal.Hal for Backend with fn compilation_info(_self, _id) {
  []
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(
  self,
  _descriptor,
) -> @types.BindGroupLayoutId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported("metal: bind groups are not implemented yet")
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, _descriptor) -> @types.BindGroupId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported("metal: bind groups are not implemented yet")
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, _descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported("metal: pipelines are not implemented yet")
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, _descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported(
    "metal: render pipelines are not implemented yet",
  )
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, _descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported(
    "metal: compute pipelines are not implemented yet",
  )
}

///|
pub impl @hal.Hal for Backend with fn create_query_set(self, _descriptor) -> @types.QuerySetId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported("metal: query sets are not implemented yet")
}

///|
pub impl @hal.Hal for Backend with fn create_external_texture(self, _descriptor) -> @types.ExternalTextureId raise @hal.HalError {
  self.require_available()
  raise @hal.HalError::unsupported(
    "metal: external textures are not implemented yet",
  )
}

///|
pub impl @hal.Hal for Backend with fn destroy_external_texture(_self, _id) -> Unit {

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
            copy.destination.origin.z.reinterpret_as_uint().to_uint64(),
            copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
            copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
            copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
            0UL,
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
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
        if mtl_blit_copy_texture_to_buffer(
            self.queue,
            texture.handle,
            copy.source.origin.z.reinterpret_as_uint().to_uint64(),
            copy.source.mip_level.reinterpret_as_uint().to_uint64(),
            copy.source.origin.x.reinterpret_as_uint().to_uint64(),
            copy.source.origin.y.reinterpret_as_uint().to_uint64(),
            0UL,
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
      }
      @types.Command::CopyTextureToTexture(copy) => {
        let source = self.texture(copy.source.texture)
        let destination = self.texture(copy.destination.texture)
        if mtl_blit_copy_texture_to_texture(
            self.queue,
            source.handle,
            copy.source.origin.z.reinterpret_as_uint().to_uint64(),
            copy.source.mip_level.reinterpret_as_uint().to_uint64(),
            copy.source.origin.x.reinterpret_as_uint().to_uint64(),
            copy.source.origin.y.reinterpret_as_uint().to_uint64(),
            0UL,
            destination.handle,
            copy.destination.origin.z.reinterpret_as_uint().to_uint64(),
            copy.destination.mip_level.reinterpret_as_uint().to_uint64(),
            copy.destination.origin.x.reinterpret_as_uint().to_uint64(),
            copy.destination.origin.y.reinterpret_as_uint().to_uint64(),
            0UL,
            copy.copy_size.width.reinterpret_as_uint().to_uint64(),
            copy.copy_size.height.reinterpret_as_uint().to_uint64(),
            copy.copy_size.depth_or_array_layers
            .reinterpret_as_uint()
            .to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::ClearTexture(clear) => {
        let texture = self.texture(clear.texture)
        let row_bytes = texture.descriptor.format.bytes_per_row(
          width=clear.size.width,
        )
        if mtl_blit_clear_texture(
            self.queue,
            texture.handle,
            clear.mip_level.reinterpret_as_uint().to_uint64(),
            clear.origin.z.reinterpret_as_uint().to_uint64(),
            clear.origin.x.reinterpret_as_uint().to_uint64(),
            clear.origin.y.reinterpret_as_uint().to_uint64(),
            0UL,
            clear.size.width.reinterpret_as_uint().to_uint64(),
            clear.size.height.reinterpret_as_uint().to_uint64(),
            clear.size.depth_or_array_layers.reinterpret_as_uint().to_uint64(),
            row_bytes.reinterpret_as_uint().to_uint64(),
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      @types.Command::RenderPass(pass) => {
        if pass.color_attachments.is_empty() || !pass.commands.is_empty() {
          raise @hal.HalError::unsupported(
            "metal: only clear-only render passes are implemented",
          )
        }
        if pass.color_attachments.length() > 1 {
          raise @hal.HalError::unsupported(
            "metal: multiple color attachments are not implemented yet",
          )
        }
        let attachment = pass.color_attachments[0]
        match attachment.load_op {
          @types.LoadOp::Clear => ()
          @types.LoadOp::Load =>
            raise @hal.HalError::unsupported(
              "metal: render passes without a clear are not implemented yet",
            )
        }
        let texture = self.texture_for_view(attachment.view)
        if mtl_clear_texture_render(
            self.queue,
            texture.handle,
            attachment.clear_value.r,
            attachment.clear_value.g,
            attachment.clear_value.b,
            attachment.clear_value.a,
            0UL,
            0UL,
          ) ==
          0 {
          raise @hal.HalError::failed(last_mtl_error())
        }
      }
      _ =>
        raise @hal.HalError::unsupported(
          "metal: this command is not implemented yet",
        )
    }
  }
  if mtl_command_end(self.queue) == 0 {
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
  let row_bytes = record.descriptor.format.bytes_per_row(width=size.width)
  let image_bytes = row_bytes * size.height
  let total = image_bytes * size.depth_or_array_layers
  let out = FixedArray::make(total, b'\x00')
  if mtl_texture_read(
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
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  let packed : Array[Byte] = []
  for i in 0..<total {
    packed.push(out[i])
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
  let row_bytes = record.descriptor.format.bytes_per_row(width=size.width)
  let image_bytes = row_bytes * size.height
  if mtl_texture_write(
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
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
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
