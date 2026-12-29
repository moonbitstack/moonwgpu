// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(target="native")
extern "C" fn vk_set_texture(
  set : Int64,
  binding : Int32,
  view : Int64,
  kind : Int32,
) -> Int32 = "mwg_vk_set_texture"

///|
#cfg(not(target="native"))
fn vk_set_texture(
  _set : Int64,
  _binding : Int32,
  _view : Int64,
  _kind : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(vertex_entry, fragment_entry, stream)
extern "C" fn vk_render_pipeline_create(
  device : Int64,
  layout : Int64,
  vertex : Int64,
  vertex_entry : Bytes,
  vertex_length : Int32,
  fragment : Int64,
  fragment_entry : Bytes,
  fragment_length : Int32,
  stream : FixedArray[Int32],
  count : Int32,
  bias_constant : Int32,
  bias_slope : Double,
  bias_clamp : Double,
) -> Int64 = "mwg_vk_render_pipeline_create"

///|
#cfg(not(target="native"))
fn vk_render_pipeline_create(
  _device : Int64,
  _layout : Int64,
  _vertex : Int64,
  _vertex_entry : Bytes,
  _vertex_length : Int32,
  _fragment : Int64,
  _fragment_entry : Bytes,
  _fragment_length : Int32,
  _stream : FixedArray[Int32],
  _count : Int32,
  _bias_constant : Int32,
  _bias_slope : Double,
  _bias_clamp : Double,
) -> Int64 {
  0
}

///|
#cfg(target="native")
#borrow(entry)
extern "C" fn vk_compute_pipeline_create(
  device : Int64,
  layout : Int64,
  compute : Int64,
  entry : Bytes,
  length : Int32,
) -> Int64 = "mwg_vk_compute_pipeline_create"

///|
#cfg(not(target="native"))
fn vk_compute_pipeline_create(
  _device : Int64,
  _layout : Int64,
  _compute : Int64,
  _entry : Bytes,
  _length : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_pipeline_destroy(pipeline : Int64) = "mwg_vk_pipeline_destroy"

///|
#cfg(not(target="native"))
fn vk_pipeline_destroy(_pipeline : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_queries_create(
  device : Int64,
  kind : Int32,
  count : Int32,
) -> Int64 = "mwg_vk_queries_create"

///|
#cfg(not(target="native"))
fn vk_queries_create(_device : Int64, _kind : Int32, _count : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_queries_destroy(queries : Int64) = "mwg_vk_queries_destroy"

///|
#cfg(not(target="native"))
fn vk_queries_destroy(_queries : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_record_begin(device : Int64) -> Int32 = "mwg_vk_record_begin"

///|
#cfg(not(target="native"))
fn vk_record_begin(_device : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_record_submit(device : Int64) -> Int32 = "mwg_vk_record_submit"

///|
#cfg(not(target="native"))
fn vk_record_submit(_device : Int64) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_record_abandon(device : Int64) = "mwg_vk_record_abandon"

///|
#cfg(not(target="native"))
fn vk_record_abandon(_device : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(views, formats, loads, stores, clears)
extern "C" fn vk_begin_render(
  device : Int64,
  width : Int32,
  height : Int32,
  colors : Int32,
  views : FixedArray[Int64],
  formats : FixedArray[Int64],
  loads : FixedArray[Int32],
  stores : FixedArray[Int32],
  clears : FixedArray[Double],
  depth_view : Int64,
  depth_format : Int64,
  depth_load : Int32,
  depth_store : Int32,
  depth_clear : Double,
  stencil_clear : Int32,
  depth_read_only : Int32,
) -> Int32 = "mwg_vk_begin_render"

///|
#cfg(not(target="native"))
fn vk_begin_render(
  _device : Int64,
  _width : Int32,
  _height : Int32,
  _colors : Int32,
  _views : FixedArray[Int64],
  _formats : FixedArray[Int64],
  _loads : FixedArray[Int32],
  _stores : FixedArray[Int32],
  _clears : FixedArray[Double],
  _depth_view : Int64,
  _depth_format : Int64,
  _depth_load : Int32,
  _depth_store : Int32,
  _depth_clear : Double,
  _stencil_clear : Int32,
  _depth_read_only : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_end_render(device : Int64) = "mwg_vk_end_render"

///|
#cfg(not(target="native"))
fn vk_end_render(_device : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_begin_compute(device : Int64) = "mwg_vk_begin_compute"

///|
#cfg(not(target="native"))
fn vk_begin_compute(_device : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_end_compute(device : Int64) = "mwg_vk_end_compute"

///|
#cfg(not(target="native"))
fn vk_end_compute(_device : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_bind_pipeline(device : Int64, pipeline : Int64) = "mwg_vk_bind_pipeline"

///|
#cfg(not(target="native"))
fn vk_bind_pipeline(_device : Int64, _pipeline : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(offsets)
extern "C" fn vk_bind_set(
  device : Int64,
  index : Int32,
  set : Int64,
  offsets : FixedArray[Int32],
  count : Int32,
  compute : Int32,
) = "mwg_vk_bind_set"

///|
#cfg(not(target="native"))
fn vk_bind_set(
  _device : Int64,
  _index : Int32,
  _set : Int64,
  _offsets : FixedArray[Int32],
  _count : Int32,
  _compute : Int32,
) -> Unit {

}

///|
#cfg(target="native")
#borrow(data)
extern "C" fn vk_push_constants(
  device : Int64,
  offset : Int32,
  data : Bytes,
  length : Int32,
  compute : Int32,
) = "mwg_vk_push_constants"

///|
#cfg(not(target="native"))
fn vk_push_constants(
  _device : Int64,
  _offset : Int32,
  _data : Bytes,
  _length : Int32,
  _compute : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_vertex_buffer(
  device : Int64,
  slot : Int32,
  buffer : Int64,
  offset : Int32,
) = "mwg_vk_vertex_buffer"

///|
#cfg(not(target="native"))
fn vk_vertex_buffer(
  _device : Int64,
  _slot : Int32,
  _buffer : Int64,
  _offset : Int32,
) -> Unit {

}
