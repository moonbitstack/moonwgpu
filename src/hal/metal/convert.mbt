// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The Metal pixel format for a WebGPU format, or `None` when the format has
/// no direct Metal equivalent yet.
fn mtl_pixel_format(format : @types.TextureFormat) -> UInt64? {
  match format {
    @types.TextureFormat::R8unorm => Some(10UL)
    @types.TextureFormat::R8snorm => Some(12UL)
    @types.TextureFormat::R8uint => Some(13UL)
    @types.TextureFormat::R8sint => Some(14UL)
    @types.TextureFormat::R16unorm => Some(20UL)
    @types.TextureFormat::R16snorm => Some(22UL)
    @types.TextureFormat::R16uint => Some(23UL)
    @types.TextureFormat::R16sint => Some(24UL)
    @types.TextureFormat::R16float => Some(25UL)
    @types.TextureFormat::Rg8unorm => Some(30UL)
    @types.TextureFormat::Rg8snorm => Some(32UL)
    @types.TextureFormat::Rg8uint => Some(33UL)
    @types.TextureFormat::Rg8sint => Some(34UL)
    @types.TextureFormat::R32uint => Some(53UL)
    @types.TextureFormat::R32sint => Some(54UL)
    @types.TextureFormat::R32float => Some(55UL)
    @types.TextureFormat::Rg16unorm => Some(60UL)
    @types.TextureFormat::Rg16snorm => Some(62UL)
    @types.TextureFormat::Rg16uint => Some(63UL)
    @types.TextureFormat::Rg16sint => Some(64UL)
    @types.TextureFormat::Rg16float => Some(65UL)
    @types.TextureFormat::Rgba8unorm => Some(70UL)
    @types.TextureFormat::Rgba8unormSrgb => Some(71UL)
    @types.TextureFormat::Rgba8snorm => Some(72UL)
    @types.TextureFormat::Rgba8uint => Some(73UL)
    @types.TextureFormat::Rgba8sint => Some(74UL)
    @types.TextureFormat::Bgra8unorm => Some(80UL)
    @types.TextureFormat::Bgra8unormSrgb => Some(81UL)
    @types.TextureFormat::Rgb10a2unorm => Some(90UL)
    @types.TextureFormat::Rgb10a2uint => Some(91UL)
    @types.TextureFormat::Rg11b10ufloat => Some(92UL)
    @types.TextureFormat::Rgb9e5ufloat => Some(93UL)
    @types.TextureFormat::Rg32uint => Some(103UL)
    @types.TextureFormat::Rg32sint => Some(104UL)
    @types.TextureFormat::Rg32float => Some(105UL)
    @types.TextureFormat::Rgba16unorm => Some(110UL)
    @types.TextureFormat::Rgba16snorm => Some(112UL)
    @types.TextureFormat::Rgba16uint => Some(113UL)
    @types.TextureFormat::Rgba16sint => Some(114UL)
    @types.TextureFormat::Rgba16float => Some(115UL)
    @types.TextureFormat::Rgba32uint => Some(123UL)
    @types.TextureFormat::Rgba32sint => Some(124UL)
    @types.TextureFormat::Rgba32float => Some(125UL)
    @types.TextureFormat::Depth16unorm => Some(250UL)
    @types.TextureFormat::Depth24plus => Some(252UL)
    @types.TextureFormat::Depth32float => Some(252UL)
    @types.TextureFormat::Stencil8 => Some(253UL)
    @types.TextureFormat::Depth24plusStencil8 => Some(260UL)
    @types.TextureFormat::Depth32floatStencil8 => Some(260UL)
    // BC compressed formats (MTLPixelFormatBC1..BC7)
    @types.TextureFormat::Bc1RgbaUnorm => Some(130UL)
    @types.TextureFormat::Bc1RgbaUnormSrgb => Some(131UL)
    @types.TextureFormat::Bc2RgbaUnorm => Some(132UL)
    @types.TextureFormat::Bc2RgbaUnormSrgb => Some(133UL)
    @types.TextureFormat::Bc3RgbaUnorm => Some(134UL)
    @types.TextureFormat::Bc3RgbaUnormSrgb => Some(135UL)
    @types.TextureFormat::Bc4RUnorm => Some(140UL)
    @types.TextureFormat::Bc4RSnorm => Some(141UL)
    @types.TextureFormat::Bc5RgUnorm => Some(142UL)
    @types.TextureFormat::Bc5RgSnorm => Some(143UL)
    @types.TextureFormat::Bc6hRgbFloat => Some(150UL)
    @types.TextureFormat::Bc6hRgbUfloat => Some(151UL)
    @types.TextureFormat::Bc7RgbaUnorm => Some(152UL)
    @types.TextureFormat::Bc7RgbaUnormSrgb => Some(153UL)
    // EAC / ETC2 compressed formats (MTLPixelFormatEAC/ETC2)
    @types.TextureFormat::EacR11unorm => Some(170UL)
    @types.TextureFormat::EacR11snorm => Some(172UL)
    @types.TextureFormat::EacRg11unorm => Some(174UL)
    @types.TextureFormat::EacRg11snorm => Some(176UL)
    @types.TextureFormat::Etc2Rgba8unorm => Some(178UL)
    @types.TextureFormat::Etc2Rgba8unormSrgb => Some(179UL)
    @types.TextureFormat::Etc2Rgb8unorm => Some(180UL)
    @types.TextureFormat::Etc2Rgb8unormSrgb => Some(181UL)
    @types.TextureFormat::Etc2Rgb8a1unorm => Some(182UL)
    @types.TextureFormat::Etc2Rgb8a1unormSrgb => Some(183UL)
    // ASTC LDR & sRGB compressed formats
    @types.TextureFormat::Astc4x4UnormSrgb => Some(186UL)
    @types.TextureFormat::Astc5x4UnormSrgb => Some(187UL)
    @types.TextureFormat::Astc5x5UnormSrgb => Some(188UL)
    @types.TextureFormat::Astc6x5UnormSrgb => Some(189UL)
    @types.TextureFormat::Astc6x6UnormSrgb => Some(190UL)
    @types.TextureFormat::Astc8x5UnormSrgb => Some(192UL)
    @types.TextureFormat::Astc8x6UnormSrgb => Some(193UL)
    @types.TextureFormat::Astc8x8UnormSrgb => Some(194UL)
    @types.TextureFormat::Astc10x5UnormSrgb => Some(195UL)
    @types.TextureFormat::Astc10x6UnormSrgb => Some(196UL)
    @types.TextureFormat::Astc10x8UnormSrgb => Some(197UL)
    @types.TextureFormat::Astc10x10UnormSrgb => Some(198UL)
    @types.TextureFormat::Astc12x10UnormSrgb => Some(199UL)
    @types.TextureFormat::Astc12x12UnormSrgb => Some(200UL)
    @types.TextureFormat::Astc4x4Unorm => Some(204UL)
    @types.TextureFormat::Astc5x4Unorm => Some(205UL)
    @types.TextureFormat::Astc5x5Unorm => Some(206UL)
    @types.TextureFormat::Astc6x5Unorm => Some(207UL)
    @types.TextureFormat::Astc6x6Unorm => Some(208UL)
    @types.TextureFormat::Astc8x5Unorm => Some(210UL)
    @types.TextureFormat::Astc8x6Unorm => Some(211UL)
    @types.TextureFormat::Astc8x8Unorm => Some(212UL)
    @types.TextureFormat::Astc10x5Unorm => Some(213UL)
    @types.TextureFormat::Astc10x6Unorm => Some(214UL)
    @types.TextureFormat::Astc10x8Unorm => Some(215UL)
    @types.TextureFormat::Astc10x10Unorm => Some(216UL)
    @types.TextureFormat::Astc12x10Unorm => Some(217UL)
    @types.TextureFormat::Astc12x12Unorm => Some(218UL)
  }
}

