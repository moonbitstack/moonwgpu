// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(not(target="native"))
fn vk_format(_name : Bytes, _length : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_buffer_create(
  device : Int64,
  size : Int32,
  usage : Int32,
  zero : Int32,
) -> Int64 = "mwg_vk_buffer_create"

///|
#cfg(not(target="native"))
fn vk_buffer_create(
  _device : Int64,
  _size : Int32,
  _usage : Int32,
  _zero : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_buffer_destroy(buffer : Int64) = "mwg_vk_buffer_destroy"

///|
#cfg(not(target="native"))
fn vk_buffer_destroy(_buffer : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(source)
extern "C" fn vk_buffer_write(
  buffer : Int64,
  offset : Int32,
  source : Bytes,
  length : Int32,
) -> Int32 = "mwg_vk_buffer_write"

///|
#cfg(not(target="native"))
fn vk_buffer_write(
  _buffer : Int64,
  _offset : Int32,
  _source : Bytes,
  _length : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn vk_buffer_read(
  buffer : Int64,
  offset : Int32,
  dst : FixedArray[Byte],
  length : Int32,
) -> Int32 = "mwg_vk_buffer_read"

///|
#cfg(not(target="native"))
fn vk_buffer_read(
  _buffer : Int64,
  _offset : Int32,
  _dst : FixedArray[Byte],
  _length : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_texture_create(
  device : Int64,
  width : Int32,
  height : Int32,
  depth : Int32,
  layers : Int32,
  mips : Int32,
  samples : Int32,
  dimension : Int32,
  format : Int64,
  usage : Int32,
) -> Int64 = "mwg_vk_texture_create"

///|
#cfg(not(target="native"))
fn vk_texture_create(
  _device : Int64,
  _width : Int32,
  _height : Int32,
  _depth : Int32,
  _layers : Int32,
  _mips : Int32,
  _samples : Int32,
  _dimension : Int32,
  _format : Int64,
  _usage : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_texture_destroy(texture : Int64) = "mwg_vk_texture_destroy"

///|
#cfg(not(target="native"))
fn vk_texture_destroy(_texture : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_view_create(
  device : Int64,
  texture : Int64,
  format : Int64,
  dimension : Int32,
  aspect : Int32,
  base_mip : Int32,
  mip_count : Int32,
  base_layer : Int32,
  layer_count : Int32,
) -> Int64 = "mwg_vk_view_create"

///|
#cfg(not(target="native"))
fn vk_view_create(
  _device : Int64,
  _texture : Int64,
  _format : Int64,
  _dimension : Int32,
  _aspect : Int32,
  _base_mip : Int32,
  _mip_count : Int32,
  _base_layer : Int32,
  _layer_count : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_view_destroy(view : Int64) = "mwg_vk_view_destroy"

///|
#cfg(not(target="native"))
fn vk_view_destroy(_view : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_sampler_create(
  device : Int64,
  mag : Int32,
  min : Int32,
  mip : Int32,
  address_u : Int32,
  address_v : Int32,
  address_w : Int32,
  lod_min : Double,
  lod_max : Double,
  compare_enabled : Int32,
  compare : Int32,
  anisotropy : Double,
) -> Int64 = "mwg_vk_sampler_create"

///|
#cfg(not(target="native"))
fn vk_sampler_create(
  _device : Int64,
  _mag : Int32,
  _min : Int32,
  _mip : Int32,
  _address_u : Int32,
  _address_v : Int32,
  _address_w : Int32,
  _lod_min : Double,
  _lod_max : Double,
  _compare_enabled : Int32,
  _compare : Int32,
  _anisotropy : Double,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_sampler_destroy(sampler : Int64) = "mwg_vk_sampler_destroy"

///|
#cfg(not(target="native"))
fn vk_sampler_destroy(_sampler : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(words)
extern "C" fn vk_shader_create(
  device : Int64,
  words : Bytes,
  length : Int32,
) -> Int64 = "mwg_vk_shader_create"

///|
#cfg(not(target="native"))
fn vk_shader_create(_device : Int64, _words : Bytes, _length : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_shader_destroy(shader : Int64) = "mwg_vk_shader_destroy"

///|
#cfg(not(target="native"))
fn vk_shader_destroy(_shader : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(entries)
extern "C" fn vk_set_layout_create(
  device : Int64,
  entries : FixedArray[Int32],
  count : Int32,
) -> Int64 = "mwg_vk_set_layout_create"

///|
#cfg(not(target="native"))
fn vk_set_layout_create(
  _device : Int64,
  _entries : FixedArray[Int32],
  _count : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_set_layout_destroy(layout : Int64) = "mwg_vk_set_layout_destroy"

///|
#cfg(not(target="native"))
fn vk_set_layout_destroy(_layout : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(layouts)
extern "C" fn vk_pipeline_layout_create(
  device : Int64,
  layouts : FixedArray[Int64],
  count : Int32,
) -> Int64 = "mwg_vk_pipeline_layout_create"

///|
#cfg(not(target="native"))
fn vk_pipeline_layout_create(
  _device : Int64,
  _layouts : FixedArray[Int64],
  _count : Int32,
) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_pipeline_layout_destroy(layout : Int64) = "mwg_vk_pipeline_layout_destroy"

///|
#cfg(not(target="native"))
fn vk_pipeline_layout_destroy(_layout : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_set_create(device : Int64, layout : Int64) -> Int64 = "mwg_vk_set_create"

///|
#cfg(not(target="native"))
fn vk_set_create(_device : Int64, _layout : Int64) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_set_destroy(set : Int64) = "mwg_vk_set_destroy"

///|
#cfg(not(target="native"))
fn vk_set_destroy(_set : Int64) -> Unit {

}

///|
#cfg(target="native")
extern "C" fn vk_set_buffer(
  set : Int64,
  binding : Int32,
  buffer : Int64,
  offset : Int32,
  size : Int32,
  kind : Int32,
) -> Int32 = "mwg_vk_set_buffer"

///|
#cfg(not(target="native"))
fn vk_set_buffer(
  _set : Int64,
  _binding : Int32,
  _buffer : Int64,
  _offset : Int32,
  _size : Int32,
  _kind : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn vk_set_sampler(
  set : Int64,
  binding : Int32,
  sampler : Int64,
) -> Int32 = "mwg_vk_set_sampler"

///|
#cfg(not(target="native"))
fn vk_set_sampler(_set : Int64, _binding : Int32, _sampler : Int64) -> Int32 {
  0
}
