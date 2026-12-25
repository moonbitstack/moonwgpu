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

///|
#cfg(target="native")
extern "C" fn mtl_sampler_create(
  device : Int64,
  address_u : Int32,
  address_v : Int32,
  address_w : Int32,
  mag_filter : Int32,
  min_filter : Int32,
  mip_filter : Int32,
  lod_min : Double,
  lod_max : Double,
  max_anisotropy : Int32,
  compare : Int32,
) -> Int64 = "mwg_mtl_sampler_create"

///|
#cfg(not(target="native"))
fn mtl_sampler_create(
  _device : Int64,
  _address_u : Int32,
  _address_v : Int32,
  _address_w : Int32,
  _mag_filter : Int32,
  _min_filter : Int32,
  _mip_filter : Int32,
  _lod_min : Double,
  _lod_max : Double,
  _max_anisotropy : Int32,
  _compare : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_sampler_destroy(sampler : Int64) = "mwg_mtl_sampler_destroy"

///|
#cfg(not(target="native"))
fn mtl_sampler_destroy(_sampler : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(vertex_entry, fragment_entry, stream)
extern "C" fn mtl_render_pipeline_create(
  device : Int64,
  vertex_library : Int64,
  vertex_entry : Bytes,
  vertex_length : UInt64,
  fragment_library : Int64,
  fragment_entry : Bytes,
  fragment_length : UInt64,
  stream : FixedArray[Int32],
  count : Int32,
) -> Int64 = "mwg_mtl_render_pipeline_create"

///|
#cfg(not(target="native"))
fn mtl_render_pipeline_create(
  _device : Int64,
  _vertex_library : Int64,
  _vertex_entry : Bytes,
  _vertex_length : UInt64,
  _fragment_library : Int64,
  _fragment_entry : Bytes,
  _fragment_length : UInt64,
  _stream : FixedArray[Int32],
  _count : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_pipeline_destroy(pipeline : Int64) = "mwg_mtl_render_pipeline_destroy"

///|
#cfg(not(target="native"))
fn mtl_render_pipeline_destroy(_pipeline : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_render_pass_create() -> Int64 = "mwg_mtl_render_pass_create"

///|
#cfg(not(target="native"))
fn mtl_render_pass_create() -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_pass_destroy(pass : Int64) = "mwg_mtl_render_pass_destroy"

///|
#cfg(not(target="native"))
fn mtl_render_pass_destroy(_pass : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_render_pass_set_color(
  pass : Int64,
  index : Int32,
  texture : Int64,
  level : UInt64,
  slice : UInt64,
  load_action : Int32,
  store_action : Int32,
  red : Double,
  green : Double,
  blue : Double,
  alpha : Double,
  resolve : Int64,
  resolve_level : UInt64,
  resolve_slice : UInt64,
) -> Int32 = "mwg_mtl_render_pass_set_color"

///|
#cfg(not(target="native"))
fn mtl_render_pass_set_color(
  _pass : Int64,
  _index : Int32,
  _texture : Int64,
  _level : UInt64,
  _slice : UInt64,
  _load_action : Int32,
  _store_action : Int32,
  _red : Double,
  _green : Double,
  _blue : Double,
  _alpha : Double,
  _resolve : Int64,
  _resolve_level : UInt64,
  _resolve_slice : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_pass_set_depth(
  pass : Int64,
  texture : Int64,
  level : UInt64,
  slice : UInt64,
  has_depth : Int32,
  has_stencil : Int32,
  depth_load : Int32,
  depth_store : Int32,
  depth_clear : Double,
  stencil_load : Int32,
  stencil_store : Int32,
  stencil_clear : Int32,
) -> Int32 = "mwg_mtl_render_pass_set_depth"

///|
#cfg(not(target="native"))
fn mtl_render_pass_set_depth(
  _pass : Int64,
  _texture : Int64,
  _level : UInt64,
  _slice : UInt64,
  _has_depth : Int32,
  _has_stencil : Int32,
  _depth_load : Int32,
  _depth_store : Int32,
  _depth_clear : Double,
  _stencil_load : Int32,
  _stencil_store : Int32,
  _stencil_clear : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_begin(
  queue : Int64,
  pass : Int64,
  width : UInt64,
  height : UInt64,
) -> Int32 = "mwg_mtl_render_begin"

///|
#cfg(not(target="native"))
fn mtl_render_begin(
  _queue : Int64,
  _pass : Int64,
  _width : UInt64,
  _height : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_end(queue : Int64) -> Int32 = "mwg_mtl_render_end"

///|
#cfg(not(target="native"))
fn mtl_render_end(_queue : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_pipeline(queue : Int64, pipeline : Int64) -> Int32 = "mwg_mtl_render_set_pipeline"

///|
#cfg(not(target="native"))
fn mtl_render_set_pipeline(_queue : Int64, _pipeline : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_vertex_buffer(
  queue : Int64,
  buffer : Int64,
  offset : UInt64,
  index : UInt64,
) -> Int32 = "mwg_mtl_render_set_vertex_buffer"

///|
#cfg(not(target="native"))
fn mtl_render_set_vertex_buffer(
  _queue : Int64,
  _buffer : Int64,
  _offset : UInt64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_buffer(
  queue : Int64,
  vertex_stage : Int32,
  buffer : Int64,
  offset : UInt64,
  index : UInt64,
) -> Int32 = "mwg_mtl_render_set_buffer"

///|
#cfg(not(target="native"))
fn mtl_render_set_buffer(
  _queue : Int64,
  _vertex_stage : Int32,
  _buffer : Int64,
  _offset : UInt64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_texture(
  queue : Int64,
  vertex_stage : Int32,
  texture : Int64,
  index : UInt64,
) -> Int32 = "mwg_mtl_render_set_texture"

///|
#cfg(not(target="native"))
fn mtl_render_set_texture(
  _queue : Int64,
  _vertex_stage : Int32,
  _texture : Int64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_sampler(
  queue : Int64,
  vertex_stage : Int32,
  sampler : Int64,
  index : UInt64,
) -> Int32 = "mwg_mtl_render_set_sampler"

///|
#cfg(not(target="native"))
fn mtl_render_set_sampler(
  _queue : Int64,
  _vertex_stage : Int32,
  _sampler : Int64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_viewport(
  queue : Int64,
  x : Double,
  y : Double,
  width : Double,
  height : Double,
  min_depth : Double,
  max_depth : Double,
) -> Int32 = "mwg_mtl_render_set_viewport"

///|
#cfg(not(target="native"))
fn mtl_render_set_viewport(
  _queue : Int64,
  _x : Double,
  _y : Double,
  _width : Double,
  _height : Double,
  _min_depth : Double,
  _max_depth : Double,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_scissor(
  queue : Int64,
  x : UInt64,
  y : UInt64,
  width : UInt64,
  height : UInt64,
) -> Int32 = "mwg_mtl_render_set_scissor"

///|
#cfg(not(target="native"))
fn mtl_render_set_scissor(
  _queue : Int64,
  _x : UInt64,
  _y : UInt64,
  _width : UInt64,
  _height : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_blend_color(
  queue : Int64,
  red : Double,
  green : Double,
  blue : Double,
  alpha : Double,
) -> Int32 = "mwg_mtl_render_set_blend_color"

///|
#cfg(not(target="native"))
fn mtl_render_set_blend_color(
  _queue : Int64,
  _red : Double,
  _green : Double,
  _blue : Double,
  _alpha : Double,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_stencil_reference(
  queue : Int64,
  reference : Int32,
) -> Int32 = "mwg_mtl_render_set_stencil_reference"

///|
#cfg(not(target="native"))
fn mtl_render_set_stencil_reference(
  _queue : Int64,
  _reference : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_depth_bias(
  queue : Int64,
  constant : Double,
  slope_scale : Double,
  clamp : Double,
) -> Int32 = "mwg_mtl_render_set_depth_bias"

///|
#cfg(not(target="native"))
fn mtl_render_set_depth_bias(
  _queue : Int64,
  _constant : Double,
  _slope_scale : Double,
  _clamp : Double,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_draw(
  queue : Int64,
  vertex_count : UInt64,
  instance_count : UInt64,
  first_vertex : UInt64,
  first_instance : UInt64,
) -> Int32 = "mwg_mtl_render_draw"

///|
#cfg(not(target="native"))
fn mtl_render_draw(
  _queue : Int64,
  _vertex_count : UInt64,
  _instance_count : UInt64,
  _first_vertex : UInt64,
  _first_instance : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_draw_indexed(
  queue : Int64,
  index_count : UInt64,
  instance_count : UInt64,
  first_index : UInt64,
  base_vertex : Int32,
  first_instance : UInt64,
  index_buffer : Int64,
  index_type : Int32,
  index_buffer_offset : UInt64,
) -> Int32 = "mwg_mtl_render_draw_indexed"

///|
#cfg(not(target="native"))
fn mtl_render_draw_indexed(
  _queue : Int64,
  _index_count : UInt64,
  _instance_count : UInt64,
  _first_index : UInt64,
  _base_vertex : Int32,
  _first_instance : UInt64,
  _index_buffer : Int64,
  _index_type : Int32,
  _index_buffer_offset : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_draw_indirect(
  queue : Int64,
  buffer : Int64,
  offset : UInt64,
) -> Int32 = "mwg_mtl_render_draw_indirect"

///|
#cfg(not(target="native"))
fn mtl_render_draw_indirect(
  _queue : Int64,
  _buffer : Int64,
  _offset : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_draw_indexed_indirect(
  queue : Int64,
  index_buffer : Int64,
  index_buffer_offset : UInt64,
  index_type : Int32,
  indirect_buffer : Int64,
  indirect_offset : UInt64,
) -> Int32 = "mwg_mtl_render_draw_indexed_indirect"

///|
#cfg(not(target="native"))
fn mtl_render_draw_indexed_indirect(
  _queue : Int64,
  _index_buffer : Int64,
  _index_buffer_offset : UInt64,
  _index_type : Int32,
  _indirect_buffer : Int64,
  _indirect_offset : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_set_texture(
  queue : Int64,
  texture : Int64,
  index : UInt64,
) -> Int32 = "mwg_mtl_compute_set_texture"

///|
#cfg(not(target="native"))
fn mtl_compute_set_texture(
  _queue : Int64,
  _texture : Int64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_set_sampler(
  queue : Int64,
  sampler : Int64,
  index : UInt64,
) -> Int32 = "mwg_mtl_compute_set_sampler"

///|
#cfg(not(target="native"))
fn mtl_compute_set_sampler(
  _queue : Int64,
  _sampler : Int64,
  _index : UInt64,
) -> Int32 {
  0
}

///|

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
#borrow(data)
extern "C" fn mtl_render_set_bytes(
  queue : Int64,
  vertex_stage : Int32,
  data : Bytes,
  length : UInt64,
  index : UInt64,
) -> Int32 = "mwg_mtl_render_set_bytes"

///|
#cfg(not(target="native"))
fn mtl_render_set_bytes(
  _queue : Int64,
  _vertex_stage : Int32,
  _data : Bytes,
  _length : UInt64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(data)
extern "C" fn mtl_compute_set_bytes(
  queue : Int64,
  data : Bytes,
  length : UInt64,
  index : UInt64,
) -> Int32 = "mwg_mtl_compute_set_bytes"

///|
#cfg(not(target="native"))
fn mtl_compute_set_bytes(
  _queue : Int64,
  _data : Bytes,
  _length : UInt64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(destination)
extern "C" fn mtl_texture_read_blit(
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
  destination : FixedArray[Byte],
  row_bytes : UInt64,
  image_bytes : UInt64,
) -> Int32 = "mwg_mtl_texture_read_blit"

///|
#cfg(not(target="native"))
fn mtl_texture_read_blit(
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
  _destination : FixedArray[Byte],
  _row_bytes : UInt64,
  _image_bytes : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(source)
extern "C" fn mtl_texture_write_blit(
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
  source : Bytes,
  row_bytes : UInt64,
  image_bytes : UInt64,
) -> Int32 = "mwg_mtl_texture_write_blit"

///|
#cfg(not(target="native"))
fn mtl_texture_write_blit(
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
  _source : Bytes,
  _row_bytes : UInt64,
  _image_bytes : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_dispatch_indirect(
  queue : Int64,
  buffer : Int64,
  offset : UInt64,
  threads_x : UInt64,
  threads_y : UInt64,
  threads_z : UInt64,
) -> Int32 = "mwg_mtl_compute_dispatch_indirect"

///|
#cfg(not(target="native"))
fn mtl_compute_dispatch_indirect(
  _queue : Int64,
  _buffer : Int64,
  _offset : UInt64,
  _threads_x : UInt64,
  _threads_y : UInt64,
  _threads_z : UInt64,
) -> Int32 {
  0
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
extern "C" fn mtl_query_set_create(
  device : Int64,
  kind : Int32,
  count : UInt64,
) -> Int64 = "mwg_mtl_query_set_create"

///|
#cfg(not(target="native"))
fn mtl_query_set_create(
  _device : Int64,
  _kind : Int32,
  _count : UInt64,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_query_set_destroy(query_set : Int64) = "mwg_mtl_query_set_destroy"

///|
#cfg(not(target="native"))
fn mtl_query_set_destroy(_query_set : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_render_pass_set_occlusion(
  pass : Int64,
  query_set : Int64,
) -> Int32 = "mwg_mtl_render_pass_set_occlusion"

///|
#cfg(not(target="native"))
fn mtl_render_pass_set_occlusion(_pass : Int64, _query_set : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_pass_set_timestamps(
  pass : Int64,
  query_set : Int64,
  begin_index : Int32,
  end_index : Int32,
) -> Int32 = "mwg_mtl_render_pass_set_timestamps"

///|
#cfg(not(target="native"))
fn mtl_render_pass_set_timestamps(
  _pass : Int64,
  _query_set : Int64,
  _begin_index : Int32,
  _end_index : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_set_visibility_mode(
  queue : Int64,
  mode : Int32,
  offset : UInt64,
) -> Int32 = "mwg_mtl_render_set_visibility_mode"

///|
#cfg(not(target="native"))
fn mtl_render_set_visibility_mode(
  _queue : Int64,
  _mode : Int32,
  _offset : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_render_write_timestamp(
  queue : Int64,
  query_set : Int64,
  index : UInt64,
) -> Int32 = "mwg_mtl_render_write_timestamp"

///|
#cfg(not(target="native"))
fn mtl_render_write_timestamp(
  _queue : Int64,
  _query_set : Int64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_begin_with_timestamps(
  queue : Int64,
  query_set : Int64,
  begin_index : Int32,
  end_index : Int32,
) -> Int32 = "mwg_mtl_compute_begin_with_timestamps"

///|
#cfg(not(target="native"))
fn mtl_compute_begin_with_timestamps(
  _queue : Int64,
  _query_set : Int64,
  _begin_index : Int32,
  _end_index : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_compute_write_timestamp(
  queue : Int64,
  query_set : Int64,
  index : UInt64,
) -> Int32 = "mwg_mtl_compute_write_timestamp"

///|
#cfg(not(target="native"))
fn mtl_compute_write_timestamp(
  _queue : Int64,
  _query_set : Int64,
  _index : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_blit_resolve_query_set(
  queue : Int64,
  query_set : Int64,
  first_query : UInt64,
  query_count : UInt64,
  dst_buffer : Int64,
  dst_offset : UInt64,
) -> Int32 = "mwg_mtl_blit_resolve_query_set"

///|
#cfg(not(target="native"))
fn mtl_blit_resolve_query_set(
  _queue : Int64,
  _query_set : Int64,
  _first_query : UInt64,
  _query_count : UInt64,
  _dst_buffer : Int64,
  _dst_offset : UInt64,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_texture_view_create_swizzle(
  texture : Int64,
  pixel_format : UInt64,
  texture_type : UInt64,
  base_mip : UInt64,
  mip_count : UInt64,
  base_slice : UInt64,
  slice_count : UInt64,
  swizzle_r : Int32,
  swizzle_g : Int32,
  swizzle_b : Int32,
  swizzle_a : Int32,
) -> Int64 = "mwg_mtl_texture_view_create_swizzle"

///|
#cfg(not(target="native"))
fn mtl_texture_view_create_swizzle(
  _texture : Int64,
  _pixel_format : UInt64,
  _texture_type : UInt64,
  _base_mip : UInt64,
  _mip_count : UInt64,
  _base_slice : UInt64,
  _slice_count : UInt64,
  _swizzle_r : Int32,
  _swizzle_g : Int32,
  _swizzle_b : Int32,
  _swizzle_a : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_buffer_create_pooled(
  queue : Int64,
  length : UInt64,
  options : UInt64,
) -> Int64 = "mwg_mtl_buffer_create_pooled"

///|
#cfg(not(target="native"))
fn mtl_buffer_create_pooled(
  _queue : Int64,
  _length : UInt64,
  _options : UInt64,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn mtl_buffer_destroy_deferred(queue : Int64, buffer : Int64) = "mwg_mtl_buffer_destroy_deferred"

///|
#cfg(not(target="native"))
fn mtl_buffer_destroy_deferred(_queue : Int64, _buffer : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn mtl_texture_destroy_deferred(queue : Int64, texture : Int64) = "mwg_mtl_texture_destroy_deferred"

///|
#cfg(not(target="native"))
fn mtl_texture_destroy_deferred(_queue : Int64, _texture : Int64) -> Unit {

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
