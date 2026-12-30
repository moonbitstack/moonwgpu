// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Browser `GPUCanvasContext` surface backed by an injectable `WebPort`.
pub struct WebCanvas {
  port : &WebPort
  target : WebCanvasTarget
  mut width : Int32
  mut height : Int32
  mut config : @types.SurfaceConfiguration?
  mut acquired : @types.TextureId?
  mut next_frame : UInt64
  mut suboptimal : Bool
}

///|
pub fn WebCanvas::new(
  port~ : &WebPort,
  target~ : WebCanvasTarget,
  width~ : Int32,
  height~ : Int32,
) -> WebCanvas {
  {
    port,
    target,
    width,
    height,
    config: None,
    acquired: None,
    next_frame: 1UL,
    suboptimal: false,
  }
}

///|
pub fn WebCanvas::target(self : WebCanvas) -> WebCanvasTarget {
  self.target
}

///|
pub fn WebCanvas::mark_resized(
  self : WebCanvas,
  width~ : Int32,
  height~ : Int32,
) -> Unit {
  if width != self.width || height != self.height {
    self.width = width
    self.height = height
    self.suboptimal = true
  }
}

///|
pub impl @hal.Surface for WebCanvas with fn name(self) {
  match self.target {
    WebCanvasTarget::HtmlCanvasElement(selector~) => selector
    WebCanvasTarget::OffscreenCanvas(id~) => "offscreen:\{id}"
  }
}

///|
pub impl @hal.Surface for WebCanvas with fn size(self) {
  @types.Extent3d::new(width=self.width, height=self.height)
}

///|
pub impl @hal.Surface for WebCanvas with fn configure(self, config) -> Unit raise @hal.HalError {
  if !self.port.available() {
    raise @hal.HalError::unsupported(self.port.reason())
  }
  self.config = Some(config)
  self.acquired = None
  self.suboptimal = false
}

///|
pub impl @hal.Surface for WebCanvas with fn unconfigure(self) {
  self.config = None
  self.acquired = None
  self.suboptimal = false
}

///|
pub impl @hal.Surface for WebCanvas with fn capabilities(_self) {
  @types.SurfaceCapabilities::new(
    formats=[
      @types.TextureFormat::Bgra8unorm,
      @types.TextureFormat::Rgba8unorm,
      @types.TextureFormat::Rgba16float,
    ],
    alpha_modes=[
      @types.CanvasAlphaMode::Opaque,
      @types.CanvasAlphaMode::Premultiplied,
    ],
    usages=@types.TextureUsages::render_attachment() |
      @types.TextureUsages::copy_src() |
      @types.TextureUsages::copy_dst(),
  )
}

///|
pub impl @hal.Surface for WebCanvas with fn acquire(self) -> @types.SurfaceFrame raise @hal.HalError {
  if self.config is None {
    raise @hal.HalError::failed("web canvas is not configured")
  }
  if !self.port.available() {
    raise @hal.HalError::unsupported(self.port.reason())
  }
  match self.acquired {
    Some(texture) =>
      @types.SurfaceFrame::new(texture~, suboptimal=self.suboptimal)
    None => {
      let id = @types.TextureId::from_raw(0x5000_0000UL | self.next_frame)
      self.next_frame = self.next_frame + 1UL
      self.acquired = Some(id)
      @types.SurfaceFrame::new(texture=id, suboptimal=self.suboptimal)
    }
  }
}

///|
pub impl @hal.Surface for WebCanvas with fn present(self, texture) -> Unit raise @hal.HalError {
  match self.acquired {
    Some(current) if current == texture => {
      self.acquired = None
      self.suboptimal = false
    }
    _ =>
      raise @hal.HalError::missing(
        "web canvas cannot present unacquired texture",
      )
  }
}

///|
#doc(hidden)
pub extend WebCanvas with @hal.Surface::{
  name,
  size,
  configure,
  unconfigure,
  capabilities,
  acquire,
  present,
}
