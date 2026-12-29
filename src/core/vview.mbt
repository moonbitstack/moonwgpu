// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The rules a `GPUTextureViewDescriptor` must satisfy against the texture it
/// views. https://www.w3.org/TR/webgpu/#dom-gputexture-createview "device
/// timeline initialization steps".
pub fn validate_texture_view_descriptor(
  texture : @types.TextureDescriptor,
  view : @types.TextureViewDescriptor,
  features : @types.Features,
) -> Unit raise Refused {
  let info = texture.format.info()
  match view.aspect {
    @types.TextureAspect::DepthOnly =>
      require(
        info.aspect == @types.FormatAspect::DepthOnly ||
        info.aspect == @types.FormatAspect::DepthStencil,
        @types.InvalidSubresource,
        "descriptor.aspect",
        "a format with a depth aspect",
        texture.format.name(),
      )
    @types.TextureAspect::StencilOnly =>
      require(
        info.aspect == @types.FormatAspect::StencilOnly ||
        info.aspect == @types.FormatAspect::DepthStencil,
        @types.InvalidSubresource,
        "descriptor.aspect",
        "a format with a stencil aspect",
        texture.format.name(),
      )
    @types.TextureAspect::All => ()
  }
  let aspect_format = resolve_aspect_format(texture.format, view.aspect)
  let format = match view.format {
    Some(format) => format
    None => aspect_format
  }
  match view.aspect {
    @types.TextureAspect::All => {
      let compatible = format == texture.format ||
        texture.view_formats.contains(format)
      require(
        compatible,
        @types.InvalidTextureViewDescriptor,
        "descriptor.format",
        "the texture format or one of its view formats",
        format.name(),
      )
    }
    _ =>
      require(
        format == aspect_format,
        @types.InvalidTextureViewDescriptor,
        "descriptor.format",
        aspect_format.name(),
        format.name(),
      )
  }
  let dimension = match view.dimension {
    Some(dimension) => dimension
    None =>
      match texture.dimension {
        @types.TextureDimension::D1 => @types.TextureViewDimension::D1
        @types.TextureDimension::D3 => @types.TextureViewDimension::D3
        @types.TextureDimension::D2 =>
          if texture.size.depth_or_array_layers == 1 {
            @types.TextureViewDimension::D2
          } else {
            @types.TextureViewDimension::D2Array
          }
      }
  }
  let layers_of_texture = array_layer_count_of_texture(texture)
  let layer_count = match view.array_layer_count {
    Some(count) => count
    None =>
      match dimension {
        @types.TextureViewDimension::D1
        | @types.TextureViewDimension::D2
        | @types.TextureViewDimension::D3 => 1
        @types.TextureViewDimension::Cube => 6
        @types.TextureViewDimension::D2Array
        | @types.TextureViewDimension::CubeArray =>
          layers_of_texture - view.base_array_layer
      }
  }
  // The base of the range has to exist before the range can be measured.
  require_int(
    view.base_mip_level >= 0 && view.base_mip_level < texture.mip_level_count,
    @types.InvalidSubresource,
    "descriptor.baseMipLevel",
    texture.mip_level_count - 1,
    view.base_mip_level,
  )
  require_int(
    view.base_array_layer >= 0 && view.base_array_layer < layers_of_texture,
    @types.InvalidSubresource,
    "descriptor.baseArrayLayer",
    layers_of_texture - 1,
    view.base_array_layer,
  )
  let mip_count = match view.mip_level_count {
    Some(count) => count
    None => texture.mip_level_count - view.base_mip_level
  }
  require_int(
    mip_count > 0,
    @types.InvalidTextureViewDescriptor,
    "descriptor.mipLevelCount",
    1,
    mip_count,
  )
  require_int(
    view.base_mip_level + mip_count <= texture.mip_level_count,
    @types.InvalidSubresource,
    "descriptor.baseMipLevel + descriptor.mipLevelCount",
    texture.mip_level_count,
    view.base_mip_level + mip_count,
  )
  require_int(
    layer_count > 0,
    @types.InvalidTextureViewDescriptor,
    "descriptor.arrayLayerCount",
    1,
    layer_count,
  )
  require_int(
    view.base_array_layer + layer_count <= layers_of_texture,
    @types.InvalidSubresource,
    "descriptor.baseArrayLayer + descriptor.arrayLayerCount",
    layers_of_texture,
    view.base_array_layer + layer_count,
  )
  if texture.sample_count > 1 {
    require(
      dimension == @types.TextureViewDimension::D2,
      @types.InvalidTextureViewDescriptor,
      "descriptor.dimension",
      "2d for a multisampled texture",
      "another dimension",
    )
  }
  match dimension {
    @types.TextureViewDimension::D1 => {
      require(
        texture.dimension == @types.TextureDimension::D1,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
        "1d over a 1d texture",
        "over another texture",
      )
      require_same(
        1,
        layer_count,
        @types.InvalidTextureViewDescriptor,
        "descriptor.arrayLayerCount",
      )
    }
    @types.TextureViewDimension::D2 => {
      require(
        texture.dimension == @types.TextureDimension::D2,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
        "2d over a 2d texture",
        "over another texture",
      )
      require_same(
        1,
        layer_count,
        @types.InvalidTextureViewDescriptor,
        "descriptor.arrayLayerCount",
      )
    }
    @types.TextureViewDimension::D2Array =>
      require(
        texture.dimension == @types.TextureDimension::D2,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
        "2d-array over a 2d texture",
        "over another texture",
      )
    @types.TextureViewDimension::Cube => {
      require(
        texture.dimension == @types.TextureDimension::D2,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
        "cube over a 2d texture",
        "over another texture",
      )
      require_same(
        6,
        layer_count,
        @types.InvalidTextureViewDescriptor,
        "descriptor.arrayLayerCount",
      )
      require_same(
        texture.size.height,
        texture.size.width,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
      )
    }
    @types.TextureViewDimension::CubeArray => {
      require(
        texture.dimension == @types.TextureDimension::D2,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
        "cube-array over a 2d texture",
        "over another texture",
      )
      require(
        features.contains(@types.CoreFeaturesAndLimits),
        @types.MissingFeature,
        "descriptor.dimension",
        "core-features-and-limits",
        "feature disabled",
      )
      require_same(
        0,
        layer_count % 6,
        @types.InvalidSubresource,
        "descriptor.arrayLayerCount",
      )
      require_same(
        texture.size.height,
        texture.size.width,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
      )
    }
    @types.TextureViewDimension::D3 => {
      require(
        texture.dimension == @types.TextureDimension::D3,
        @types.InvalidTextureViewDescriptor,
        "descriptor.dimension",
        "3d over a 3d texture",
        "over another texture",
      )
      require_same(
        1,
        layer_count,
        @types.InvalidTextureViewDescriptor,
        "descriptor.arrayLayerCount",
      )
    }
  }
  match view.usage {
    Some(usage) =>
      require(
        texture.usage.contains(usage),
        @types.InvalidTextureViewDescriptor,
        "descriptor.usage",
        "a subset of the texture's usages",
        "a wider set",
      )
    None => ()
  }
  match view.swizzle {
    Some(swizzle) => {
      require(
        features.contains(@types.TextureComponentSwizzle),
        @types.MissingFeature,
        "descriptor.swizzle",
        "texture-component-swizzle",
        "feature disabled",
      )
      require_int(
        swizzle.length() == 4,
        @types.InvalidTextureViewDescriptor,
        "descriptor.swizzle",
        4,
        swizzle.length(),
      )
      for i in 0..<4 {
        let ch = swizzle[i]
        let ok = ch == 'r' ||
          ch == 'g' ||
          ch == 'b' ||
          ch == 'a' ||
          ch == '0' ||
          ch == '1'
        require(
          ok,
          @types.InvalidTextureViewDescriptor,
          "descriptor.swizzle",
          "characters from r, g, b, a, 0, 1",
          swizzle,
        )
      }
    }
    None => ()
  }
}

