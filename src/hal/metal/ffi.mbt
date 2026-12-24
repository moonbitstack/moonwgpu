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
extern "C" fn mtl_buffer_create(
  device : Int64,
  length : UInt64,
  options : UInt64,
) -> Int64 = "mwg_mtl_buffer_create"

///|
#cfg(not(target="native"))
fn mtl_buffer_create(
  _device : Int64,
  _length : UInt64,
  _options : UInt64,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_buffer_destroy(buffer : Int64) = "mwg_mtl_buffer_destroy"

///|
#cfg(not(target="native"))
fn mtl_buffer_destroy(_buffer : Int64) -> Unit {

}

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
extern "C" fn mtl_command_begin(queue : Int64) -> Int32 = "mwg_mtl_command_begin"

///|
#cfg(not(target="native"))
fn mtl_command_begin(_queue : Int64) -> Int32 {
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
#borrow(source)
extern "C" fn mtl_library_create(
  device : Int64,
  source : Bytes,
  length : UInt64,
) -> Int64 = "mwg_mtl_library_create"

///|
#cfg(not(target="native"))
fn mtl_library_create(
  _device : Int64,
  _source : Bytes,
  _length : UInt64,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_library_destroy(library : Int64) = "mwg_mtl_library_destroy"

///|
#cfg(not(target="native"))
fn mtl_library_destroy(_library : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(entry)
extern "C" fn mtl_compute_pipeline_create(
  device : Int64,
  library : Int64,
  entry : Bytes,
  length : UInt64,
) -> Int64 = "mwg_mtl_compute_pipeline_create"

///|
#cfg(not(target="native"))
fn mtl_compute_pipeline_create(
  _device : Int64,
  _library : Int64,
  _entry : Bytes,
  _length : UInt64,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_pipeline_destroy(pipeline : Int64) = "mwg_mtl_compute_pipeline_destroy"

///|
#cfg(not(target="native"))
fn mtl_compute_pipeline_destroy(_pipeline : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_compute_begin(queue : Int64) -> Int32 = "mwg_mtl_compute_begin"

///|
#cfg(not(target="native"))
fn mtl_compute_begin(_queue : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_set_pipeline(
  queue : Int64,
  pipeline : Int64,
) -> Int32 = "mwg_mtl_compute_set_pipeline"

///|
#cfg(not(target="native"))
fn mtl_compute_set_pipeline(_queue : Int64, _pipeline : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_set_buffer(
  queue : Int64,
  buffer : Int64,
  offset : UInt64,
  index : UInt64,
) -> Int32 = "mwg_mtl_compute_set_buffer"

///|
#cfg(not(target="native"))
fn mtl_compute_set_buffer(
  _queue : Int64,
  _buffer : Int64,
  _offset : UInt64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_dispatch(
  queue : Int64,
  groups_x : UInt64,
  groups_y : UInt64,
  groups_z : UInt64,
  threads_x : UInt64,
  threads_y : UInt64,
  threads_z : UInt64,
) -> Int32 = "mwg_mtl_compute_dispatch"

///|
#cfg(not(target="native"))
fn mtl_compute_dispatch(
  _queue : Int64,
  _groups_x : UInt64,
  _groups_y : UInt64,
  _groups_z : UInt64,
  _threads_x : UInt64,
  _threads_y : UInt64,
  _threads_z : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_end(queue : Int64) -> Int32 = "mwg_mtl_compute_end"

///|
#cfg(not(target="native"))
fn mtl_compute_end(_queue : Int64) -> Int32 {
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
extern "C" fn mtl_clear_texture_render(
  queue : Int64,
  texture : Int64,
  red : Double,
  green : Double,
  blue : Double,
  alpha : Double,
  mip : UInt64,
  slice : UInt64,
) -> Int32 = "mwg_mtl_clear_texture_render"

///|
#cfg(not(target="native"))
fn mtl_clear_texture_render(
  _queue : Int64,
  _texture : Int64,
  _red : Double,
  _green : Double,
  _blue : Double,
  _alpha : Double,
  _mip : UInt64,
  _slice : UInt64,
) -> Int32 {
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
extern "C" fn mtl_texture_view_create(
  texture : Int64,
  pixel_format : UInt64,
  texture_type : UInt64,
  base_mip : UInt64,
  mip_count : UInt64,
  base_slice : UInt64,
  slice_count : UInt64,
) -> Int64 = "mwg_mtl_texture_view_create"

///|
#cfg(not(target="native"))
fn mtl_texture_view_create(
  _texture : Int64,
  _pixel_format : UInt64,
  _texture_type : UInt64,
  _base_mip : UInt64,
  _mip_count : UInt64,
  _base_slice : UInt64,
  _slice_count : UInt64,
) -> Int64 {
  0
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

///|
#cfg(target="native")
#borrow(destination)
extern "C" fn mtl_texture_read(
  texture : Int64,
  mip : UInt64,
  slice : UInt64,
  origin_x : UInt64,
  origin_y : UInt64,
  origin_z : UInt64,
  width : UInt64,
  height : UInt64,
  depth : UInt64,
  destination : FixedArray[Byte],
  row_bytes : UInt64,
  image_bytes : UInt64,
) -> Int32 = "mwg_mtl_texture_read"

///|
#cfg(not(target="native"))
fn mtl_texture_read(
  _texture : Int64,
  _mip : UInt64,
  _slice : UInt64,
  _origin_x : UInt64,
  _origin_y : UInt64,
  _origin_z : UInt64,
  _width : UInt64,
  _height : UInt64,
  _depth : UInt64,
  _destination : FixedArray[Byte],
  _row_bytes : UInt64,
  _image_bytes : UInt64,
) -> Int32 {
  0
}

///|
fn last_mtl_error() -> String {
  let buffer = FixedArray::make(512, b'\x00')
  let length = mtl_error_copy(buffer, 512).to_int()
  if length <= 0 {
    return ""
  }
  let out = FixedArray::make(length, b'\x00')
  for i in 0..<length {
    out[i] = buffer[i]
  }
  @utf8.decode_lossy(Bytes::from_array(out)[:])
}
