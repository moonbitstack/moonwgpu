// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "limits resolve follows Compatibility < WebGpu < Config < Flat" {
  let (compat, _) = Limits::resolve(preset=LimitsPreset::Compatibility)
  assert_eq(compat.max_texture_dimension_2d, 4096)
  let (webgpu, _) = Limits::resolve(preset=LimitsPreset::WebGpu)
  assert_eq(webgpu.max_texture_dimension_2d, 8192)
  let cfg = { ..webgpu, max_bind_groups: 6, max_vertex_buffers: 12, }
  let flat = { ..webgpu, max_bind_groups: 8, }
  let (resolved, prov) = Limits::resolve(
    preset=LimitsPreset::Compatibility,
    config=cfg,
    flat~,
  )
  assert_eq(resolved.max_bind_groups, 8)
  assert_eq(resolved.max_vertex_buffers, 8)
  assert_true(prov.contains("limits.config"))
  assert_true(prov.contains("limits.flat"))
}

///|
test "limits resolve_checked names the first violated limit" {
  let adapter = Limits::webgpu()
  let bad = { ..adapter, max_bind_groups: 16, }
  match Limits::resolve_checked(adapter, config=bad) {
    Err((name, have, want)) => {
      assert_eq(name, "maxBindGroups")
      assert_eq(have, 4)
      assert_eq(want, 16)
    }
    Ok(_) => fail("expected limit violation")
  }
  let ok = { ..adapter, max_bind_groups: 2, }
  assert_true(Limits::resolve_checked(adapter, config=ok) is Ok(_))
}

///|
test "limits clamp_to is monotonic against ceiling" {
  let req = { ..Limits::webgpu(), max_bind_groups: 16, }
  let clamped = req.clamp_to(Limits::webgpu())
  assert_eq(clamped.max_bind_groups, 4)
  assert_true(Limits::webgpu().exceeds(clamped) is None)
}

///|
test "native features support bitset algebra and dependencies" {
  let f = NativeFeatures::of(TextureBindingArray) |
    NativeFeatures::of(MultiDrawIndirectCount)
  assert_true(f.contains(TextureBindingArray))
  assert_true(f.contains(MultiDrawIndirectCount))
  assert_false(f.contains(MultiDrawIndirect))
  assert_eq(MultiDrawIndirectCount.dependencies(), [MultiDrawIndirect])
  assert_eq(PartiallyBoundBindingArray.dependencies(), [TextureBindingArray])
  assert_eq(NativeFeatures::all().names().length(), 4)
}

///|
test "device config resolves preset, config, and flat layers" {
  let cfg = DeviceConfig::new(
    preset=LimitsPreset::WebGpu,
    label="cfg",
    required_features=Features::of(ShaderF16),
    native_features=NativeFeatures::of(MultiDrawIndirect),
  )
  let flat = DeviceConfig::new(label="flat", default_queue_label="main")
  let (resolved, prov) = DeviceConfig::resolve(
    preset=LimitsPreset::Compatibility,
    config=cfg,
    flat~,
  )
  assert_eq(resolved.label, Some("flat"))
  assert_eq(resolved.default_queue_label, Some("main"))
  assert_eq(resolved.required_features, Some(Features::of(ShaderF16)))
  assert_eq(
    resolved.native_features,
    Some(NativeFeatures::of(MultiDrawIndirect)),
  )
  assert_true(prov.contains("device.config"))
  assert_true(prov.contains("device.flat"))
}
