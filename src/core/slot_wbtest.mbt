// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "slot pool prevents ABA stale handle aliasing" {
  let pool : SlotPool[String] = SlotPool::new()
  let k1 = pool.insert("first")
  assert_eq(pool.get(k1), Some("first"))
  assert_eq(pool.remove(k1), Some("first"))
  let k2 = pool.insert("second")
  assert_eq(pool.get(k1), None)
  assert_eq(pool.get(k2), Some("second"))
  assert_false(pool.contains(k1))
  assert_true(pool.contains(k2))
}
