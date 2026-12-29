// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(target="native")
#borrow(data)
extern "C" fn mtl_buffer_write(
  buffer : Int64,
  offset : UInt64,
  data : Bytes,
  length : UInt64,
) -> Int32 = "mwg_mtl_buffer_write"

///|
#cfg(not(target="native"))
fn mtl_buffer_write(
  _buffer : Int64,
  _offset : UInt64,
  _data : Bytes,
  _length : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn mtl_buffer_read(
  buffer : Int64,
  offset : UInt64,
  dst : FixedArray[Byte],
  length : UInt64,
) -> Int32 = "mwg_mtl_buffer_read"

///|
#cfg(not(target="native"))
fn mtl_buffer_read(
  _buffer : Int64,
  _offset : UInt64,
  _dst : FixedArray[Byte],
  _length : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_copy_buffer(
  queue : Int64,
  source : Int64,
  source_offset : UInt64,
  destination : Int64,
  destination_offset : UInt64,
  length : UInt64,
) -> Int32 = "mwg_mtl_blit_copy_buffer"

///|
#cfg(not(target="native"))
fn mtl_blit_copy_buffer(
  _queue : Int64,
  _source : Int64,
  _source_offset : UInt64,
  _destination : Int64,
  _destination_offset : UInt64,
  _length : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_fill_buffer(
  queue : Int64,
  buffer : Int64,
  offset : UInt64,
  length : UInt64,
  value : Byte,
) -> Int32 = "mwg_mtl_blit_fill_buffer"

///|
#cfg(not(target="native"))
fn mtl_blit_fill_buffer(
  _queue : Int64,
  _buffer : Int64,
  _offset : UInt64,
  _length : UInt64,
  _value : Byte,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_copy_buffer_to_texture(
  queue : Int64,
  buffer : Int64,
  source_offset : UInt64,
  source_bytes_per_row : UInt64,
  source_bytes_per_image : UInt64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
  texture : Int64,
  destination_slice : UInt64,
  destination_level : UInt64,
  origin_x : UInt64,
  origin_y : UInt64,
  origin_z : UInt64,
) -> Int32 = "mwg_mtl_blit_copy_buffer_to_texture"

///|
#cfg(not(target="native"))
fn mtl_blit_copy_buffer_to_texture(
  _queue : Int64,
  _buffer : Int64,
  _source_offset : UInt64,
  _source_bytes_per_row : UInt64,
  _source_bytes_per_image : UInt64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
  _texture : Int64,
  _destination_slice : UInt64,
  _destination_level : UInt64,
  _origin_x : UInt64,
  _origin_y : UInt64,
  _origin_z : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_copy_texture_to_buffer(
  queue : Int64,
  texture : Int64,
  source_slice : UInt64,
  source_level : UInt64,
  origin_x : UInt64,
  origin_y : UInt64,
  origin_z : UInt64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
  buffer : Int64,
  destination_offset : UInt64,
  destination_bytes_per_row : UInt64,
  destination_bytes_per_image : UInt64,
) -> Int32 = "mwg_mtl_blit_copy_texture_to_buffer"

///|
#cfg(not(target="native"))
fn mtl_blit_copy_texture_to_buffer(
  _queue : Int64,
  _texture : Int64,
  _source_slice : UInt64,
  _source_level : UInt64,
  _origin_x : UInt64,
  _origin_y : UInt64,
  _origin_z : UInt64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
  _buffer : Int64,
  _destination_offset : UInt64,
  _destination_bytes_per_row : UInt64,
  _destination_bytes_per_image : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_copy_texture_to_texture(
  queue : Int64,
  source : Int64,
  source_slice : UInt64,
  source_level : UInt64,
  source_x : UInt64,
  source_y : UInt64,
  source_z : UInt64,
  destination : Int64,
  destination_slice : UInt64,
  destination_level : UInt64,
  destination_x : UInt64,
  destination_y : UInt64,
  destination_z : UInt64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
) -> Int32 = "mwg_mtl_blit_copy_texture_to_texture"

///|
#cfg(not(target="native"))
fn mtl_blit_copy_texture_to_texture(
  _queue : Int64,
  _source : Int64,
  _source_slice : UInt64,
  _source_level : UInt64,
  _source_x : UInt64,
  _source_y : UInt64,
  _source_z : UInt64,
  _destination : Int64,
  _destination_slice : UInt64,
  _destination_level : UInt64,
  _destination_x : UInt64,
  _destination_y : UInt64,
  _destination_z : UInt64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_clear_texture(
  queue : Int64,
  texture : Int64,
  mip : UInt64,
  slice : UInt64,
  origin_x : UInt64,
  origin_y : UInt64,
  origin_z : UInt64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
  row_bytes : UInt64,
) -> Int32 = "mwg_mtl_blit_clear_texture"

///|
#cfg(not(target="native"))
fn mtl_blit_clear_texture(
  _queue : Int64,
  _texture : Int64,
  _mip : UInt64,
  _slice : UInt64,
  _origin_x : UInt64,
  _origin_y : UInt64,
  _origin_z : UInt64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
  _row_bytes : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_texture_create(
  device : Int64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
  mip_count : UInt64,
  sample_count : UInt64,
  pixel_format : UInt64,
  texture_type : UInt64,
  usage : UInt64,
  storage_mode : UInt64,
) -> Int64 = "mwg_mtl_texture_create"

///|
#cfg(not(target="native"))
fn mtl_texture_create(
  _device : Int64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
  _mip_count : UInt64,
  _sample_count : UInt64,
  _pixel_format : UInt64,
  _texture_type : UInt64,
  _usage : UInt64,
  _storage_mode : UInt64,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_texture_destroy(texture : Int64) = "mwg_mtl_texture_destroy"

///|
#cfg(not(target="native"))
fn mtl_texture_destroy(_texture : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(source)
extern "C" fn mtl_texture_write(
  texture : Int64,
  mip : UInt64,
  slice : UInt64,
  origin_x : UInt64,
  origin_y : UInt64,
  origin_z : UInt64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
  source : Bytes,
  row_bytes : UInt64,
  image_bytes : UInt64,
) -> Int32 = "mwg_mtl_texture_write"

///|
#cfg(not(target="native"))
fn mtl_texture_write(
  _texture : Int64,
  _mip : UInt64,
  _slice : UInt64,
  _origin_x : UInt64,
  _origin_y : UInt64,
  _origin_z : UInt64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
  _source : Bytes,
  _row_bytes : UInt64,
  _image_bytes : UInt64,
) -> Int32 {
  0
}