///|
/// The format of one aspect of a texture format: a single-aspect view of a
/// depth-stencil format has the aspect's own format.
pub fn resolve_aspect_format(
  format : @types.TextureFormat,
  aspect : @types.TextureAspect,
) -> @types.TextureFormat {
  match aspect {
    @types.TextureAspect::All => format
    @types.TextureAspect::StencilOnly => @types.TextureFormat::Stencil8
    @types.TextureAspect::DepthOnly =>
      match format {
        @types.TextureFormat::Depth32floatStencil8 =>
          @types.TextureFormat::Depth32float
        _ => format
      }
  }
}

///|
/// A 1d or 3d texture has one array layer; a 2d texture has one per element of
/// `depthOrArrayLayers`.
pub fn array_layer_count_of_texture(
  texture : @types.TextureDescriptor,
) -> Int32 {
  match texture.dimension {
    @types.TextureDimension::D1 | @types.TextureDimension::D3 => 1
    @types.TextureDimension::D2 => texture.size.depth_or_array_layers
  }
}

///|
/// The rules a `GPUSamplerDescriptor` must satisfy.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-createsampler
pub fn validate_sampler_descriptor(
  descriptor : @types.SamplerDescriptor,
) -> Unit raise Refused {
  require(
    descriptor.lod_min_clamp >= 0.0,
    @types.InvalidSamplerDescriptor,
    "descriptor.lodMinClamp",
    "at least 0",
    descriptor.lod_min_clamp.to_string(),
  )
  require(
    descriptor.lod_max_clamp >= descriptor.lod_min_clamp,
    @types.InvalidSamplerDescriptor,
    "descriptor.lodMaxClamp",
    "at least descriptor.lodMinClamp",
    descriptor.lod_max_clamp.to_string(),
  )
  require_int(
    descriptor.max_anisotropy >= 1,
    @types.InvalidSamplerDescriptor,
    "descriptor.maxAnisotropy",
    1,
    descriptor.max_anisotropy,
  )
  if descriptor.max_anisotropy > 1 {
    require(
      descriptor.mag_filter == @types.FilterMode::Linear &&
      descriptor.min_filter == @types.FilterMode::Linear &&
      descriptor.mipmap_filter == @types.FilterMode::Linear,
      @types.InvalidSamplerDescriptor,
      "descriptor.maxAnisotropy",
      "linear filters when above 1",
      "a nearest filter",
    )
  }
}
