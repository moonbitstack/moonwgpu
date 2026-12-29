// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(target="native")
extern "C" fn vk_index_buffer(
  device : Int64,
  buffer : Int64,
  offset : Int32,
  format : Int32,
) = "mwg_vk_index_buffer"

///|
#cfg(not(target="native"))
fn vk_index_buffer(
  _device : Int64,
  _buffer : Int64,
  _offset : Int32,
  _format : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_draw(
  device : Int64,
  vertices : Int32,
  instances : Int32,
  first_vertex : Int32,
  first_instance : Int32,
) = "mwg_vk_draw"

///|
#cfg(not(target="native"))
fn vk_draw(
  _device : Int64,
  _vertices : Int32,
  _instances : Int32,
  _first_vertex : Int32,
  _first_instance : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_draw_indexed(
  device : Int64,
  indices : Int32,
  instances : Int32,
  first_index : Int32,
  base_vertex : Int32,
  first_instance : Int32,
) = "mwg_vk_draw_indexed"

///|
#cfg(not(target="native"))
fn vk_draw_indexed(
  _device : Int64,
  _indices : Int32,
  _instances : Int32,
  _first_index : Int32,
  _base_vertex : Int32,
  _first_instance : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_draw_indirect(
  device : Int64,
  buffer : Int64,
  offset : Int32,
  indexed : Int32,
) = "mwg_vk_draw_indirect"

///|
#cfg(not(target="native"))
fn vk_draw_indirect(
  _device : Int64,
  _buffer : Int64,
  _offset : Int32,
  _indexed : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_dispatch(device : Int64, x : Int32, y : Int32, z : Int32) = "mwg_vk_dispatch"

///|
#cfg(not(target="native"))
fn vk_dispatch(_device : Int64, _x : Int32, _y : Int32, _z : Int32) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_dispatch_indirect(
  device : Int64,
  buffer : Int64,
  offset : Int32,
) = "mwg_vk_dispatch_indirect"

///|
#cfg(not(target="native"))
fn vk_dispatch_indirect(
  _device : Int64,
  _buffer : Int64,
  _offset : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_viewport(
  device : Int64,
  x : Double,
  y : Double,
  width : Double,
  height : Double,
  min_depth : Double,
  max_depth : Double,
) = "mwg_vk_viewport"

///|
#cfg(not(target="native"))
fn vk_viewport(
  _device : Int64,
  _x : Double,
  _y : Double,
  _width : Double,
  _height : Double,
  _min_depth : Double,
  _max_depth : Double,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_scissor(
  device : Int64,
  x : Int32,
  y : Int32,
  width : Int32,
  height : Int32,
) = "mwg_vk_scissor"

///|
#cfg(not(target="native"))
fn vk_scissor(
  _device : Int64,
  _x : Int32,
  _y : Int32,
  _width : Int32,
  _height : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_blend_constants(
  device : Int64,
  r : Double,
  g : Double,
  b : Double,
  a : Double,
) = "mwg_vk_blend_constants"

///|
#cfg(not(target="native"))
fn vk_blend_constants(
  _device : Int64,
  _r : Double,
  _g : Double,
  _b : Double,
  _a : Double,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_stencil_reference(device : Int64, reference : Int32) = "mwg_vk_stencil_reference"

///|
#cfg(not(target="native"))
fn vk_stencil_reference(_device : Int64, _reference : Int32) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_begin_query(device : Int64, queries : Int64, index : Int32) = "mwg_vk_begin_query"

///|
#cfg(not(target="native"))
fn vk_begin_query(_device : Int64, _queries : Int64, _index : Int32) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_end_query(device : Int64, queries : Int64, index : Int32) = "mwg_vk_end_query"

///|
#cfg(not(target="native"))
fn vk_end_query(_device : Int64, _queries : Int64, _index : Int32) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_write_timestamp(
  device : Int64,
  queries : Int64,
  index : Int32,
) = "mwg_vk_write_timestamp"

///|
#cfg(not(target="native"))
fn vk_write_timestamp(
  _device : Int64,
  _queries : Int64,
  _index : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_resolve_queries(
  device : Int64,
  queries : Int64,
  first : Int32,
  count : Int32,
  buffer : Int64,
  offset : Int32,
) = "mwg_vk_resolve_queries"

///|
#cfg(not(target="native"))
fn vk_resolve_queries(
  _device : Int64,
  _queries : Int64,
  _first : Int32,
  _count : Int32,
  _buffer : Int64,
  _offset : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_barrier(
  device : Int64,
  texture : Int64,
  mip : Int32,
  base_layer : Int32,
  layer_count : Int32,
  old_layout : Int32,
  new_layout : Int32,
  from_use : Int32,
  to_use : Int32,
) = "mwg_vk_barrier"

///|
#cfg(not(target="native"))
fn vk_barrier(
  _device : Int64,
  _texture : Int64,
  _mip : Int32,
  _base_layer : Int32,
  _layer_count : Int32,
  _old_layout : Int32,
  _new_layout : Int32,
  _from_use : Int32,
  _to_use : Int32,
) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_copy_buffer(
  device : Int64,
  source : Int64,
  source_offset : Int32,
  destination : Int64,
  destination_offset : Int32,
  size : Int32,
) = "mwg_vk_copy_buffer"
