// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