///|
fn mtl_swizzle_channel(ch : UInt16) -> Int32 {
  match ch {
    '0' => 0
    '1' => 1
    'r' => 2
    'g' => 3
    'b' => 4
    'a' => 5
    _ => 2
  }
}

///|
fn mtl_swizzle_channels(swizzle : String?) -> (Int32, Int32, Int32, Int32) {
  match swizzle {
    Some(s) if s.length() == 4 =>
      (
        mtl_swizzle_channel(s[0]),
        mtl_swizzle_channel(s[1]),
        mtl_swizzle_channel(s[2]),
        mtl_swizzle_channel(s[3]),
      )
    _ => (2, 3, 4, 5)
  }
}

///|
fn mtl_texture_type(descriptor : @types.TextureDescriptor) -> UInt64 {
  match descriptor.dimension {
    @types.TextureDimension::D1 => 0UL
    @types.TextureDimension::D2 =>
      if descriptor.size.depth_or_array_layers > 1 {
        3UL
      } else if descriptor.sample_count > 1 {
        4UL
      } else {
        2UL
      }
    @types.TextureDimension::D3 => 7UL
  }
}

///|
fn mtl_texture_usage(descriptor : @types.TextureDescriptor) -> UInt64 {
  let usage = descriptor.usage
  let mut bits = 0UL
  if usage.contains(@types.TextureUsages::texture_binding()) {
    bits = bits | 0x0001UL
  }
  if usage.contains(@types.TextureUsages::storage_binding()) {
    bits = bits | 0x0002UL
  }
  if usage.contains(@types.TextureUsages::render_attachment()) {
    bits = bits | 0x0004UL
  }
  if !descriptor.view_formats.is_empty() ||
    descriptor.format.info().aspect != @types.FormatAspect::Color {
    bits = bits | 0x0010UL
  }
  bits
}

