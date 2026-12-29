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
  assert_eq(@laws.align_storage_offset(257), 512)
  assert_eq(@laws.next_slot_epoch(1), 2)
  assert_true(@laws.slot_handle_live(3, 3))
  assert_false(@laws.slot_handle_live(2, 3))
  assert_eq(@laws.subresource_index(2, 1, 4, 3), 6)
  assert_true(@laws.subresources_disjoint(0, 0, 1, 0, 4))
  assert_false(@laws.subresources_disjoint(1, 2, 1, 2, 4))
  assert_true(@laws.ranges_disjoint(0, 16, 16, 16))
  assert_false(@laws.ranges_disjoint(0, 17, 16, 16))
  assert_true(@laws.usage_scope_safe(false, false, true))
  assert_false(@laws.usage_scope_safe(true, false, true))
  assert_true(@laws.usage_scope_safe(true, true, false))
  assert_true(@laws.belt_slice_fits(0, 256, 1024))
  assert_false(@laws.belt_slice_fits(900, 256, 1024))
  assert_eq(@laws.negotiate_limit(512, 256), 256)
  assert_true(@laws.limit_exceeded(512, 256))
  assert_true(@laws.indirect_draw_in_bounds(0, 16, 32))
  assert_false(@laws.indirect_draw_in_bounds(2, 16, 32))
  assert_true(@laws.zero_copy_valid(0))
  assert_false(@laws.zero_copy_valid(4))
}
