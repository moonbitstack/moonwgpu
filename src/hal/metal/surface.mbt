// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A Metal presentation surface backed by a `CAMetalLayer`.
///
/// The layer can be created headless (`create_layer_surface`), hosted inside a
/// native macOS/iOS window (`create_window_surface`), or adopted from an
/// existing AppKit/UIKit host (`adopt_metal_layer`).
pub struct MetalSurface {
  backend : Backend
  mut handle : Int64
  name : String
  mut width : Int32
  mut height : Int32
  mut scale : Double
  mut configured : Bool
  mut configured_pixel_width : Int32
  mut configured_pixel_height : Int32
  mut visible : Bool
  mut open : Bool
  maximum_drawable_count : Int32
  mut current_texture_id : UInt64
  mut current_drawable : Int64
  mut current_suboptimal : Bool
}

///|
fn clamp_drawable_count(count : Int32) -> Int32 {
  if count == 2 {
    2
  } else {
    3
  }
}

///|
fn surface_pixel_dim(logical : Int32, scale : Double) -> Int32 {
  if logical <= 0 {
    return 0
  }
  let scaled = (logical.to_double() * scale + 0.5).to_int()
  if scaled < 0 {
    0
  } else {
    scaled
  }
}

///|
/// Create a standalone headless `CAMetalLayer` surface attached to this Metal
/// device. Works without an AppKit/UIKit window loop.
pub fn Backend::create_layer_surface(
  self : Backend,
  width~ : Int32,
  height~ : Int32,
  scale~ : Double = 1.0,
  maximum_drawable_count~ : Int32 = 3,
  label~ : String = "metal layer",
) -> MetalSurface raise @hal.HalError {
  self.require_available()
  let count = clamp_drawable_count(maximum_drawable_count)
  let actual_scale = if scale <= 0.0 { 1.0 } else { scale }
  let handle = mtl_surface_create_layer(
    self.device,
    width,
    height,
    actual_scale,
    count,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create CAMetalLayer surface"
      } else {
        detail
      },
    )
  }
  {
    backend: self,
    handle,
    name: label,
    width,
    height,
    scale: actual_scale,
    configured: false,
    configured_pixel_width: 0,
    configured_pixel_height: 0,
    visible: true,
    open: true,
    maximum_drawable_count: count,
    current_texture_id: 0UL,
    current_drawable: 0L,
    current_suboptimal: false,
  }
}

///|
/// Adopt an existing `CAMetalLayer*` pointer owned by a macOS/iOS host view.
pub fn Backend::adopt_metal_layer(
  self : Backend,
  layer_handle~ : Int64,
  width~ : Int32,
  height~ : Int32,
  scale~ : Double = 1.0,
  maximum_drawable_count~ : Int32 = 3,
  label~ : String = "metal host layer",
) -> MetalSurface raise @hal.HalError {
  self.require_available()
  let count = clamp_drawable_count(maximum_drawable_count)
  let actual_scale = if scale <= 0.0 { 1.0 } else { scale }
  let handle = mtl_surface_adopt_layer(
    self.device,
    layer_handle,
    width,
    height,
    actual_scale,
    count,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to adopt CAMetalLayer"
      } else {
        detail
      },
    )
  }
  {
    backend: self,
    handle,
    name: label,
    width,
    height,
    scale: actual_scale,
    configured: false,
    configured_pixel_width: 0,
    configured_pixel_height: 0,
    visible: true,
    open: true,
    maximum_drawable_count: count,
    current_texture_id: 0UL,
    current_drawable: 0L,
    current_suboptimal: false,
  }
}

///|
/// Create a native macOS `NSWindow`/`NSView` (or iOS `UIView`) hosting a
/// `CAMetalLayer` attached to this Metal device.
pub fn Backend::create_window_surface(
  self : Backend,
  width~ : Int32,
  height~ : Int32,
  title~ : String = "moonwgpu",
  maximum_drawable_count~ : Int32 = 3,
) -> MetalSurface raise @hal.HalError {
  self.require_available()
  let count = clamp_drawable_count(maximum_drawable_count)
  let title_bytes = @utf8.encode(title)
  let handle = mtl_surface_create_window(
    self.device,
    width,
    height,
    title_bytes,
    title_bytes.length().reinterpret_as_uint().to_uint64(),
    count,
  )
  if handle == 0L {
    let detail = last_mtl_error()
    raise @hal.HalError::failed(
      if detail.is_empty() {
        "metal: failed to create native window surface"
      } else {
        detail
      },
    )
  }
  let scale = mtl_surface_scale(handle)
  {
    backend: self,
    handle,
    name: title,
    width,
    height,
    scale: if scale <= 0.0 {
      1.0
    } else {
      scale
    },
    configured: false,
    configured_pixel_width: 0,
    configured_pixel_height: 0,
    visible: true,
    open: true,
    maximum_drawable_count: count,
    current_texture_id: 0UL,
    current_drawable: 0L,
    current_suboptimal: false,
  }
}

///|
/// The backing scale factor (`contentsScale` / `backingScaleFactor`).
pub fn MetalSurface::scale(self : MetalSurface) -> Double {
  self.scale
}

///|
/// The `CAMetalLayer.maximumDrawableCount` configured on this surface (2 or 3).
pub fn MetalSurface::maximum_drawable_count(self : MetalSurface) -> Int32 {
  self.maximum_drawable_count
}

///|
/// Whether the surface (and any host window) is still open.
pub fn MetalSurface::is_open(self : MetalSurface) -> Bool {
  self.handle != 0L && self.open
}

///|
/// Update the surface's visibility state (e.g. when a host window is minimized
/// or occluded). Acquiring while invisible fails immediately instead of
/// blocking on `nextDrawable`.
pub fn MetalSurface::set_visible(self : MetalSurface, visible : Bool) -> Unit {
  self.visible = visible
}

///|
/// Resize the surface to a new logical size (and optional backing scale).
pub fn MetalSurface::resize(
  self : MetalSurface,
  width~ : Int32,
  height~ : Int32,
  scale? : Double,
) -> Unit {
  self.width = width
  self.height = height
  match scale {
    Some(value) if value > 0.0 => self.scale = value
    _ => ()
  }
  if self.handle != 0L {
    mtl_surface_resize(self.handle, self.width, self.height, self.scale)
    |> ignore
  }
}
