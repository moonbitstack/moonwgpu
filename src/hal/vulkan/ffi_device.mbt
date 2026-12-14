// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The seam to `stub.c`.
///
/// One declaration per entry point, and on the targets without a C compiler a
/// stand-in that reports nothing: a shader the backend cannot reach refuses
/// with `Unsupported` instead of pretending a handle exists. Handles are
/// `Int64` the whole way through, so no foreign type crosses the boundary.
#cfg(target="native")
extern "C" fn vk_available() -> Int64 = "mwg_vk_available"

///|
#cfg(not(target="native"))
fn vk_available() -> Int64 {
  0
}

///|
/// Copy the last error message into `dst` and return its length.
#cfg(target="native")
#borrow(dst)
extern "C" fn vk_error_copy(dst : FixedArray[Byte], capacity : Int32) -> Int64 = "mwg_vk_error_copy"

///|
#cfg(not(target="native"))
fn vk_error_copy(_dst : FixedArray[Byte], _capacity : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_instance_create() -> Int64 = "mwg_vk_instance_create"

///|
#cfg(not(target="native"))
fn vk_instance_create() -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_instance_destroy(instance : Int64) = "mwg_vk_instance_destroy"

///|
#cfg(not(target="native"))
fn vk_instance_destroy(_instance : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_device_count(instance : Int64) -> Int32 = "mwg_vk_device_count"

///|
#cfg(not(target="native"))
fn vk_device_count(_instance : Int64) -> Int32 {
  0
}

///|
/// Fill 512 bytes: the device name, then four 64-bit numbers.
#cfg(target="native")
#borrow(dst)
extern "C" fn vk_physical_info(
  instance : Int64,
  index : Int32,
  dst : FixedArray[Byte],
) -> Int64 = "mwg_vk_physical_info"

///|
#cfg(not(target="native"))
fn vk_physical_info(
  _instance : Int64,
  _index : Int32,
  _dst : FixedArray[Byte],
) -> Int64 {
  0
}

///|
#cfg(target="native")
#borrow(report)
extern "C" fn vk_device_create(
  instance : Int64,
  index : Int32,
  report : FixedArray[Int64],
) -> Int64 = "mwg_vk_device_create"

///|
#cfg(not(target="native"))
fn vk_device_create(
  _instance : Int64,
  _index : Int32,
  _report : FixedArray[Int64],
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_device_destroy(device : Int64) = "mwg_vk_device_destroy"

///|
#cfg(not(target="native"))
fn vk_device_destroy(_device : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_device_wait(device : Int64) -> Int64 = "mwg_vk_device_wait"

///|
#cfg(not(target="native"))
fn vk_device_wait(_device : Int64) -> Int64 {
  0
}

///|
/// A Vulkan `VkFormat` from a name, or zero when the name is unknown.
#cfg(target="native")
#borrow(name)
extern "C" fn vk_format(name : Bytes, length : Int32) -> Int64 = "mwg_vk_format"

///|
/// The message the seam last recorded, or `""`.
fn last_error() -> String {
  let buffer = FixedArray::make(512, b'\x00')
  let length = vk_error_copy(buffer, 512).to_int()
  if length <= 0 {
    return ""
  }
  let bytes = FixedArray::make(length, b'\x00')
  for i in 0..<length {
    bytes[i] = buffer[i]
  }
  @utf8.decode_lossy(Bytes::from_array(bytes)[:])
}
