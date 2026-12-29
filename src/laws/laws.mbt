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

///|
/// Align a storage buffer dynamic offset up to 256 bytes.
pub fn align_storage_offset(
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

///|
/// Advance a generational slot epoch strictly without aliasing the previous epoch.
pub fn next_slot_epoch(
  epoch : Int32,
) -> Int32 where {
  proof_require: epoch >= 0 && epoch < 2147483646,
  proof_ensure: next => next > epoch && next != epoch,
} {
  epoch + 1
}

///|
/// Check whether a generational handle matches the live slot epoch.
pub fn slot_handle_live(
  handle_epoch : Int32,
  slot_epoch : Int32,
) -> Bool where {
  proof_require: handle_epoch >= 0 && slot_epoch >= 0,
  proof_ensure: ok => ok == (handle_epoch == slot_epoch),
} {
  handle_epoch == slot_epoch
}

///|
/// Flatten a subresource coordinate `(mip, layer)` for a texture with `mip_count` levels.
pub fn subresource_index(
  mip : Int32,
  layer : Int32,
  mip_count : Int32,
  layer_count : Int32,
) -> Int32 where {
  proof_require: mip_count > 0 &&
  layer_count > 0 &&
  mip_count <= 32 &&
  layer_count <= 4096 &&
  mip >= 0 &&
  mip < mip_count &&
  layer >= 0 &&
  layer < layer_count,
  proof_ensure: idx => idx >= 0 && idx < mip_count * layer_count,
} {
  layer * mip_count + mip
}

///|
/// Verify two distinct `(mip, layer)` subresources flatten to distinct indices.
pub fn subresources_disjoint(
  mip_a : Int32,
  layer_a : Int32,
  mip_b : Int32,
  layer_b : Int32,
  mip_count : Int32,
) -> Bool where {
  proof_require: mip_count > 0 &&
  mip_count <= 32 &&
  mip_a >= 0 &&
  mip_a < mip_count &&
  mip_b >= 0 &&
  mip_b < mip_count &&
  layer_a >= 0 &&
  layer_a <= 4096 &&
  layer_b >= 0 &&
  layer_b <= 4096,
  proof_ensure: ok => {
    ok == (layer_a * mip_count + mip_a != layer_b * mip_count + mip_b)
  },
} {
  layer_a != layer_b || mip_a != mip_b
}

///|
/// Verify two half-open ranges `[start_a, start_a + len_a)` and `[start_b, start_b + len_b)` do not overlap.
pub fn ranges_disjoint(
  start_a : Int32,
  len_a : Int32,
  start_b : Int32,
  len_b : Int32,
) -> Bool where {
  proof_require: start_a >= 0 &&
  len_a > 0 &&
  start_b >= 0 &&
  len_b > 0 &&
  start_a <= 1073741824 - len_a &&
  start_b <= 1073741824 - len_b,
  proof_ensure: ok => {
    ok == (start_a + len_a <= start_b || start_b + len_b <= start_a)
  },
} {
  start_a + len_a <= start_b || start_b + len_b <= start_a
}

///|
/// Check whether two pass usages are race-free (either both read-only or on disjoint subresources).
pub fn usage_scope_safe(
  prev_writes : Bool,
  next_writes : Bool,
  same_subresource : Bool,
) -> Bool where {
  proof_ensure: ok => ok == !(same_subresource && (prev_writes || next_writes)),
} {
  !same_subresource || (!prev_writes && !next_writes)
}

///|
/// Check whether a staging belt allocation at `cursor` stays within chunk `capacity`.
pub fn belt_slice_fits(
  cursor : Int32,
  size : Int32,
  capacity : Int32,
) -> Bool where {
  proof_require: capacity >= 0 && cursor >= 0 && size >= 0,
  proof_ensure: ok => !ok || (cursor <= capacity && size <= capacity - cursor),
} {
  cursor <= capacity && size <= capacity - cursor
}

///|
/// Negotiate a device limit monotonically: never exceeds the adapter ceiling.
pub fn negotiate_limit(
  requested : Int32,
  adapter_max : Int32,
) -> Int32 where {
  proof_require: requested >= 0 && adapter_max >= 0,
  proof_ensure: r => r >= 0 && r <= adapter_max && r <= requested,
} {
  if requested <= adapter_max {
    requested
  } else {
    adapter_max
  }
}

///|
/// Check whether a requested limit exceeds the adapter ceiling.
pub fn limit_exceeded(
  requested : Int32,
  adapter_max : Int32,
) -> Bool where {
  proof_require: requested >= 0 && adapter_max >= 0,
  proof_ensure: ex => ex == (requested > adapter_max),
} {
  requested > adapter_max
}

///|
/// Verify a 16-byte-aligned indirect draw argument buffer offset stays within bounds.
pub fn indirect_draw_in_bounds(
  offset : Int32,
  args_size : Int32,
  buffer_len : Int32,
) -> Bool where {
  proof_require: buffer_len >= 0 && offset >= 0 && args_size >= 16,
  proof_ensure: ok => {
    !ok ||
    (
      offset % 4 == 0 &&
      offset <= buffer_len &&
      args_size <= buffer_len - offset
    )
  },
} {
  offset % 4 == 0 && offset <= buffer_len && args_size <= buffer_len - offset
}

///|
/// Verify zero-copy interop reports zero host copy bytes.
pub fn zero_copy_valid(
  host_copy_bytes : Int32,
) -> Bool where {
  proof_require: host_copy_bytes >= 0,
  proof_ensure: ok => !ok || host_copy_bytes == 0,
} {
  host_copy_bytes == 0
}
