// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// One reusable staging chunk managed by `StagingBelt`.
priv struct BeltChunk {
  id : Int32
  capacity : Int32
  mut cursor : Int32
}

///|
/// A reservation carved from a `StagingBelt` chunk for one frame upload.
#derive(Eq, Debug)
pub(all) struct BeltAllocation {
  chunk_id : Int32
  offset : Int32
  size : Int32
}

///|
/// Ring-like staging buffer belt for frequent small uniform/vertex uploads.
///
/// Chunks are carved sequentially while open, moved to `in_flight` on `finish`,
/// and reclaimed in `recall` so steady-state frame rendering creates zero new
/// backing buffers.
pub struct StagingBelt {
  chunk_size : Int32
  alignment : Int32
  priv mut next_chunk_id : Int32
  priv active : Array[BeltChunk]
  priv closed : Array[BeltChunk]
  priv free : Array[BeltChunk]
  priv mut total_created : Int32
}

///|
/// Create a staging belt with the given chunk size and alignment.
pub fn StagingBelt::new(
  chunk_size~ : Int32 = 262144,
  alignment~ : Int32 = 256,
) -> StagingBelt {
  let cap = if chunk_size <= 0 { 65536 } else { chunk_size }
  let align = if alignment <= 1 { 1 } else { alignment }
  {
    chunk_size: cap,
    alignment: align,
    next_chunk_id: 0,
    active: [],
    closed: [],
    free: [],
    total_created: 0,
  }
}

///|
/// Total number of backing chunks ever created by this belt.
pub fn StagingBelt::total_chunks_created(self : StagingBelt) -> Int32 {
  self.total_created
}

///|
/// Number of idle chunks waiting for reuse.
pub fn StagingBelt::free_chunk_count(self : StagingBelt) -> Int32 {
  self.free.length()
}

///|
/// Reserve `size` aligned bytes from an active chunk, recycling a free chunk
/// before allocating a new one.
pub fn StagingBelt::reserve(
  self : StagingBelt,
  size~ : Int32,
) -> BeltAllocation? {
  if size <= 0 {
    return None
  }
  for chunk in self.active {
    let aligned = align_up(chunk.cursor, self.alignment)
    if aligned <= chunk.capacity && size <= chunk.capacity - aligned {
      chunk.cursor = aligned + size
      return Some({ chunk_id: chunk.id, offset: aligned, size, })
    }
  }
  let chunk = match self.pop_reusable(size) {
    Some(reused) => reused
    None => {
      let cap = if size > self.chunk_size {
        align_up(size, self.alignment)
      } else {
        self.chunk_size
      }
      let id = self.next_chunk_id
      self.next_chunk_id = id + 1
      self.total_created = self.total_created + 1
      { id, capacity: cap, cursor: 0, }
    }
  }
  chunk.cursor = size
  self.active.push(chunk)
  Some({ chunk_id: chunk.id, offset: 0, size, })
}

///|
fn StagingBelt::pop_reusable(
  self : StagingBelt,
  min_size : Int32,
) -> BeltChunk? {
  for i, chunk in self.free {
    if chunk.capacity >= min_size {
      ignore(self.free.remove(i))
      chunk.cursor = 0
      return Some(chunk)
    }
  }
  None
}

///|
/// Seal all active chunks for submission; call `recall` once GPU work finishes.
pub fn StagingBelt::finish(self : StagingBelt) -> Unit {
  for chunk in self.active {
    self.closed.push({
      id: chunk.id,
      capacity: chunk.capacity,
      cursor: chunk.cursor,
    })
  }
  self.active.clear()
}

///|
/// Reclaim all sealed chunks back into the free pool for reuse on future frames.
pub fn StagingBelt::recall(self : StagingBelt) -> Int32 {
  let reclaimed = self.closed.length()
  for chunk in self.closed {
    self.free.push({ id: chunk.id, capacity: chunk.capacity, cursor: 0, })
  }
  self.closed.clear()
  reclaimed
}
