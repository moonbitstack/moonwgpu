// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
