// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(target="native")
extern "C" fn gl_available() -> Int64 = "mwg_gl_available"

///|
#cfg(not(target="native"))
fn gl_available() -> Int64 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn gl_error_copy(dst : FixedArray[Byte], cap : Int32) -> Int64 = "mwg_gl_error_copy"

///|
#cfg(not(target="native"))
fn gl_error_copy(_dst : FixedArray[Byte], _cap : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_context_create() -> Int64 = "mwg_gl_context_create"

///|
#cfg(not(target="native"))
fn gl_context_create() -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_context_destroy(ctx : Int64) = "mwg_gl_context_destroy"

///|
#cfg(not(target="native"))
fn gl_context_destroy(_ctx : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn gl_renderer_copy(
  ctx : Int64,
  dst : FixedArray[Byte],
  cap : Int32,
) -> Int32 = "mwg_gl_renderer_copy"

///|
#cfg(not(target="native"))
fn gl_renderer_copy(
  _ctx : Int64,
  _dst : FixedArray[Byte],
  _cap : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn gl_version_copy(
  ctx : Int64,
  dst : FixedArray[Byte],
  cap : Int32,
) -> Int32 = "mwg_gl_version_copy"

///|
#cfg(not(target="native"))
fn gl_version_copy(
  _ctx : Int64,
  _dst : FixedArray[Byte],
  _cap : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_buffer_create(ctx : Int64, size : Int32) -> Int64 = "mwg_gl_buffer_create"

///|
#cfg(not(target="native"))
fn gl_buffer_create(_ctx : Int64, _size : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_buffer_destroy(ctx : Int64, buf : Int64) = "mwg_gl_buffer_destroy"

///|
#cfg(not(target="native"))
fn gl_buffer_destroy(_ctx : Int64, _buf : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(data)
extern "C" fn gl_buffer_write(
  ctx : Int64,
  buf : Int64,
  offset : Int32,
  data : Bytes,
  size : Int32,
) -> Int32 = "mwg_gl_buffer_write"

///|
#cfg(not(target="native"))
fn gl_buffer_write(
  _ctx : Int64,
  _buf : Int64,
  _offset : Int32,
  _data : Bytes,
  _size : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn gl_buffer_read(
  ctx : Int64,
  buf : Int64,
  offset : Int32,
  size : Int32,
  dst : FixedArray[Byte],
) -> Int32 = "mwg_gl_buffer_read"

///|
#cfg(not(target="native"))
fn gl_buffer_read(
  _ctx : Int64,
  _buf : Int64,
  _offset : Int32,
  _size : Int32,
  _dst : FixedArray[Byte],
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_buffer_copy(
  ctx : Int64,
  src : Int64,
  src_off : Int32,
  dst : Int64,
  dst_off : Int32,
  size : Int32,
) -> Int32 = "mwg_gl_buffer_copy"

///|
#cfg(not(target="native"))
fn gl_buffer_copy(
  _ctx : Int64,
  _src : Int64,
  _src_off : Int32,
  _dst : Int64,
  _dst_off : Int32,
  _size : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_texture_create(
  ctx : Int64,
  width : Int32,
  height : Int32,
) -> Int64 = "mwg_gl_texture_create"

///|
#cfg(not(target="native"))
fn gl_texture_create(_ctx : Int64, _width : Int32, _height : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_texture_destroy(ctx : Int64, tex : Int64) = "mwg_gl_texture_destroy"

///|
#cfg(not(target="native"))
fn gl_texture_destroy(_ctx : Int64, _tex : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(src)
extern "C" fn gl_texture_write(
  ctx : Int64,
  tex : Int64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  src : Bytes,
) -> Int32 = "mwg_gl_texture_write"

///|
#cfg(not(target="native"))
fn gl_texture_write(
  _ctx : Int64,
  _tex : Int64,
  _x : Int32,
  _y : Int32,
  _w : Int32,
  _h : Int32,
  _src : Bytes,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_texture_clear_rgba(
  ctx : Int64,
  tex : Int64,
  r : Float,
  g : Float,
  b : Float,
  a : Float,
) -> Int32 = "mwg_gl_texture_clear_rgba"

///|
#cfg(not(target="native"))
fn gl_texture_clear_rgba(
  _ctx : Int64,
  _tex : Int64,
  _r : Float,
  _g : Float,
  _b : Float,
  _a : Float,
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(dst)
extern "C" fn gl_texture_read(
  ctx : Int64,
  tex : Int64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  dst : FixedArray[Byte],
) -> Int32 = "mwg_gl_texture_read"

///|
#cfg(not(target="native"))
fn gl_texture_read(
  _ctx : Int64,
  _tex : Int64,
  _x : Int32,
  _y : Int32,
  _w : Int32,
  _h : Int32,
  _dst : FixedArray[Byte],
) -> Int32 {
  0
}

///|
#cfg(target="native")
#borrow(src)
extern "C" fn gl_compute_program_create(
  ctx : Int64,
  src : Bytes,
  len : Int32,
) -> Int64 = "mwg_gl_compute_program_create"

///|
#cfg(not(target="native"))
fn gl_compute_program_create(_ctx : Int64, _src : Bytes, _len : Int32) -> Int64 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_program_destroy(ctx : Int64, prog : Int64) = "mwg_gl_program_destroy"

///|
#cfg(not(target="native"))
fn gl_program_destroy(_ctx : Int64, _prog : Int64) -> Unit {

}

///|
#cfg(target="native")
#borrow(bindings, buffers)
extern "C" fn gl_compute_dispatch(
  ctx : Int64,
  prog : Int64,
  bindings : FixedArray[Int32],
  buffers : FixedArray[Int64],
  count : Int32,
  gx : Int32,
  gy : Int32,
  gz : Int32,
) -> Int32 = "mwg_gl_compute_dispatch"

///|
#cfg(not(target="native"))
fn gl_compute_dispatch(
  _ctx : Int64,
  _prog : Int64,
  _bindings : FixedArray[Int32],
  _buffers : FixedArray[Int64],
  _count : Int32,
  _gx : Int32,
  _gy : Int32,
  _gz : Int32,
) -> Int32 {
  0
}

///|
#cfg(target="native")
extern "C" fn gl_finish(ctx : Int64) -> Int32 = "mwg_gl_finish"

///|
#cfg(not(target="native"))
fn gl_finish(_ctx : Int64) -> Int32 {
  0
}

///|
fn last_gl_error() -> String {
  let buf = FixedArray::make(512, b'\x00')
  let len = gl_error_copy(buf, 512).to_int()
  if len <= 0 {
    return ""
  }
  let out = FixedArray::make(len, b'\x00')
  for i in 0..<len {
    out[i] = buf[i]
  }
  @utf8.decode_lossy(Bytes::from_array(out)[:])
}

///|
fn decode_c_buf(buf : FixedArray[Byte], len : Int32) -> String {
  if len <= 0 {
    return ""
  }
  let out = FixedArray::make(len, b'\x00')
  for i in 0..<len {
    out[i] = buf[i]
  }
  @utf8.decode_lossy(Bytes::from_array(out)[:])
}
