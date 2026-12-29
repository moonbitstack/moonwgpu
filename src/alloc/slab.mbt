// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A suballocated region inside a larger device memory slab.
#derive(Eq, Debug)
pub(all) struct SlabSlice {
  slab_index : Int32
  offset : Int32
  size : Int32
  alignment : Int32
}

///|
/// Free interval within one slab arena, sorted by `offset` for coalescing.
priv struct FreeSpan {
  mut offset : Int32
  mut size : Int32
}

///|
/// A single arena block managed by `SlabAllocator`.
priv struct SlabBlock {
  capacity : Int32
  free : Array[FreeSpan]
  mut used_bytes : Int32
}

///|
/// Align `value` up to a positive power-of-two `alignment`.
fn align_up(value : Int32, alignment : Int32) -> Int32 {
  let align = if alignment <= 1 { 1 } else { alignment }
  let rem = value % align
  if rem == 0 {
    value
  } else {
    value + (align - rem)
  }
}

///|
/// First-fit coalescing slab suballocator over fixed-size arena blocks.
///
/// Reduces driver buffer/memory allocations by carving small aligned regions
/// out of large slabs and merging adjacent spans on `free`.
pub struct SlabAllocator {
  slab_size : Int32
  priv blocks : Array[SlabBlock]
}

///|
/// Create a slab allocator with default `slab_size` bytes per block.
pub fn SlabAllocator::new(slab_size~ : Int32 = 67108864) -> SlabAllocator {
  let size = if slab_size <= 0 { 65536 } else { slab_size }
  { slab_size: size, blocks: [], }
}

///|
/// Number of backing slabs currently allocated.
pub fn SlabAllocator::slab_count(self : SlabAllocator) -> Int32 {
  self.blocks.length()
}

///|
/// Total bytes currently reserved across all slabs.
pub fn SlabAllocator::used_bytes(self : SlabAllocator) -> Int32 {
  let mut total = 0
  for block in self.blocks {
    total = total + block.used_bytes
  }
  total
}

///|
/// Total capacity bytes across all backing slabs.
pub fn SlabAllocator::total_capacity(self : SlabAllocator) -> Int32 {
  let mut total = 0
  for block in self.blocks {
    total = total + block.capacity
  }
  total
}

///|
/// Allocate an aligned region of `size` bytes, opening a new slab if needed.
pub fn SlabAllocator::alloc(
  self : SlabAllocator,
  size~ : Int32,
  alignment~ : Int32 = 256,
) -> SlabSlice? {
  if size <= 0 {
    return None
  }
  let align = if alignment <= 1 { 1 } else { alignment }
  for slab_index, block in self.blocks {
    match try_alloc_in_block(block, slab_index, size, align) {
      Some(slice) => return Some(slice)
      None => ()
    }
  }
  let cap = if size > self.slab_size {
    align_up(size, align)
  } else {
    self.slab_size
  }
  let block : SlabBlock = {
    capacity: cap,
    free: [{ offset: 0, size: cap, }],
    used_bytes: 0,
  }
  let slab_index = self.blocks.length()
  self.blocks.push(block)
  try_alloc_in_block(block, slab_index, size, align)
}

///|
fn try_alloc_in_block(
  block : SlabBlock,
  slab_index : Int32,
  size : Int32,
  align : Int32,
) -> SlabSlice? {
  for i, span in block.free {
    let aligned = align_up(span.offset, align)
    let pad = aligned - span.offset
    if pad <= span.size && size <= span.size - pad {
      let end = aligned + size
      let span_end = span.offset + span.size
      if pad == 0 && end == span_end {
        ignore(block.free.remove(i))
      } else if pad == 0 {
        span.offset = end
        span.size = span_end - end
      } else if end == span_end {
        span.size = pad
      } else {
        span.size = pad
        block.free.insert(i + 1, { offset: end, size: span_end - end, })
      }
      block.used_bytes = block.used_bytes + size
      return Some({ slab_index, offset: aligned, size, alignment: align, })
    }
  }
  None
}

///|
/// Return a previously allocated slice to its slab and coalesce adjacent free spans.
pub fn SlabAllocator::free(self : SlabAllocator, slice : SlabSlice) -> Bool {
  if slice.slab_index < 0 || slice.slab_index >= self.blocks.length() {
    return false
  }
  if slice.size <= 0 || slice.offset < 0 {
    return false
  }
  let block = self.blocks[slice.slab_index]
  if slice.offset > block.capacity || slice.size > block.capacity - slice.offset {
    return false
  }
  let mut insert_at = block.free.length()
  for i, span in block.free {
    if slice.offset < span.offset {
      insert_at = i
      break
    }
  }
  block.free.insert(insert_at, { offset: slice.offset, size: slice.size, })
  block.used_bytes = block.used_bytes - slice.size
  if block.used_bytes < 0 {
    block.used_bytes = 0
  }
  // Coalesce with next span
  if insert_at + 1 < block.free.length() {
    let cur = block.free[insert_at]
    let next = block.free[insert_at + 1]
    if cur.offset + cur.size == next.offset {
      cur.size = cur.size + next.size
      ignore(block.free.remove(insert_at + 1))
    }
  }
  // Coalesce with previous span
  if insert_at > 0 {
    let prev = block.free[insert_at - 1]
    let cur = block.free[insert_at]
    if prev.offset + prev.size == cur.offset {
      prev.size = prev.size + cur.size
      ignore(block.free.remove(insert_at))
    }
  }
  true
}
