// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "pipeline cache round trips and rejects corruption" {
  let fp : CacheFingerprint = {
    backend: "vulkan",
    vendor_id: 0x1002U,
    device_id: 0x73BFU,
    driver_version: "24.1",
  }
  let cache = PipelineCache::new(fp)
  cache.insert("tri", b"\x01\x02\x03\x04")
  let blob = cache.save_bytes()
  let (restored, ok) = PipelineCache::load_bytes(fp, blob[:])
  assert_true(ok)
  assert_eq(restored.length(), 1)
  assert_eq(restored.get("tri"), Some(b"\x01\x02\x03\x04"))

  let wrong_fp : CacheFingerprint = {
    backend: "metal",
    vendor_id: 0x106BU,
    device_id: 0x0001U,
    driver_version: "15.0",
  }
  let (empty, bad_ok) = PipelineCache::load_bytes(wrong_fp, blob[:])
  assert_false(bad_ok)
  assert_eq(empty.length(), 0)

  let (_, corrupt_ok) = PipelineCache::load_bytes(fp, b"BAD!"[:])
  assert_false(corrupt_ok)

  let bad_magic = blob.to_array()
  bad_magic[0] = b'X'
  let (_, magic_ok) = PipelineCache::load_bytes(
    fp,
    Bytes::from_array(bad_magic)[:],
  )
  assert_false(magic_ok)
}

///|
test "shared buffer handle enforces zero-copy residency lifecycle" {
  let handle = SharedBufferHandle::new(
    buffer=@types.BufferId::from_raw(7UL),
    backing=SharedBacking::DmaBuf(fd=42),
    byte_length=4096L,
    usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_src(),
  )
  assert_true(handle.is_zero_copy())
  assert_true(handle.mark_exported())
  assert_false(handle.mark_exported())
  assert_true(handle.reclaim())
  assert_false(handle.reclaim())
}
