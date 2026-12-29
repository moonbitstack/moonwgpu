// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "slab allocator coalesces freed spans" {
  let slab = SlabAllocator::new(slab_size=1024)
  let a = slab.alloc(size=256, alignment=256).unwrap()
  let b = slab.alloc(size=256, alignment=256).unwrap()
  assert_eq(a.offset, 0)
  assert_eq(b.offset, 256)
  assert_eq(slab.used_bytes(), 512)
  assert_true(slab.free(a))
  assert_true(slab.free(b))
  assert_eq(slab.used_bytes(), 0)
  let full = slab.alloc(size=1024, alignment=256).unwrap()
  assert_eq(full.slab_index, 0)
  assert_eq(full.offset, 0)
}

///|
test "staging belt reuses chunks across steady frames" {
  let belt = StagingBelt::new(chunk_size=1024, alignment=256)
  for _ in 0..<100 {
    let first = belt.reserve(size=256).unwrap()
    let second = belt.reserve(size=256).unwrap()
    assert_eq(first.offset, 0)
    assert_eq(second.offset, 256)
    belt.finish()
    ignore(belt.recall())
  }
  assert_eq(belt.total_chunks_created(), 1)
  assert_eq(belt.free_chunk_count(), 1)
}

///|
test "transient pool reuses and evicts idle attachments" {
  let pool = TransientPool::new()
  let key = TransientKey::new(
    width=128,
    height=128,
    format=@types.TextureFormat::Rgba8unorm,
    usage=@types.TextureUsages::render_attachment(),
  )
  let h1 = pool.acquire(key)
  assert_true(pool.release(h1))
  let h2 = pool.acquire(key)
  assert_eq(h1, h2)
  assert_true(pool.release(h2))
  for _ in 0..<5 {
    ignore(pool.advance_frame(max_idle_frames=3L))
  }
  assert_eq(pool.entry_count(), 0)
}
