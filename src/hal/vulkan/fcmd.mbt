// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(not(target="native"))
fn vk_copy_buffer(
  _device : Int64,
  _source : Int64,
  _source_offset : Int32,
  _destination : Int64,
  _destination_offset : Int32,
  _size : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_fill_buffer(
  device : Int64,
  buffer : Int64,
  offset : Int32,
  size : Int32,
  value : Int32,
) = "mwg_vk_fill_buffer"

///|
#cfg(not(target="native"))
fn vk_fill_buffer(
  _device : Int64,
  _buffer : Int64,
  _offset : Int32,
  _size : Int32,
  _value : Int32,
) -> Unit {

}

///|
#cfg(target="native")
#borrow(color, uint_color)
extern "C" fn vk_clear_texture(
  device : Int64,
  texture : Int64,
  mip : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
  width : Int32,
  height : Int32,
  depth : Int32,
  is_float : Int32,
  color : FixedArray[Double],
  uint_color : FixedArray[Int32],
  depth_value : Double,
  stencil_value : Int32,
  stencil_only : Int32,
) = "mwg_vk_clear_texture"

///|
#cfg(not(target="native"))
fn vk_clear_texture(
  _device : Int64,
  _texture : Int64,
  _mip : Int32,
  _x : Int32,
  _y : Int32,
  _z : Int32,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
  _is_float : Int32,
  _color : FixedArray[Double],
  _uint_color : FixedArray[Int32],
  _depth_value : Double,
  _stencil_value : Int32,
  _stencil_only : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_copy_buffer_to_texture(
  device : Int64,
  buffer : Int64,
  buffer_offset : Int32,
  bytes_per_row : Int32,
  rows_per_image : Int32,
  texture : Int64,
  mip : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
  width : Int32,
  height : Int32,
  depth : Int32,
) = "mwg_vk_copy_buffer_to_texture"

///|
#cfg(not(target="native"))
fn vk_copy_buffer_to_texture(
  _device : Int64,
  _buffer : Int64,
  _buffer_offset : Int32,
  _bytes_per_row : Int32,
  _rows_per_image : Int32,
  _texture : Int64,
  _mip : Int32,
  _x : Int32,
  _y : Int32,
  _z : Int32,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_copy_texture_to_buffer(
  device : Int64,
  texture : Int64,
  mip : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
  width : Int32,
  height : Int32,
  depth : Int32,
  buffer : Int64,
  buffer_offset : Int32,
  bytes_per_row : Int32,
  rows_per_image : Int32,
) = "mwg_vk_copy_texture_to_buffer"

///|
#cfg(not(target="native"))
fn vk_copy_texture_to_buffer(
  _device : Int64,
  _texture : Int64,
  _mip : Int32,
  _x : Int32,
  _y : Int32,
  _z : Int32,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
  _buffer : Int64,
  _buffer_offset : Int32,
  _bytes_per_row : Int32,
  _rows_per_image : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_copy_texture(
  device : Int64,
  source : Int64,
  source_mip : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
  destination : Int64,
  destination_mip : Int32,
  destination_x : Int32,
  destination_y : Int32,
  destination_z : Int32,
  width : Int32,
  height : Int32,
  depth : Int32,
) = "mwg_vk_copy_texture"

///|
#cfg(not(target="native"))
fn vk_copy_texture(
  _device : Int64,
  _source : Int64,
  _source_mip : Int32,
  _x : Int32,
  _y : Int32,
  _z : Int32,
  _destination : Int64,
  _destination_mip : Int32,
  _destination_x : Int32,
  _destination_y : Int32,
  _destination_z : Int32,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
) -> Unit {

}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn vk_texture_read(
  device : Int64,
  texture : Int64,
  mip : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
  width : Int32,
  height : Int32,
  depth : Int32,
  layout : Int32,
  total : Int32,
  dst : FixedArray[Byte],
) -> Int32 = "mwg_vk_texture_read"

///|
#cfg(not(target="native"))
fn vk_texture_read(
  _device : Int64,
  _texture : Int64,
  _mip : Int32,
  _x : Int32,
  _y : Int32,
  _z : Int32,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
  _layout : Int32,
  _total : Int32,
  _dst : FixedArray[Byte],
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(source)
extern "C" fn vk_texture_write(
  device : Int64,
  texture : Int64,
  mip : Int32,
  x : Int32,
  y : Int32,
  z : Int32,
  width : Int32,
  height : Int32,
  depth : Int32,
  layout : Int32,
  total : Int32,
  source : Bytes,
) -> Int32 = "mwg_vk_texture_write"

///|
#cfg(not(target="native"))
fn vk_texture_write(
  _device : Int64,
  _texture : Int64,
  _mip : Int32,
  _x : Int32,
  _y : Int32,
  _z : Int32,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
  _layout : Int32,
  _total : Int32,
  _source : Bytes,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_barrier_memory(device : Int64) = "mwg_vk_barrier_memory"

///|
#cfg(not(target="native"))
fn vk_barrier_memory(_device : Int64) -> Unit {

}
