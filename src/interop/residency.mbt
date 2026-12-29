// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Native/browser backing transport for a zero-copy shared GPU buffer.
#derive(Eq, Debug)
pub(all) enum SharedBacking {
  DmaBuf(fd~ : Int32)
  Win32Nt(handle~ : UInt64)
  IoSurface(id~ : UInt32)
  MetalBuffer(id~ : UInt64)
  WebGpuBuffer(id~ : UInt64)
  MemoryArena(id~ : UInt64)
}

///|
/// Descriptor for exporting/importing a GPU buffer across WebGPU, WebNN, or
/// tensor runtimes without copying through host memory.
#derive(Eq, Debug)
pub(all) struct SharedBufferHandle {
  buffer : @types.BufferId
  backing : SharedBacking
  byte_length : Int64
  byte_offset : Int64
  usage_bits : UInt32
  host_copy_bytes : Int64
  mut exported : Bool
}

///|
/// Create a zero-copy shared residency handle (`host_copy_bytes == 0`).
pub fn SharedBufferHandle::new(
  buffer~ : @types.BufferId,
  backing~ : SharedBacking,
  byte_length~ : Int64,
  byte_offset~ : Int64 = 0L,
  usage~ : @types.BufferUsages,
) -> SharedBufferHandle {
  {
    buffer,
    backing,
    byte_length,
    byte_offset,
    usage_bits: usage.bits(),
    host_copy_bytes: 0L,
    exported: false,
  }
}

///|
/// Verify the handle stays zero-copy and spans a non-negative byte region.
pub fn SharedBufferHandle::is_zero_copy(self : SharedBufferHandle) -> Bool {
  self.host_copy_bytes == 0L && self.byte_length >= 0L && self.byte_offset >= 0L
}

///|
/// Mark ownership exported to a peer accelerator (e.g. WebNN `MLTensor`).
pub fn SharedBufferHandle::mark_exported(self : SharedBufferHandle) -> Bool {
  if self.exported {
    return false
  }
  self.exported = true
  true
}

///|
/// Reclaim ownership back from a peer accelerator.
pub fn SharedBufferHandle::reclaim(self : SharedBufferHandle) -> Bool {
  if !self.exported {
    return false
  }
  self.exported = false
  true
}
