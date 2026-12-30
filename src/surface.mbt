// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Pure-data cross-platform window/canvas surface descriptor mirroring
/// `@moonsurf/spec.SurfaceHandle` without introducing any `moonapp` dependency.
#derive(Eq, Debug)
pub(all) enum SurfaceHandle {
  Win32(hinstance~ : UInt64, hwnd~ : UInt64)
  AppKit(ns_view~ : UInt64)
  X11(display~ : UInt64, window~ : UInt64)
  Wayland(display~ : UInt64, surface~ : UInt64)
  WebCanvas(selector~ : String)
  Headless
}

///|
/// Whether this handle targets a native desktop windowing system.
pub fn SurfaceHandle::is_native_desktop(self : SurfaceHandle) -> Bool {
  match self {
    Win32(..) | AppKit(..) | X11(..) | Wayland(..) => true
    WebCanvas(..) | Headless => false
  }
}

///|
/// Human-readable label identifying the handle kind.
pub fn SurfaceHandle::label(self : SurfaceHandle) -> String {
  match self {
    Win32(..) => "win32"
    AppKit(..) => "appkit"
    X11(..) => "x11"
    Wayland(..) => "wayland"
    WebCanvas(selector~) => "web:\{selector}"
    Headless => "headless"
  }
}

///|
/// Swapchain presentation timing mode.
#derive(Eq, Debug)
pub(all) enum PresentMode {
  Fifo
  FifoRelaxed
  Mailbox
  Immediate
}

///|
/// Swapchain health reported on frame acquisition.
#derive(Eq, Debug)
pub(all) enum SwapchainStatus {
  Optimal
  Suboptimal
  Outdated
  Unconfigured
}

///|
/// Full swapchain configuration including size, present mode, frame latency,
/// and Display-P3 / HDR tone mapping.
#derive(Debug)
pub(all) struct SwapchainConfig {
  width : Int32
  height : Int32
  format : @types.TextureFormat
  usage : @types.TextureUsages
  view_formats : Array[@types.TextureFormat]
  color_space : @types.PredefinedColorSpace
  tone_mapping : @types.CanvasToneMapping
  alpha_mode : @types.CanvasAlphaMode
  present_mode : PresentMode
  desired_maximum_frame_latency : Int32
}

///|
/// Standard sRGB swapchain configuration.
pub fn SwapchainConfig::new(
  width~ : Int32,
  height~ : Int32,
  format~ : @types.TextureFormat = @types.TextureFormat::Bgra8unorm,
  usage~ : @types.TextureUsages = @types.TextureUsages::render_attachment(),
  view_formats~ : Array[@types.TextureFormat] = [],
  color_space~ : @types.PredefinedColorSpace = @types.PredefinedColorSpace::Srgb,
  tone_mapping~ : @types.CanvasToneMapping = @types.CanvasToneMapping::new(),
  alpha_mode~ : @types.CanvasAlphaMode = @types.CanvasAlphaMode::Opaque,
  present_mode~ : PresentMode = PresentMode::Fifo,
  desired_maximum_frame_latency~ : Int32 = 2,
) -> SwapchainConfig {
  {
    width,
    height,
    format,
    usage,
    view_formats,
    color_space,
    tone_mapping,
    alpha_mode,
    present_mode,
    desired_maximum_frame_latency: if desired_maximum_frame_latency < 1 {
      1
    } else {
      desired_maximum_frame_latency
    },
  }
}

///|
/// Display-P3 / `Rgba16float` HDR swapchain configuration.
pub fn SwapchainConfig::hdr_p3(
  width~ : Int32,
  height~ : Int32,
  present_mode~ : PresentMode = PresentMode::Fifo,
  desired_maximum_frame_latency~ : Int32 = 2,
) -> SwapchainConfig {
  SwapchainConfig::new(
    width~,
    height~,
    format=@types.TextureFormat::Rgba16float,
    color_space=@types.PredefinedColorSpace::DisplayP3,
    tone_mapping=@types.CanvasToneMapping::new(
      mode=@types.ToneMappingMode::Extended,
    ),
    present_mode~,
    desired_maximum_frame_latency~,
  )
}

///|
/// Lower this swapchain configuration to `@types.SurfaceConfiguration`.
pub fn SwapchainConfig::to_surface_configuration(
  self : SwapchainConfig,
) -> @types.SurfaceConfiguration {
  @types.SurfaceConfiguration::new(
    format=self.format,
    usage=self.usage,
    view_formats=self.view_formats,
    color_space=self.color_space,
    tone_mapping=self.tone_mapping,
    alpha_mode=self.alpha_mode,
  )
}

///|
/// Managed cross-platform swapchain lifecycle layered over `CanvasContext`.
pub struct Surface {
  handle : SurfaceHandle
  context : CanvasContext
  mut config : SwapchainConfig?
  mut status : SwapchainStatus
  mut frame_index : UInt64
  mut reconfigure_count : Int32
  mut in_flight : Int32
}

