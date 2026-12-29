// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Generational slot pool backed by `@moonstl/seq.SlotMap`.
///
/// Each inserted resource receives a `(index, generation)` key so freeing and
/// reusing a slot raises its generation and stale handles can never alias a
/// newly allocated resource.
pub struct SlotPool[T] {
  map : @seq.SlotMap[T]
}

///|
/// Create an empty generational slot pool.
pub fn[T] SlotPool::new(capacity~ : Int32 = 0) -> SlotPool[T] {
  { map: @seq.SlotMap::new(capacity~), }
}

///|
/// Number of currently live entries in the pool.
pub fn[T] SlotPool::length(self : SlotPool[T]) -> Int32 {
  self.map.length()
}

///|
/// Insert a value and return its unique generational handle.
pub fn[T] SlotPool::insert(self : SlotPool[T], value : T) -> @seq.SlotKey[T] {
  self.map.insert(value)
}

///|
/// Look up a live entry; stale handles from earlier generations return `None`.
pub fn[T] SlotPool::get(self : SlotPool[T], key : @seq.SlotKey[T]) -> T? {
  self.map.get(key)
}

///|
/// Remove a live entry by generational handle, invalidating that handle.
pub fn[T] SlotPool::remove(self : SlotPool[T], key : @seq.SlotKey[T]) -> T? {
  self.map.remove(key)
}

///|
/// Whether `key` currently refers to a live slot occupant.
pub fn[T] SlotPool::contains(self : SlotPool[T], key : @seq.SlotKey[T]) -> Bool {
  self.map.contains(key)
}
