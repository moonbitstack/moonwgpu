// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn mtl_error_copy(dst : FixedArray[Byte], cap : Int32) -> Int64 = "mwg_mtl_error_copy"

///|
#cfg(not(target="native"))
fn mtl_error_copy(_dst : FixedArray[Byte], _cap : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_device_create() -> Int64 = "mwg_mtl_device_create"

///|
#cfg(not(target="native"))
fn mtl_device_create() -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_device_destroy(device : Int64) = "mwg_mtl_device_destroy"

///|
#cfg(not(target="native"))
fn mtl_device_destroy(_device : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_queue_create(device : Int64) -> Int64 = "mwg_mtl_queue_create"

///|
#cfg(not(target="native"))
fn mtl_queue_create(_device : Int64) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_queue_destroy(queue : Int64) = "mwg_mtl_queue_destroy"

///|
#cfg(not(target="native"))
fn mtl_queue_destroy(_queue : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_command_begin(queue : Int64) -> Int32 = "mwg_mtl_command_begin"

///|
#cfg(not(target="native"))
fn mtl_command_begin(_queue : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_command_end(queue : Int64) -> Int32 = "mwg_mtl_command_end"

///|
#cfg(not(target="native"))
fn mtl_command_end(_queue : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_command_abort(queue : Int64) -> Int32 = "mwg_mtl_command_abort"

///|
#cfg(not(target="native"))
fn mtl_command_abort(_queue : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_queue_wait(queue : Int64) -> Int32 = "mwg_mtl_queue_wait"

///|
#cfg(not(target="native"))
fn mtl_queue_wait(_queue : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn mtl_device_name(
  device : Int64,
  dst : FixedArray[Byte],
  cap : Int32,
) -> Int64 = "mwg_mtl_device_name"

///|
#cfg(not(target="native"))
fn mtl_device_name(
  _device : Int64,
  _dst : FixedArray[Byte],
  _cap : Int32,
) -> Int64 {
  0
}

///|
fn device_name_of(device : Int64) -> String {
  if device == 0L {
    return ""
  }
  let buffer = FixedArray::make(256, b'\x00')
  let length = mtl_device_name(device, buffer, 256).to_int()
  if length <= 0 {
    return ""
  }
  let out = FixedArray::make(length, b'\x00')
  for i in 0..<length {
    out[i] = buffer[i]
  }
  @utf8.decode_lossy(Bytes::from_array(out)[:])
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_create_layer(
  device : Int64,
  width : Int32,
  height : Int32,
  scale : Double,
  max_drawables : Int32,
) -> Int64 = "mwg_mtl_surface_create_layer"

///|
#cfg(not(target="native"))
fn mtl_surface_create_layer(
  _device : Int64,
  _width : Int32,
  _height : Int32,
  _scale : Double,
  _max_drawables : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_adopt_layer(
  device : Int64,
  layer : Int64,
  width : Int32,
  height : Int32,
  scale : Double,
  max_drawables : Int32,
) -> Int64 = "mwg_mtl_surface_adopt_layer"

///|
#cfg(not(target="native"))
fn mtl_surface_adopt_layer(
  _device : Int64,
  _layer : Int64,
  _width : Int32,
  _height : Int32,
  _scale : Double,
  _max_drawables : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
#borrow(title)
extern "C" fn mtl_surface_create_window(
  device : Int64,
  width : Int32,
  height : Int32,
  title : Bytes,
  title_length : UInt64,
  max_drawables : Int32,
) -> Int64 = "mwg_mtl_surface_create_window"

///|
#cfg(not(target="native"))
fn mtl_surface_create_window(
  _device : Int64,
  _width : Int32,
  _height : Int32,
  _title : Bytes,
  _title_length : UInt64,
  _max_drawables : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_configure(
  surface : Int64,
  pixel_format : UInt64,
  framebuffer_only : Int32,
  is_opaque : Int32,
  color_space : Int32,
  width : Int32,
  height : Int32,
  scale : Double,
) -> Int32 = "mwg_mtl_surface_configure"

///|
#cfg(not(target="native"))
fn mtl_surface_configure(
  _surface : Int64,
  _pixel_format : UInt64,
  _framebuffer_only : Int32,
  _is_opaque : Int32,
  _color_space : Int32,
  _width : Int32,
  _height : Int32,
  _scale : Double,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_resize(
  surface : Int64,
  width : Int32,
  height : Int32,
  scale : Double,
) -> Int32 = "mwg_mtl_surface_resize"

///|
#cfg(not(target="native"))
fn mtl_surface_resize(
  _surface : Int64,
  _width : Int32,
  _height : Int32,
  _scale : Double,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(out_state)
extern "C" fn mtl_surface_poll(
  surface : Int64,
  out_state : FixedArray[Int32],
) -> Int32 = "mwg_mtl_surface_poll"

///|
#cfg(not(target="native"))
fn mtl_surface_poll(_surface : Int64, _out_state : FixedArray[Int32]) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_scale(surface : Int64) -> Double = "mwg_mtl_surface_scale"

///|
#cfg(not(target="native"))
fn mtl_surface_scale(_surface : Int64) -> Double {
  1.0
}

///|
#cfg(target="native")
#borrow(out_handles)
extern "C" fn mtl_surface_acquire(
  surface : Int64,
  out_handles : FixedArray[Int64],
) -> Int32 = "mwg_mtl_surface_acquire"

///|
#cfg(not(target="native"))
fn mtl_surface_acquire(
  _surface : Int64,
  _out_handles : FixedArray[Int64],
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_present(queue : Int64, drawable : Int64) -> Int32 = "mwg_mtl_surface_present"

///|
#cfg(not(target="native"))
fn mtl_surface_present(_queue : Int64, _drawable : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_surface_release_drawable(drawable : Int64) = "mwg_mtl_surface_release_drawable"

///|
#cfg(not(target="native"))
fn mtl_surface_release_drawable(_drawable : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_surface_destroy(surface : Int64) = "mwg_mtl_surface_destroy"

///|
#cfg(not(target="native"))
fn mtl_surface_destroy(_surface : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(out_caps)
extern "C" fn mtl_device_caps(
  device : Int64,
  out_caps : FixedArray[Int64],
) -> Int32 = "mwg_mtl_device_caps"

///|
#cfg(not(target="native"))
fn mtl_device_caps(_device : Int64, _out_caps : FixedArray[Int64]) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(out_stats)
extern "C" fn mtl_queue_stats(
  queue : Int64,
  out_stats : FixedArray[Int64],
) -> Int32 = "mwg_mtl_queue_stats"

///|
#cfg(not(target="native"))
fn mtl_queue_stats(_queue : Int64, _out_stats : FixedArray[Int64]) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_probe_metal4(device : Int64) -> Int32 = "mwg_mtl_probe_metal4"

///|
#cfg(not(target="native"))
fn mtl_probe_metal4(_device : Int64) -> Int32 {
  0
}