///|
fn mtl_texture_storage_mode(descriptor : @types.TextureDescriptor) -> UInt64 {
  if descriptor.sample_count > 1 ||
    descriptor.format.info().aspect != @types.FormatAspect::Color {
    2UL // MTLStorageModePrivate
  } else {
    0UL // MTLStorageModeShared
  }
}

///|
fn mtl_view_type(
  dimension : @types.TextureViewDimension,
  sample_count~ : Int32 = 1,
) -> UInt64 {
  if sample_count > 1 && dimension == @types.TextureViewDimension::D2 {
    return 4UL // MTLTextureType2DMultisample
  }
  match dimension {
    @types.TextureViewDimension::D1 => 0UL
    @types.TextureViewDimension::D2 => 2UL
    @types.TextureViewDimension::D2Array => 3UL
    @types.TextureViewDimension::Cube => 5UL
    @types.TextureViewDimension::CubeArray => 6UL
    @types.TextureViewDimension::D3 => 7UL
  }
}

///|
fn mtl_view_pixel_format(
  texture_format : @types.TextureFormat,
  descriptor : @types.TextureViewDescriptor,
) -> UInt64? {
  match descriptor.aspect {
    @types.TextureAspect::StencilOnly =>
      match texture_format {
        @types.TextureFormat::Depth24plusStencil8
        | @types.TextureFormat::Depth32floatStencil8 => Some(261UL) // MTLPixelFormatX32_Stencil8
        @types.TextureFormat::Stencil8 => Some(253UL)
        _ => None
      }
    @types.TextureAspect::DepthOnly =>
      match texture_format {
        @types.TextureFormat::Depth24plusStencil8
        | @types.TextureFormat::Depth32floatStencil8 => Some(260UL)
        _ => mtl_pixel_format(texture_format)
      }
    @types.TextureAspect::All =>
      match descriptor.format {
        Some(format) => mtl_pixel_format(format)
        None => mtl_pixel_format(texture_format)
      }
  }
}

///|
/// The `MTLVertexFormat` for a WebGPU vertex format.
fn mtl_vertex_format(format : @types.VertexFormat) -> UInt64 {
  match format {
    @types.VertexFormat::Uint8 => 45UL
    @types.VertexFormat::Uint8x2 => 1UL
    @types.VertexFormat::Uint8x4 => 3UL
    @types.VertexFormat::Sint8 => 46UL
    @types.VertexFormat::Sint8x2 => 4UL
    @types.VertexFormat::Sint8x4 => 6UL
    @types.VertexFormat::Unorm8 => 47UL
    @types.VertexFormat::Unorm8x2 => 7UL
    @types.VertexFormat::Unorm8x4 => 9UL
    @types.VertexFormat::Snorm8 => 48UL
    @types.VertexFormat::Snorm8x2 => 10UL
    @types.VertexFormat::Snorm8x4 => 12UL
    @types.VertexFormat::Uint16 => 49UL
    @types.VertexFormat::Uint16x2 => 13UL
    @types.VertexFormat::Uint16x4 => 15UL
    @types.VertexFormat::Sint16 => 50UL
    @types.VertexFormat::Sint16x2 => 16UL
    @types.VertexFormat::Sint16x4 => 18UL
    @types.VertexFormat::Unorm16 => 51UL
    @types.VertexFormat::Unorm16x2 => 19UL
    @types.VertexFormat::Unorm16x4 => 21UL
    @types.VertexFormat::Snorm16 => 52UL
    @types.VertexFormat::Snorm16x2 => 22UL
    @types.VertexFormat::Snorm16x4 => 24UL
    @types.VertexFormat::Float16 => 53UL
    @types.VertexFormat::Float16x2 => 25UL
    @types.VertexFormat::Float16x4 => 27UL
    @types.VertexFormat::Float32 => 28UL
    @types.VertexFormat::Float32x2 => 29UL
    @types.VertexFormat::Float32x3 => 30UL
    @types.VertexFormat::Float32x4 => 31UL
    @types.VertexFormat::Uint32 => 36UL
    @types.VertexFormat::Uint32x2 => 37UL
    @types.VertexFormat::Uint32x3 => 38UL
    @types.VertexFormat::Uint32x4 => 39UL
    @types.VertexFormat::Sint32 => 32UL
    @types.VertexFormat::Sint32x2 => 33UL
    @types.VertexFormat::Sint32x3 => 34UL
    @types.VertexFormat::Sint32x4 => 35UL
    @types.VertexFormat::Unorm1010102 => 41UL
    @types.VertexFormat::Unorm8x4Bgra => 42UL
    @types.VertexFormat::Snorm1010102 => 40UL
  }
}

