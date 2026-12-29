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
