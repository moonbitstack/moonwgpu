// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "metal pixel format table classifies every WebGPU texture format" {
  let all = @types.TextureFormat::all()
  let mut mapped = 0
  for format in all {
    match mtl_pixel_format(format) {
      Some(value) => {
        assert_true(value > 0UL)
        mapped = mapped + 1
      }
      None => ()
    }
  }
  // Every WebGPU texture format (uncompressed, depth-stencil, BC, ETC2, ASTC) is mapped.
  assert_eq(mapped, all.length())
  assert_eq(mtl_pixel_format(@types.TextureFormat::Rgba8unorm), Some(70UL))
  assert_eq(mtl_pixel_format(@types.TextureFormat::Bgra8unorm), Some(80UL))
  assert_eq(mtl_pixel_format(@types.TextureFormat::Bc1RgbaUnorm), Some(130UL))
  assert_eq(mtl_pixel_format(@types.TextureFormat::Bc7RgbaUnorm), Some(152UL))
  assert_eq(mtl_pixel_format(@types.TextureFormat::Etc2Rgb8unorm), Some(180UL))
  assert_eq(mtl_pixel_format(@types.TextureFormat::Astc4x4Unorm), Some(204UL))
  assert_eq(mtl_pixel_format(@types.TextureFormat::Depth32float), Some(252UL))
  assert_eq(
    mtl_pixel_format(@types.TextureFormat::Depth32floatStencil8),
    Some(260UL),
  )
  assert_eq(mtl_swizzle_channels(Some("bgra")), (4, 3, 2, 5))
  assert_eq(mtl_swizzle_channels(Some("01rg")), (0, 1, 2, 3))
}

///|
test "metal vertex format table covers every WebGPU vertex format" {
  let formats = @types.VertexFormat::all()
  assert_true(formats.length() > 0)
  for format in formats {
    let raw = mtl_vertex_format(format)
    assert_true(raw > 0UL)
  }
  assert_eq(mtl_vertex_format(@types.VertexFormat::Float32x2), 29UL)
  assert_eq(mtl_vertex_format(@types.VertexFormat::Float32x4), 31UL)
  assert_eq(mtl_vertex_format(@types.VertexFormat::Unorm8x4Bgra), 42UL)
  assert_eq(mtl_vertex_format(@types.VertexFormat::Uint8), 45UL)
  assert_eq(mtl_vertex_format(@types.VertexFormat::Float16), 53UL)
}

///|
test "metal colour write mask flips WebGPU RGBA bits to Metal ABGR bits" {
  assert_eq(mtl_write_mask(@types.ColorWrites::red()), 0x8)
  assert_eq(mtl_write_mask(@types.ColorWrites::green()), 0x4)
  assert_eq(mtl_write_mask(@types.ColorWrites::blue()), 0x2)
  assert_eq(mtl_write_mask(@types.ColorWrites::alpha()), 0x1)
  assert_eq(mtl_write_mask(@types.ColorWrites::all()), 0xf)
}

///|
test "metal binding plan packs multiple groups and orders dynamic offsets" {
  let bgl0 = @types.BindGroupLayoutDescriptor::new(entries=[
    @types.BindGroupLayoutEntry::new(
      binding=3,
      visibility=@types.ShaderStages::fragment(),
      kind=@types.BindingLayout::Buffer(
        @types.BufferBindingLayout::new(
          kind=@types.BufferBindingType::Uniform,
          has_dynamic_offset=true,
        ),
      ),
    ),
    @types.BindGroupLayoutEntry::new(
      binding=1,
      visibility=@types.ShaderStages::vertex(),
      kind=@types.BindingLayout::Buffer(
        @types.BufferBindingLayout::new(
          kind=@types.BufferBindingType::Uniform,
          has_dynamic_offset=true,
        ),
      ),
    ),
    @types.BindGroupLayoutEntry::new(
      binding=2,
      visibility=@types.ShaderStages::fragment(),
      kind=@types.BindingLayout::Texture(@types.TextureBindingLayout::new()),
    ),
  ])
  let bgl1 = @types.BindGroupLayoutDescriptor::new(entries=[
    @types.BindGroupLayoutEntry::new(
      binding=0,
      visibility=@types.ShaderStages::fragment(),
      kind=@types.BindingLayout::Sampler(@types.SamplerBindingLayout::new()),
    ),
    @types.BindGroupLayoutEntry::new(
      binding=5,
      visibility=@types.ShaderStages::compute(),
      kind=@types.BindingLayout::Buffer(
        @types.BufferBindingLayout::new(kind=@types.BufferBindingType::Storage),
      ),
    ),
  ])
  let bgls : Map[UInt64, @types.BindGroupLayoutDescriptor] = Map([])
  bgls[10UL] = bgl0
  bgls[11UL] = bgl1
  let layout = @types.PipelineLayoutDescriptor::new(bind_group_layouts=[
    @types.BindGroupLayoutId::from_raw(10UL),
    @types.BindGroupLayoutId::from_raw(11UL),
  ])
  let plan = build_binding_plan(layout, bgls)
  assert_eq(plan.buffer_slots.get(binding_key(0, 1)), Some(0))
  assert_eq(plan.buffer_slots.get(binding_key(0, 3)), Some(1))
  assert_eq(plan.buffer_slots.get(binding_key(1, 5)), Some(2))
  assert_eq(plan.texture_slots.get(binding_key(0, 2)), Some(0))
  assert_eq(plan.sampler_slots.get(binding_key(1, 0)), Some(0))
  assert_eq(plan.dynamic_bindings.get(0), Some([1, 3]))
  assert_eq(plan.dynamic_bindings.get(1), None)
}