///|
fn mtl_address_mode(mode : @types.AddressMode) -> Int32 {
  match mode {
    @types.AddressMode::ClampToEdge => 0
    @types.AddressMode::Repeat => 2
    @types.AddressMode::MirrorRepeat => 3
  }
}

///|
fn mtl_filter_mode(mode : @types.FilterMode) -> Int32 {
  match mode {
    @types.FilterMode::Nearest => 0
    @types.FilterMode::Linear => 1
  }
}

///|
fn mtl_mip_filter(mode : @types.FilterMode) -> Int32 {
  match mode {
    @types.FilterMode::Nearest => 1
    @types.FilterMode::Linear => 2
  }
}

///|
fn mtl_compare_function(compare : @types.CompareFunction) -> Int32 {
  match compare {
    @types.CompareFunction::Never => 0
    @types.CompareFunction::Less => 1
    @types.CompareFunction::Equal => 2
    @types.CompareFunction::LessEqual => 3
    @types.CompareFunction::Greater => 4
    @types.CompareFunction::NotEqual => 5
    @types.CompareFunction::GreaterEqual => 6
    @types.CompareFunction::Always => 7
  }
}

///|
fn mtl_blend_factor(factor : @types.BlendFactor) -> Int32 {
  match factor {
    @types.BlendFactor::Zero => 0
    @types.BlendFactor::One => 1
    @types.BlendFactor::Src => 2
    @types.BlendFactor::OneMinusSrc => 3
    @types.BlendFactor::SrcAlpha => 4
    @types.BlendFactor::OneMinusSrcAlpha => 5
    @types.BlendFactor::Dst => 6
    @types.BlendFactor::OneMinusDst => 7
    @types.BlendFactor::DstAlpha => 8
    @types.BlendFactor::OneMinusDstAlpha => 9
    @types.BlendFactor::SrcAlphaSaturated => 10
    @types.BlendFactor::Constant => 11
    @types.BlendFactor::OneMinusConstant => 12
    @types.BlendFactor::Src1 => 15
    @types.BlendFactor::OneMinusSrc1 => 16
    @types.BlendFactor::Src1Alpha => 17
    @types.BlendFactor::OneMinusSrc1Alpha => 18
  }
}

///|
fn mtl_blend_operation(operation : @types.BlendOperation) -> Int32 {
  match operation {
    @types.BlendOperation::Add => 0
    @types.BlendOperation::Subtract => 1
    @types.BlendOperation::ReverseSubtract => 2
    @types.BlendOperation::Min => 3
    @types.BlendOperation::Max => 4
  }
}

///|
/// Metal's write-mask bits run from alpha down to red, the reverse of
/// WebGPU's red-first layout.
fn mtl_write_mask(mask : @types.ColorWrites) -> Int32 {
  let bits = mask.bits()
  let mut out = 0
  if (bits & 1U) != 0U {
    out = out | 0x8
  }
  if (bits & 2U) != 0U {
    out = out | 0x4
  }
  if (bits & 4U) != 0U {
    out = out | 0x2
  }
  if (bits & 8U) != 0U {
    out = out | 0x1
  }
  out
}

///|
fn mtl_stencil_operation(operation : @types.StencilOperation) -> Int32 {
  match operation {
    @types.StencilOperation::Keep => 0
    @types.StencilOperation::Zero => 1
    @types.StencilOperation::Replace => 2
    @types.StencilOperation::IncrementClamp => 3
    @types.StencilOperation::DecrementClamp => 4
    @types.StencilOperation::Invert => 5
    @types.StencilOperation::IncrementWrap => 6
    @types.StencilOperation::DecrementWrap => 7
  }
}

///|
fn mtl_primitive_topology(topology : @types.PrimitiveTopology) -> Int32 {
  match topology {
    @types.PrimitiveTopology::PointList => 0
    @types.PrimitiveTopology::LineList => 1
    @types.PrimitiveTopology::LineStrip => 2
    @types.PrimitiveTopology::TriangleList => 3
    @types.PrimitiveTopology::TriangleStrip => 4
  }
}

///|
fn mtl_front_face(face : @types.FrontFace) -> Int32 {
  match face {
    @types.FrontFace::Ccw => 1
    @types.FrontFace::Cw => 0
  }
}

///|
fn mtl_cull_mode(mode : @types.CullMode) -> Int32 {
  match mode {
    @types.CullMode::None => 0
    @types.CullMode::Front => 1
    @types.CullMode::Back => 2
  }
}

///|
fn mtl_index_type(format : @types.IndexFormat) -> Int32 {
  match format {
    @types.IndexFormat::Uint16 => 0
    @types.IndexFormat::Uint32 => 1
  }
}
