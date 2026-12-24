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
    @types.TextureFormat::Depth32float => Some(252UL)
    @types.TextureFormat::Stencil8 => Some(253UL)
    @types.TextureFormat::Depth24plusStencil8 => Some(260UL)
    @types.TextureFormat::Depth32floatStencil8 => Some(260UL)
    _ => None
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
fn mtl_texture_usage(usage : @types.TextureUsages) -> UInt64 {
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
  bits
}

///|
fn mtl_view_type(dimension : @types.TextureViewDimension) -> UInt64 {
  match dimension {
    @types.TextureViewDimension::D1 => 0UL
    @types.TextureViewDimension::D2 => 2UL
    @types.TextureViewDimension::D2Array => 3UL
    @types.TextureViewDimension::Cube => 5UL
    @types.TextureViewDimension::CubeArray => 6UL
    @types.TextureViewDimension::D3 => 7UL
  }
}
