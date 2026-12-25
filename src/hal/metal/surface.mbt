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

///|
/// Pump native window events non-blockingly and refresh size/visibility state.
/// Returns `true` while the window remains open.
pub fn MetalSurface::poll_events(self : MetalSurface) -> Bool {
  if self.handle == 0L {
    self.open = false
    return false
  }
  let state = FixedArray::make(4, 0)
  if mtl_surface_poll(self.handle, state) == 0 {
    self.open = false
    return false
  }
  self.open = state[0] != 0
  self.visible = state[1] != 0
  let actual_scale = mtl_surface_scale(self.handle)
  if actual_scale > 0.0 {
    self.scale = actual_scale
  }
  if state[2] > 0 && state[3] > 0 && self.scale > 0.0 {
    self.width = (state[2].to_double() / self.scale + 0.5).to_int()
    self.height = (state[3].to_double() / self.scale + 0.5).to_int()
  }
  self.open
}

///|
fn MetalSurface::drop_current_drawable(self : MetalSurface) -> Unit {
  if self.current_drawable != 0L {
    mtl_surface_release_drawable(self.current_drawable)
    self.current_drawable = 0L
  }
  if self.current_texture_id != 0UL {
    match self.backend.pending_surface_textures.get(self.current_texture_id) {
      Some(tex_handle) => {
        self.backend.pending_surface_textures.remove(self.current_texture_id)
        if tex_handle != 0L {
          mtl_texture_destroy(tex_handle)
        }
      }
      None => ()
    }
    self.current_texture_id = 0UL
  }
  self.current_suboptimal = false
}

///|
/// Release the `CAMetalLayer`, any unpresented drawable, and any owned window.
pub fn MetalSurface::close(self : MetalSurface) -> Unit {
  self.drop_current_drawable()
  self.configured = false
  self.open = false
  if self.handle != 0L {
    mtl_surface_destroy(self.handle)
    self.handle = 0L
  }
}

///|
pub impl @hal.Surface for MetalSurface with fn name(self) {
  self.name
}

///|
pub impl @hal.Surface for MetalSurface with fn size(self) {
  @types.Extent3d::new(
    width=surface_pixel_dim(self.width, self.scale),
    height=surface_pixel_dim(self.height, self.scale),
  )
}

///|
pub impl @hal.Surface for MetalSurface with fn capabilities(_self) {
  @types.SurfaceCapabilities::new(
    formats=[
      @types.TextureFormat::Bgra8unorm,
      @types.TextureFormat::Bgra8unormSrgb,
    ],
    alpha_modes=[
      @types.CanvasAlphaMode::Opaque,
      @types.CanvasAlphaMode::Premultiplied,
    ],
    usages=@types.TextureUsages::render_attachment() |
      @types.TextureUsages::copy_src() |
      @types.TextureUsages::copy_dst() |
      @types.TextureUsages::texture_binding(),
  )
}

///|
pub impl @hal.Surface for MetalSurface with fn configure(self, configuration) -> Unit raise @hal.HalError {
  self.backend.require_available()
  if self.handle == 0L {
    raise @hal.HalError::failed("metal surface: surface has been closed")
  }
  let pixel_format = match configuration.format {
    @types.TextureFormat::Bgra8unorm => 80UL
    @types.TextureFormat::Bgra8unormSrgb => 81UL
    other =>
      raise @hal.HalError::unsupported(
        "metal surface: format \{other.name()} is not presentable on CAMetalLayer",
      )
  }
  let framebuffer_only = if configuration.usage ==
    @types.TextureUsages::render_attachment() {
    1
  } else {
    0
  }
  let is_opaque = match configuration.alpha_mode {
    @types.CanvasAlphaMode::Opaque => 1
    @types.CanvasAlphaMode::Premultiplied => 0
  }
  let color_space = match configuration.color_space {
    @types.PredefinedColorSpace::Srgb => 0
    @types.PredefinedColorSpace::DisplayP3 => 1
  }
  self.drop_current_drawable()
  if mtl_surface_configure(
      self.handle,
      pixel_format,
      framebuffer_only,
      is_opaque,
      color_space,
      self.width,
      self.height,
      self.scale,
    ) ==
    0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  self.configured = true
  self.configured_pixel_width = surface_pixel_dim(self.width, self.scale)
  self.configured_pixel_height = surface_pixel_dim(self.height, self.scale)
}

///|
pub impl @hal.Surface for MetalSurface with fn unconfigure(self) -> Unit {
  self.drop_current_drawable()
  self.configured = false
}

///|
pub impl @hal.Surface for MetalSurface with fn acquire(self) -> @types.SurfaceFrame raise @hal.HalError {
  self.backend.require_available()
  if self.handle == 0L || !self.open {
    raise @hal.HalError::failed("metal surface: surface is closed")
  }
  if !self.configured {
    raise @hal.HalError::failed("metal surface: surface is not configured")
  }
  if self.current_texture_id != 0UL {
    return @types.SurfaceFrame::new(
      texture=@types.TextureId::from_raw(self.current_texture_id),
      suboptimal=self.current_suboptimal,
    )
  }
  if !self.visible {
    raise @hal.HalError::failed(
      "metal surface: surface is occluded or minimized",
    )
  }
  let pixel_w = surface_pixel_dim(self.width, self.scale)
  let pixel_h = surface_pixel_dim(self.height, self.scale)
  if pixel_w <= 0 || pixel_h <= 0 {
    raise @hal.HalError::failed(
      "metal surface: drawable size is zero (\{pixel_w}x\{pixel_h})",
    )
  }
  self.drop_current_drawable()
  let out = FixedArray::make(4, 0L)
  if mtl_surface_acquire(self.handle, out) == 0 {
    raise @hal.HalError::failed(last_mtl_error())
  }
  let drawable = out[0]
  let tex_handle = out[1]
  let actual_w = out[2].to_int()
  let actual_h = out[3].to_int()
  let id = self.backend.allocate()
  self.backend.pending_surface_textures[id] = tex_handle
  self.current_texture_id = id
  self.current_drawable = drawable
  let suboptimal = actual_w != self.configured_pixel_width ||
    actual_h != self.configured_pixel_height ||
    pixel_w != self.configured_pixel_width ||
    pixel_h != self.configured_pixel_height
  self.current_suboptimal = suboptimal
  @types.SurfaceFrame::new(texture=@types.TextureId::from_raw(id), suboptimal~)
}

///|
pub impl @hal.Surface for MetalSurface with fn present(self, id) -> Unit raise @hal.HalError {
  self.backend.require_available()
  if !self.configured ||
    self.current_drawable == 0L ||
    self.current_texture_id != id.raw() {
    raise @hal.HalError::failed(
      "metal surface: texture \{id.raw()} is not the currently acquired drawable",
    )
  }
  let drawable = self.current_drawable
  self.current_drawable = 0L
  self.current_texture_id = 0UL
  self.current_suboptimal = false
  if mtl_surface_present(self.backend.queue, drawable) == 0 {
    mtl_surface_release_drawable(drawable)
    raise @hal.HalError::failed(last_mtl_error())
  }
}

///|
#doc(hidden)
pub extend MetalSurface with @hal.Surface::{
  name,
  size,
  configure,
  unconfigure,
  capabilities,
  acquire,
  present,
}
