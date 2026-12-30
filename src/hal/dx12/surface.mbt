// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// DXGI Flip-Model swapchain surface backed by an injectable `Dx12Port`.
pub struct Dx12Surface {
  port : &Dx12Port
  label : String
  hwnd : UInt64
  buffer_count : Int32
  allow_tearing : Bool
  mut width : Int32
  mut height : Int32
  mut config : @types.SurfaceConfiguration?
  mut acquired : @types.TextureId?
  mut next_frame : UInt64
  mut suboptimal : Bool
}

///|
pub fn Dx12Surface::new(
  port~ : &Dx12Port,
  label~ : String = "dx12-surface",
  hwnd~ : UInt64 = 0UL,
  width~ : Int32,
  height~ : Int32,
  buffer_count~ : Int32 = 2,
  allow_tearing~ : Bool = false,
) -> Dx12Surface {
  {
    port,
    label,
    hwnd,
    buffer_count: if buffer_count < 2 {
      2
    } else {
      buffer_count
    },
    allow_tearing,
    width,
    height,
    config: None,
    acquired: None,
    next_frame: 1UL,
    suboptimal: false,
  }
}

///|
pub fn Dx12Surface::hwnd(self : Dx12Surface) -> UInt64 {
  self.hwnd
}

///|
pub fn Dx12Surface::buffer_count(self : Dx12Surface) -> Int32 {
  self.buffer_count
}

///|
pub fn Dx12Surface::allow_tearing(self : Dx12Surface) -> Bool {
  self.allow_tearing
}

///|
pub fn Dx12Surface::resize(
  self : Dx12Surface,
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
pub impl @hal.Surface for Dx12Surface with fn name(self) {
  self.label
}

///|
pub impl @hal.Surface for Dx12Surface with fn size(self) {
  @types.Extent3d::new(width=self.width, height=self.height)
}

///|
pub impl @hal.Surface for Dx12Surface with fn configure(self, config) -> Unit raise @hal.HalError {
  if !self.port.available() {
    raise @hal.HalError::unsupported(self.port.reason())
  }
  if to_dxgi_format(config.format) == 0 {
    raise @hal.HalError::unsupported(
      "dx12: unsupported swapchain format \{config.format.name()}",
    )
  }
  self.config = Some(config)
  self.acquired = None
  self.suboptimal = false
}

///|
pub impl @hal.Surface for Dx12Surface with fn unconfigure(self) {
  self.config = None
  self.acquired = None
  self.suboptimal = false
}

///|
pub impl @hal.Surface for Dx12Surface with fn capabilities(_self) {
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
pub impl @hal.Surface for Dx12Surface with fn acquire(self) -> @types.SurfaceFrame raise @hal.HalError {
  if self.config is None {
    raise @hal.HalError::failed("dx12 surface is not configured")
  }
  if !self.port.available() {
    raise @hal.HalError::unsupported(self.port.reason())
  }
  match self.acquired {
    Some(texture) =>
      @types.SurfaceFrame::new(texture~, suboptimal=self.suboptimal)
    None => {
      let id = @types.TextureId::from_raw(0xD120_0000UL | self.next_frame)
      self.next_frame = self.next_frame + 1UL
      self.acquired = Some(id)
      @types.SurfaceFrame::new(texture=id, suboptimal=self.suboptimal)
    }
  }
}

///|
pub impl @hal.Surface for Dx12Surface with fn present(self, texture) -> Unit raise @hal.HalError {
  match self.acquired {
    Some(current) if current == texture => {
      self.acquired = None
      self.suboptimal = false
    }
    _ =>
      raise @hal.HalError::missing(
        "dx12 surface cannot present unacquired texture",
      )
  }
}

///|
#doc(hidden)
pub extend Dx12Surface with @hal.Surface::{
  name,
  size,
  configure,
  unconfigure,
  capabilities,
  acquire,
  present,
}
