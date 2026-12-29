// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
