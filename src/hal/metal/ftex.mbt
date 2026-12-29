// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
