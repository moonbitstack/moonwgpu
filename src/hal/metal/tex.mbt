// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
