// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Align a copy row byte count up to WebGPU's 256-byte `COPY_BYTES_PER_ROW_ALIGNMENT`.
pub fn align_copy_bytes_per_row(
  raw : Int32,
) -> Int32 where {
  proof_require: raw >= 0 && raw <= 1073741568,
  proof_ensure: r => r >= raw && r < raw + 256 && r % 256 == 0,
} {
  let rem = raw % 256
  if rem == 0 {
    raw
  } else {
    raw + (256 - rem)
  }
}

///|
/// Check whether a buffer slice `[offset, offset + size)` fits within `total` bytes.
pub fn buffer_range_in_bounds(
  offset : Int32,
  size : Int32,
  total : Int32,
) -> Bool where {
  proof_require: total >= 0 && offset >= 0 && size >= 0,
  proof_ensure: ok => !ok || (offset <= total && size <= total - offset),
} {
  offset <= total && size <= total - offset
}

///|
/// Check whether a bind group slot index lies within `[0, max_groups)`.
pub fn bind_group_slot_valid(
  slot : Int32,
  max_groups : Int32,
) -> Bool where {
  proof_require: max_groups > 0,
  proof_ensure: ok => !ok || (slot >= 0 && slot < max_groups),
} {
  slot >= 0 && slot < max_groups
}

///|
/// Align a uniform buffer dynamic offset up to 256 bytes.
pub fn align_uniform_offset(
  offset : Int32,
) -> Int32 where {
  proof_require: offset >= 0 && offset <= 1073741568,
  proof_ensure: r => r >= offset && r < offset + 256 && r % 256 == 0,
} {
  let rem = offset % 256
  if rem == 0 {
    offset
  } else {
    offset + (256 - rem)
  }
}
