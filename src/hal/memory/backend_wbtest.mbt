///|
test "SlotMap generational handle allocation, reuse, and stale rejection" {
  let backend = Backend::new()
  let img = @types.ExternalImage::new(
    size=@types.Extent3d::new(width=1),
    format=@types.Rgba8unorm,
    data=b"\x00\x00\x00\x00",
  )
  let desc = @types.ExternalTextureDescriptor::new(image=img, label="ext")
  let id1 = @hal.Hal::create_external_texture(backend, desc)
  assert_true(id1.raw() > 0UL)
  assert_true(slot_get(backend.external_textures, id1.raw()) is Some(_))
  @hal.Hal::destroy_external_texture(backend, id1)
  assert_true(slot_get(backend.external_textures, id1.raw()) is None)
  let id2 = @hal.Hal::create_external_texture(backend, desc)
  assert_true(id2.raw() > 0UL)
  assert_true(id2.raw() != id1.raw())
  assert_true(slot_get(backend.external_textures, id2.raw()) is Some(_))
  assert_true(slot_get(backend.external_textures, id1.raw()) is None)
}
