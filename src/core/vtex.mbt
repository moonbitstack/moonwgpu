// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The rules a `GPUTextureDescriptor` must satisfy.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-createtexture "validating
/// GPUTextureDescriptor".
pub fn validate_texture_descriptor(
  descriptor : @types.TextureDescriptor,
  limits : @types.Limits,
  features : @types.Features,
) -> Unit raise Refused {
  let bits = descriptor.usage.bits()
  require(
    bits != 0U,
    @types.InvalidTextureUsage,
    "descriptor.usage",
    "at least one flag",
    "none",
  )
  require(
    (bits & (0xFFFF_FFFFU ^ @types.TextureUsages::all().bits())) == 0U,
    @types.InvalidTextureUsage,
    "descriptor.usage",
    "only the flags GPUTextureUsage defines",
    describe_usages(bits, texture_usage_names()),
  )
  let size = descriptor.size
  require_int(
    size.width > 0,
    @types.InvalidTextureDimension,
    "descriptor.size.width",
    1,
    size.width,
  )
  require_int(
    size.height > 0,
    @types.InvalidTextureDimension,
    "descriptor.size.height",
    1,
    size.height,
  )
  require_int(
    size.depth_or_array_layers > 0,
    @types.InvalidTextureDimension,
    "descriptor.size.depthOrArrayLayers",
    1,
    size.depth_or_array_layers,
  )
  require_int(
    descriptor.mip_level_count > 0,
    @types.InvalidTextureDescriptor,
    "descriptor.mipLevelCount",
    1,
    descriptor.mip_level_count,
  )
  require(
    descriptor.sample_count == 1 || descriptor.sample_count == 4,
    @types.InvalidTextureSampleCount,
    "descriptor.sampleCount",
    "1 or 4",
    descriptor.sample_count.to_string(),
  )
  let info = descriptor.format.info()
  // A format that needs a feature cannot be used until that feature is on.
  match info.feature {
    Some(feature) =>
      require(
        features.contains(feature),
        @types.MissingFeature,
        "descriptor.format",
        feature.name(),
        "feature disabled",
      )
    None => ()
  }
  for view_format in descriptor.view_formats {
    match view_format.info().feature {
      Some(feature) =>
        require(
          features.contains(feature),
          @types.MissingFeature,
          "descriptor.viewFormats",
          feature.name(),
          "feature disabled",
        )
      None => ()
    }
  }
  let uncompressed_colour = info.block_width == 1 &&
    info.block_height == 1 &&
    info.aspect == @types.FormatAspect::Color
  match descriptor.dimension {
    @types.TextureDimension::D1 => {
      require_int(
        size.width <= limits.max_texture_dimension_1d,
        @types.LimitExceeded,
        "descriptor.size.width",
        limits.max_texture_dimension_1d,
        size.width,
      )
      require_int(
        size.height == 1,
        @types.InvalidTextureDimension,
        "descriptor.size.height",
        1,
        size.height,
      )
      require_int(
        size.depth_or_array_layers == 1,
        @types.InvalidTextureDimension,
        "descriptor.size.depthOrArrayLayers",
        1,
        size.depth_or_array_layers,
      )
      require_int(
        descriptor.sample_count == 1,
        @types.InvalidTextureSampleCount,
        "descriptor.sampleCount",
        1,
        descriptor.sample_count,
      )
      require(
        uncompressed_colour,
        @types.InvalidTextureFormat,
        "descriptor.format",
        "an uncompressed colour format",
        descriptor.format.name(),
      )
    }
    @types.TextureDimension::D2 => {
      require_int(
        size.width <= limits.max_texture_dimension_2d,
        @types.LimitExceeded,
        "descriptor.size.width",
        limits.max_texture_dimension_2d,
        size.width,
      )
      require_int(
        size.height <= limits.max_texture_dimension_2d,
        @types.LimitExceeded,
        "descriptor.size.height",
        limits.max_texture_dimension_2d,
        size.height,
      )
      require_int(
        size.depth_or_array_layers <= limits.max_texture_array_layers,
        @types.LimitExceeded,
        "descriptor.size.depthOrArrayLayers",
        limits.max_texture_array_layers,
        size.depth_or_array_layers,
      )
    }
    @types.TextureDimension::D3 => {
      require_int(
        size.width <= limits.max_texture_dimension_3d,
        @types.LimitExceeded,
        "descriptor.size.width",
        limits.max_texture_dimension_3d,
        size.width,
      )
      require_int(
        size.height <= limits.max_texture_dimension_3d,
        @types.LimitExceeded,
        "descriptor.size.height",
        limits.max_texture_dimension_3d,
        size.height,
      )
      require_int(
        size.depth_or_array_layers <= limits.max_texture_dimension_3d,
        @types.LimitExceeded,
        "descriptor.size.depthOrArrayLayers",
        limits.max_texture_dimension_3d,
        size.depth_or_array_layers,
      )
      require_int(
        descriptor.sample_count == 1,
        @types.InvalidTextureSampleCount,
        "descriptor.sampleCount",
        1,
        descriptor.sample_count,
      )
      require(
        uncompressed_colour,
        @types.InvalidTextureDimension,
        "descriptor.format",
        "a format that can be three-dimensional",
        descriptor.format.name(),
      )
    }
  }
  // A block-compressed size has to be a whole number of blocks unless the
  // feature that allows partial blocks is on.
  if !features.contains(@types.TextureCompressionUnaligned) {
    require_same(
      0,
      size.width % info.block_width,
      @types.InvalidTextureDimension,
      "descriptor.size.width",
    )
    require_same(
      0,
      size.height % info.block_height,
      @types.InvalidTextureDimension,
      "descriptor.size.height",
    )
  }
  if descriptor.sample_count > 1 {
    require_int(
      descriptor.mip_level_count == 1,
      @types.InvalidTextureDescriptor,
      "descriptor.mipLevelCount",
      1,
      descriptor.mip_level_count,
    )
    require_int(
      size.depth_or_array_layers == 1,
      @types.InvalidTextureDimension,
      "descriptor.size.depthOrArrayLayers",
      1,
      size.depth_or_array_layers,
    )
    require(
      (bits & @types.TextureUsages::storage_binding().bits()) == 0U,
      @types.InvalidTextureUsage,
      "descriptor.usage",
      "no STORAGE_BINDING on a multisampled texture",
      describe_usages(bits, texture_usage_names()),
    )
    require(
      (bits & @types.TextureUsages::render_attachment().bits()) != 0U,
      @types.InvalidTextureUsage,
      "descriptor.usage",
      "RENDER_ATTACHMENT on a multisampled texture",
      describe_usages(bits, texture_usage_names()),
    )
    let is_rg11b10_renderable = descriptor.format ==
      @types.TextureFormat::Rg11b10ufloat &&
      features.contains(@types.Rg11b10ufloatRenderable)
    require(
      info.multisample || is_rg11b10_renderable,
      @types.InvalidTextureSampleCount,
      "descriptor.format",
      "a format that supports multisampling",
      descriptor.format.name(),
    )
  }
  let maximum_mips = size.max_mip_level_count()
  require_int(
    descriptor.mip_level_count <= maximum_mips,
    @types.InvalidTextureDescriptor,
    "descriptor.mipLevelCount",
    maximum_mips,
    descriptor.mip_level_count,
  )
  if (bits & @types.TextureUsages::render_attachment().bits()) != 0U {
    // A depth or stencil format is renderable as a depth-stencil attachment
    // even though it is never a colour target.
    let renderable = info.render_attachment ||
      info.aspect != @types.FormatAspect::Color ||
      (
        descriptor.format == @types.TextureFormat::Rg11b10ufloat &&
        features.contains(@types.Rg11b10ufloatRenderable)
      )
    require(
      renderable,
      @types.InvalidTextureUsage,
      "descriptor.format",
      "a renderable format",
      descriptor.format.name(),
    )
    require(
      descriptor.dimension != @types.TextureDimension::D1,
      @types.InvalidTextureDimension,
      "descriptor.dimension",
      "2d or 3d with RENDER_ATTACHMENT",
      "1d",
    )
  }
  if (bits & @types.TextureUsages::storage_binding().bits()) != 0U {
    let storage_ok = info.storage != @types.StorageAccess::None ||
      (
        descriptor.format == @types.TextureFormat::Bgra8unorm &&
        features.contains(@types.Bgra8unormStorage)
      )
    require(
      storage_ok,
      @types.InvalidTextureUsage,
      "descriptor.format",
      "a format with a storage capability",
      descriptor.format.name(),
    )
  }
}
