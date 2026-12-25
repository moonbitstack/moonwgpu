// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
