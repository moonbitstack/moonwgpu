// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub impl @hal.Hal for Backend with fn create_texture(self, descriptor) -> @types.TextureId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let code = format_code(descriptor.format)
  let size = descriptor.size
  let depth = if descriptor.dimension is @types.TextureDimension::D3 {
    size.depth_or_array_layers
  } else {
    1
  }
  let layers = if descriptor.dimension is @types.TextureDimension::D3 {
    1
  } else {
    size.depth_or_array_layers
  }
  let handle = vk_texture_create(
    self.device,
    size.width,
    size.height,
    depth,
    layers,
    descriptor.mip_level_count,
    descriptor.sample_count,
    texture_dimension(descriptor.dimension),
    code,
    image_usage(descriptor.usage, descriptor.format),
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let layouts = Array::make(descriptor.mip_level_count, layout_undefined)
  let id = self.allocate()
  self.textures[id] = {
    handle,
    descriptor,
    format: code,
    layouts,
    destroyed: false,
  }
  @types.TextureId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn adopt_texture(
  _self,
  _texture,
  _descriptor,
) -> Unit raise @hal.HalError {
  raise @hal.HalError::unsupported(
    "vulkan: surface-backed textures are not implemented",
  )
}

///|
pub impl @hal.Hal for Backend with fn destroy_texture(self, id) {
  match self.textures.get(id.raw()) {
    Some(record) =>
      if !record.destroyed {
        vk_texture_destroy(record.handle)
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
  let record = self.texture(texture)
  let format = match descriptor.format {
    Some(format) => format_code(format)
    None => record.format
  }
  let dimension = match descriptor.dimension {
    Some(dimension) => view_dimension(dimension)
    None =>
      match record.descriptor.dimension {
        @types.TextureDimension::D1 => 0
        @types.TextureDimension::D3 => 5
        @types.TextureDimension::D2 =>
          if record.descriptor.size.depth_or_array_layers > 1 {
            2
          } else {
            1
          }
      }
  }
  let handle = vk_view_create(
    self.device,
    record.handle,
    format,
    dimension,
    aspect_code(descriptor.aspect),
    descriptor.base_mip_level,
    descriptor.mip_level_count.unwrap_or(0),
    descriptor.base_array_layer,
    descriptor.array_layer_count.unwrap_or(0),
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.views[id] = { handle, texture: texture.raw(), format, descriptor, }
  @types.TextureViewId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_sampler(self, descriptor) -> @types.SamplerId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let compare_enabled = match descriptor.compare {
    Some(_) => 1
    None => 0
  }
  let compare = match descriptor.compare {
    Some(compare) => compare_code(compare)
    None => 7
  }
  let anisotropy = if self.samplers_anisotropic {
    match descriptor.max_anisotropy {
      n => if n > 1 { n.to_double() } else { 1.0 }
    }
  } else {
    1.0
  }
  let handle = vk_sampler_create(
    self.device,
    filter_code(descriptor.mag_filter),
    filter_code(descriptor.min_filter),
    filter_code(descriptor.mipmap_filter),
    address_code(descriptor.address_mode_u),
    address_code(descriptor.address_mode_v),
    address_code(descriptor.address_mode_w),
    descriptor.lod_min_clamp,
    descriptor.lod_max_clamp,
    compare_enabled,
    compare,
    anisotropy,
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.samplers[id] = handle
  @types.SamplerId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_external_texture(self, descriptor) -> @types.ExternalTextureId raise @hal.HalError {
  ignore(self.device)
  ignore(descriptor)
  raise @hal.HalError::unsupported(
    "vulkan: an external frame needs the platform's importer, which belongs to the windowing layer",
  )
}

///|
pub impl @hal.Hal for Backend with fn destroy_external_texture(self, id) {
  // This backend makes no external texture, so there is nothing to release.
  ignore(self.device)
  ignore(id)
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
  let record = self.texture(id)
  let bytes = subresource_bytes(
    record.descriptor.format,
    @types.Extent3d::new(
      width=extent.width,
      height=extent.height,
      depth_or_array_layers=extent.depth_or_array_layers,
    ),
  )
  if data.length() < bytes {
    raise @hal.HalError::failed(
      "vulkan: \{data.length()} bytes for a subresource of \{bytes}",
    )
  }
  let current = if mip_level < record.layouts.length() {
    record.layouts[mip_level]
  } else {
    layout_undefined
  }
  if vk_texture_write(
      self.device,
      record.handle,
      mip_level,
      origin.x,
      origin.y,
      origin.z,
      extent.width,
      extent.height,
      extent.depth_or_array_layers,
      current,
      bytes,
      data,
    ) ==
    0 {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  if mip_level < record.layouts.length() {
    record.layouts[mip_level] = layout_transfer_destination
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
  let record = self.texture(id)
  let size = @types.Extent3d::new(
    width=extent.width,
    height=extent.height,
    depth_or_array_layers=extent.depth_or_array_layers,
  )
  let bytes = subresource_bytes(record.descriptor.format, size)
  let dst = FixedArray::make(bytes, b'\x00')
  let current = if mip_level < record.layouts.length() {
    record.layouts[mip_level]
  } else {
    layout_undefined
  }
  if vk_texture_read(
      self.device,
      record.handle,
      mip_level,
      origin.x,
      origin.y,
      origin.z,
      extent.width,
      extent.height,
      extent.depth_or_array_layers,
      current,
      bytes,
      dst,
    ) ==
    0 {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  if mip_level < record.layouts.length() {
    record.layouts[mip_level] = layout_transfer_source
  }
  Bytes::from_array(dst)
}

///|
/// Every texel of one mip level, packed row by row.
///
/// The read-back the specification spells as a copy into a mapped buffer; a
/// test or an example that only wants to look at the result asks for it here.
pub fn Backend::texture_bytes(
  self : Backend,
  id : @types.TextureId,
  mip_level~ : Int32 = 0,
) -> Array[Byte] raise @hal.HalError {
  let record = self.texture(id)
  let size = record.descriptor.size.physical_size(
    mip_level~,
    format=record.descriptor.format,
  )
  let extent = @types.Extent3d::new(
    width=size.width,
    height=size.height,
    depth_or_array_layers=size.depth_or_array_layers,
  )
  let bytes = self.read_texture(id, @types.Origin3d::new(), extent, mip_level)
  let out : Array[Byte] = []
  for i in 0..<bytes.length() {
    out.push(bytes[i])
  }
  out
}
