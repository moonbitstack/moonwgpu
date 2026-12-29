// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
