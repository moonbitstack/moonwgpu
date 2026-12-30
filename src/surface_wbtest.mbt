// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct FakeSwapchainSurface {
  mut width : Int32
  mut height : Int32
  mut acquired : @types.TextureId?
  mut next_id : UInt64
}

///|
fn FakeSwapchainSurface::new(
  width~ : Int32 = 800,
  height~ : Int32 = 600,
) -> FakeSwapchainSurface {
  { width, height, acquired: None, next_id: 1UL, }
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn name(_self) {
  "fake-swapchain"
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn size(self) {
  @types.Extent3d::new(width=self.width, height=self.height)
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn configure(self, _cfg) -> Unit raise @hal.HalError {
  self.acquired = None
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn unconfigure(self) {
  self.acquired = None
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn capabilities(_self) {
  @types.SurfaceCapabilities::new(formats=[
    @types.TextureFormat::Bgra8unorm,
    @types.TextureFormat::Rgba16float,
  ])
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn acquire(self) -> @types.SurfaceFrame raise @hal.HalError {
  match self.acquired {
    Some(texture) => @types.SurfaceFrame::new(texture~)
    None => {
      let id = @types.TextureId::from_raw(0x9000_0000UL | self.next_id)
      self.next_id = self.next_id + 1UL
      self.acquired = Some(id)
      @types.SurfaceFrame::new(texture=id)
    }
  }
}

///|
impl @hal.Surface for FakeSwapchainSurface with fn present(self, texture) -> Unit raise @hal.HalError {
  match self.acquired {
    Some(cur) if cur == texture => self.acquired = None
    _ => raise @hal.HalError::missing("texture not acquired")
  }
}

///|
test "surface handle variants report desktop classification and labels" {
  assert_true(SurfaceHandle::Win32(hinstance=1UL, hwnd=2UL).is_native_desktop())
  assert_true(SurfaceHandle::AppKit(ns_view=1UL).is_native_desktop())
  assert_true(SurfaceHandle::X11(display=1UL, window=2UL).is_native_desktop())
  assert_true(
    SurfaceHandle::Wayland(display=1UL, surface=2UL).is_native_desktop(),
  )
  assert_false(SurfaceHandle::WebCanvas(selector="#c").is_native_desktop())
  assert_false(SurfaceHandle::Headless.is_native_desktop())
  assert_eq(SurfaceHandle::WebCanvas(selector="#c").label(), "web:#c")
  assert_eq(SurfaceHandle::Headless.label(), "headless")
}

///|
test "surface handles hdr p3 config and automatic outdated resize" {
  let device = Instance::new(backend=@memory.Backend::new())
    .request_adapter()
    .request_device()
  let host = FakeSwapchainSurface::new(width=640, height=480)
  let surface = Surface::new(handle=SurfaceHandle::Headless, surface=host)
  assert_eq(surface.status(), SwapchainStatus::Unconfigured)
  surface.configure(
    device~,
    config=SwapchainConfig::hdr_p3(
      width=640,
      height=480,
      present_mode=PresentMode::Mailbox,
    ),
  )
  assert_true(surface.is_configured())
  assert_true(surface.is_hdr())
  host.width = 1024
  host.height = 768
  let (frame, status) = surface.acquire(device~)
  assert_eq(status, SwapchainStatus::Outdated)
  assert_eq(surface.reconfigure_count(), 2)
  surface.present(texture=frame)
  assert_eq(surface.frame_index(), 1UL)
  assert_eq(surface.in_flight(), 0)
  surface.unconfigure()
  assert_eq(surface.status(), SwapchainStatus::Unconfigured)
}

///|
test "surface survives 200 sequential resizes without leaking frames" {
  let device = Instance::new(backend=@memory.Backend::new())
    .request_adapter()
    .request_device()
  let host = FakeSwapchainSurface::new(width=320, height=240)
  let surface = Surface::new(
    handle=SurfaceHandle::X11(display=1UL, window=2UL),
    surface=host,
  )
  surface.configure(
    device~,
    config=SwapchainConfig::new(
      width=320,
      height=240,
      present_mode=PresentMode::FifoRelaxed,
      desired_maximum_frame_latency=1,
    ),
  )
  for i in 0..<200 {
    let w = 200 + i * 37 % 1000
    let h = 150 + i * 23 % 700
    host.width = w
    host.height = h
    let (tex, _) = surface.acquire(device~)
    surface.present(texture=tex)
  }
  assert_eq(surface.frame_index(), 200UL)
  assert_eq(surface.in_flight(), 0)
  assert_true(surface.reconfigure_count() >= 200)
}
