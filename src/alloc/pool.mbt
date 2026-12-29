// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Key describing a transient render/compute attachment slot.
#derive(Eq, Debug)
pub(all) struct TransientKey {
  width : Int32
  height : Int32
  sample_count : Int32
  format : @types.TextureFormat
  usage_bits : UInt32
}

///|
/// Build a transient attachment key from dimensions, sample count, format, and usage.
pub fn TransientKey::new(
  width~ : Int32,
  height~ : Int32,
  sample_count~ : Int32 = 1,
  format~ : @types.TextureFormat,
  usage~ : @types.TextureUsages,
) -> TransientKey {
  { width, height, sample_count, format, usage_bits: usage.bits(), }
}

///|
/// Cached attachment entry inside `TransientPool`.
priv struct PoolEntry {
  key : TransientKey
  handle : UInt64
  mut last_frame : Int64
  mut in_use : Bool
}

///|
/// Frame-scoped cache for reusable transient render targets and depth buffers.
struct TransientPool {
  entries : Array[PoolEntry]
  mut next_handle : UInt64
  mut frame : Int64
}

///|
/// Create an empty transient attachment pool.
pub fn TransientPool::new() -> TransientPool {
  { entries: [], next_handle: 1UL, frame: 0L, }
}

///|
/// Total number of tracked transient handles (in-use plus idle).
pub fn TransientPool::entry_count(self : TransientPool) -> Int32 {
  self.entries.length()
}

///|
/// Acquire a handle matching `key`, reusing an idle entry when available.
pub fn TransientPool::acquire(
  self : TransientPool,
  key : TransientKey,
) -> UInt64 {
  for entry in self.entries {
    if !entry.in_use && entry.key == key {
      entry.in_use = true
      entry.last_frame = self.frame
      return entry.handle
    }
  }
  let handle = self.next_handle
  self.next_handle = handle + 1UL
  self.entries.push({ key, handle, last_frame: self.frame, in_use: true, })
  handle
}

///|
/// Mark a handle idle so subsequent frames can reuse it without reallocating.
pub fn TransientPool::release(self : TransientPool, handle : UInt64) -> Bool {
  for entry in self.entries {
    if entry.handle == handle && entry.in_use {
      entry.in_use = false
      entry.last_frame = self.frame
      return true
    }
  }
  false
}

///|
/// Advance the pool clock and evict idle entries older than `max_idle_frames`.
pub fn TransientPool::advance_frame(
  self : TransientPool,
  max_idle_frames~ : Int64 = 4L,
) -> Int32 {
  self.frame = self.frame + 1L
  let mut evicted = 0
  let mut i = self.entries.length() - 1
  while i >= 0 {
    let entry = self.entries[i]
    if !entry.in_use && self.frame - entry.last_frame > max_idle_frames {
      ignore(self.entries.remove(i))
      evicted = evicted + 1
    }
    i = i - 1
  }
  evicted
}
