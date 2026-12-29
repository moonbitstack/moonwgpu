// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