///|
/// Construct an unconfigured `Surface` from a `SurfaceHandle` and `@hal.Surface`.
pub fn Surface::new(
  handle~ : SurfaceHandle,
  surface~ : &@hal.Surface,
) -> Surface {
  {
    handle,
    context: CanvasContext::new(surface~),
    config: None,
    status: SwapchainStatus::Unconfigured,
    frame_index: 0UL,
    reconfigure_count: 0,
    in_flight: 0,
  }
}

///|
pub fn Surface::handle(self : Surface) -> SurfaceHandle {
  self.handle
}

///|
pub fn Surface::context(self : Surface) -> CanvasContext {
  self.context
}

///|
pub fn Surface::status(self : Surface) -> SwapchainStatus {
  self.status
}

///|
pub fn Surface::config(self : Surface) -> SwapchainConfig? {
  self.config
}

///|
pub fn Surface::is_configured(self : Surface) -> Bool {
  self.context.is_configured()
}

///|
pub fn Surface::frame_index(self : Surface) -> UInt64 {
  self.frame_index
}

///|
pub fn Surface::reconfigure_count(self : Surface) -> Int32 {
  self.reconfigure_count
}

///|
pub fn Surface::in_flight(self : Surface) -> Int32 {
  self.in_flight
}

///|
/// Whether the active configuration uses extended-range HDR tone mapping.
pub fn Surface::is_hdr(self : Surface) -> Bool {
  match self.config {
    Some(cfg) =>
      cfg.tone_mapping.mode == @types.ToneMappingMode::Extended &&
      cfg.format == @types.TextureFormat::Rgba16float
    None => false
  }
}

///|
/// Configure the swapchain for `device` and validate dimensions and format.
pub fn Surface::configure(
  self : Surface,
  device~ : Device,
  config~ : SwapchainConfig,
) -> Unit raise @core.Refused {
  @core.require(
    config.width > 0 && config.height > 0,
    @types.InvalidCanvasConfiguration,
    "surface.size",
    "positive width and height",
    "\{config.width}x\{config.height}",
  )
  self.context.configure(
    device~,
    configuration=config.to_surface_configuration(),
  )
  self.config = Some(config)
  self.status = SwapchainStatus::Optimal
  self.reconfigure_count += 1
  self.in_flight = 0
}

///|
/// Rebuild the swapchain at a new size, retaining the active format, present
/// mode, and color space.
pub fn Surface::resize(
  self : Surface,
  device~ : Device,
  width~ : Int32,
  height~ : Int32,
) -> Unit raise @core.Refused {
  let current = match self.config {
    Some(cfg) => cfg
    None =>
      raise @core.invalid(
        @types.InvalidCanvasConfiguration,
        "surface",
        "a configured surface",
        "an unconfigured one",
      )
  }
  self.configure(device~, config={ ..current, width, height, })
}

///|
/// Acquire the next swapchain texture, automatically reconfiguring if the host
/// surface dimensions drifted from the active swapchain configuration.
pub fn Surface::acquire(
  self : Surface,
  device~ : Device,
) -> (Texture, SwapchainStatus) raise @core.Refused {
  let current = match self.config {
    Some(cfg) => cfg
    None =>
      raise @core.invalid(
        @types.InvalidCanvasConfiguration,
        "surface",
        "a configured surface",
        "an unconfigured one",
      )
  }
  @core.require(
    self.in_flight < current.desired_maximum_frame_latency,
    @types.InvalidCanvasConfiguration,
    "surface.in_flight",
    "below desired_maximum_frame_latency (\{current.desired_maximum_frame_latency})",
    self.in_flight.to_string(),
  )
  let host_size = self.context.surface.size()
  let mut reported = SwapchainStatus::Optimal
  if host_size.width > 0 &&
    host_size.height > 0 &&
    (host_size.width != current.width || host_size.height != current.height) {
    self.resize(device~, width=host_size.width, height=host_size.height)
    reported = SwapchainStatus::Outdated
  }
  let texture = self.context.get_current_texture()
  self.status = reported
  self.in_flight += 1
  (texture, reported)
}

///|
/// Present an acquired swapchain texture and advance the frame counter.
pub fn Surface::present(
  self : Surface,
  texture~ : Texture,
) -> Unit raise @core.Refused {
  self.context.present(texture~)
  if self.in_flight > 0 {
    self.in_flight -= 1
  }
  self.frame_index = self.frame_index + 1UL
  self.status = SwapchainStatus::Optimal
}

///|
/// Drop the active swapchain configuration and reset status to `Unconfigured`.
pub fn Surface::unconfigure(self : Surface) -> Unit {
  self.context.unconfigure()
  self.config = None
  self.status = SwapchainStatus::Unconfigured
  self.in_flight = 0
}
