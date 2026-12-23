// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "wgpu law invariants" {
  assert_eq(@laws.align_copy_bytes_per_row(0), 0)
  assert_eq(@laws.align_copy_bytes_per_row(1), 256)
  assert_true(@laws.buffer_range_in_bounds(64, 64, 128))
  assert_false(@laws.buffer_range_in_bounds(64, 65, 128))
  assert_true(@laws.bind_group_slot_valid(0, 4))
  assert_false(@laws.bind_group_slot_valid(4, 4))
  assert_eq(@laws.align_uniform_offset(100), 256)
}
