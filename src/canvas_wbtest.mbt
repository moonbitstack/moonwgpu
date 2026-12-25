// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The canvas seam: a host surface that presents nothing, and the context that
// turns its frames into textures.

///|
struct FakeSurface {
  mut configured : Bool
  mut format : @types.TextureFormat
  mut frames : Int32
  mut presented : Bool
  mut presented_id : UInt64
  mut present_calls : Int32
  mut width : Int32
  mut height : Int32
  mut current : @types.TextureId?
}

///|
fn fake_surface() -> FakeSurface {
  {
    configured: false,
    format: @types.TextureFormat::Bgra8unorm,
    frames: 0,
    presented: false,
    presented_id: 0UL,
    present_calls: 0,
    width: 64,
    height: 32,
    current: None,
  }
}

///|
pub impl @hal.Surface for FakeSurface with fn name(_self) {
  "window 1"
}

///|
pub impl @hal.Surface for FakeSurface with fn size(self) {
  @types.Extent3d::new(width=self.width, height=self.height)
}

///|
pub impl @hal.Surface for FakeSurface with fn configure(self, configuration) {
  self.configured = true
  self.format = configuration.format
  self.current = None
}

///|
pub impl @hal.Surface for FakeSurface with fn unconfigure(self) {
  self.configured = false
  self.current = None
}

///|
pub impl @hal.Surface for FakeSurface with fn capabilities(_self) {
  @types.SurfaceCapabilities::new(formats=[
    @types.TextureFormat::Bgra8unorm,
    @types.TextureFormat::Rgba8unorm,
  ])
}

///|
pub impl @hal.Surface for FakeSurface with fn acquire(self) {
  match self.current {
    Some(id) => @types.SurfaceFrame::new(texture=id)
    None => {
      self.frames = self.frames + 1
      let id = @types.TextureId::from_raw(
        100UL + ((self.frames - 1) % 2).to_uint64(),
      )
      self.current = Some(id)
      @types.SurfaceFrame::new(texture=id)
    }
  }
}

///|
pub impl @hal.Surface for FakeSurface with fn present(self, id) {
  match self.current {
    Some(current) if current == id => {
      self.current = None
      self.presented = true
      self.presented_id = id.raw()
      self.present_calls = self.present_calls + 1
    }
    _ =>
      raise @hal.HalError::failed(
        "fake surface: texture \{id.raw()} is not the currently acquired frame",
      )
  }
}

///|
fn canvas_error(run : () -> Unit raise @core.Refused) -> @types.ErrorKind? {
  try {
    run()
    None
  } catch {
    @core.Refused::Validation(kind~, ..) => Some(kind)
    _ => None
  }
}

///|
test "a canvas before it is configured has no frame" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  assert_false(canvas.is_configured())
  assert_eq(canvas.canvas(), "window 1")
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      canvas.get_current_texture() |> ignore
    }),
    Some(@types.InvalidCanvasConfiguration),
  )
}

///|
test "configuring a canvas binds a device and a format" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  assert_true(canvas.is_configured())
  assert_true(surface.configured)
  assert_eq(surface.format, @types.TextureFormat::Bgra8unorm)
  let frame = canvas.get_current_texture()
  assert_eq(frame.width(), 64)
  assert_eq(frame.height(), 32)
  assert_eq(frame.format(), @types.TextureFormat::Bgra8unorm)
  assert_true(frame.usage().contains(@types.TextureUsages::render_attachment()))
  let same = canvas.get_current_texture()
  assert_eq(same.id(), frame.id())
  canvas.present(texture=frame)
  assert_true(surface.presented)
  canvas.unconfigure()
  assert_false(canvas.is_configured())
  assert_false(surface.configured)
}

///|
test "a canvas frame is registered, viewable and retired on present" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let frame = canvas.get_current_texture()
  let view = frame.create_view()
  assert_eq(view.format(), @types.TextureFormat::Bgra8unorm)
  assert_eq(view.texture(), frame.id())
  device.hub.present_surface_texture(frame.id())
  let encoder = device.create_command_encoder(label="canvas clear")
  let pass = encoder.begin_render_pass(
    descriptor=@types.RenderPassDescriptor::new(color_attachments=[
      @types.ColorAttachment::new(view=view.id(), load_op=@types.LoadOp::Clear),
    ]),
  )
  pass.end()
  device.queue().submit(command_buffers=[encoder.finish()])
  canvas.present(texture=frame)
  assert_eq(surface.presented_id, frame.id().raw())
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      device.hub.present_surface_texture(frame.id())
    }),
    Some(@types.InvalidResource),
  )
  assert_eq(
    canvas_error(fn() raise @core.Refused { frame.create_view() |> ignore }),
    Some(@types.InvalidResource),
  )
  let next = canvas.get_current_texture()
  device.hub.present_surface_texture(next.id())
  assert_true(next.id() != frame.id())
  canvas.present(texture=next)
}

///|
test "a canvas accepts only its current frame" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let frame = canvas.get_current_texture()
  let ordinary = device.create_texture(
    descriptor=@types.TextureDescriptor::new(
      size=@types.Extent3d::new(width=2, height=2),
      format=@types.TextureFormat::Bgra8unorm,
      usage=@types.TextureUsages::render_attachment(),
    ),
  )
  assert_eq(
    canvas_error(fn() raise @core.Refused { canvas.present(texture=ordinary) }),
    Some(@types.InvalidResource),
  )
  let again = canvas.get_current_texture()
  assert_eq(again.id(), frame.id())
  canvas.present(texture=frame)
  assert_eq(
    canvas_error(fn() raise @core.Refused { canvas.present(texture=frame) }),
    Some(@types.InvalidResource),
  )
}

///|
test "unconfigure releases an unpresented frame and resize is observable" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let first = canvas.get_current_texture()
  device.hub.present_surface_texture(first.id())
  canvas.unconfigure()
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      device.hub.present_surface_texture(first.id())
    }),
    Some(@types.InvalidResource),
  )
  surface.width = 128
  surface.height = 64
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let second = canvas.get_current_texture()
  assert_eq(second.width(), 128)
  assert_eq(second.height(), 64)
}

///|
test "destroying a canvas frame does not present it" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let frame = canvas.get_current_texture()
  frame.destroy()
  assert_eq(
    canvas_error(fn() raise @core.Refused { canvas.present(texture=frame) }),
    Some(@types.InvalidResource),
  )
  assert_eq(surface.present_calls, 0)
  canvas.unconfigure()
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      device.hub.present_surface_texture(frame.id())
    }),
    Some(@types.InvalidResource),
  )
}

///|
test "a failed reconfigure keeps the previous configuration" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let frame = canvas.get_current_texture()
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Rgba16float,
        ),
      )
    }),
    Some(@types.InvalidCanvasConfiguration),
  )
  assert_true(canvas.is_configured())
  device.hub.present_surface_texture(frame.id())
  canvas.present(texture=frame)
}

///|
test "a surface frame can acquire a second frame after present" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let first = canvas.get_current_texture()
  canvas.present(texture=first)
  let second = canvas.get_current_texture()
  assert_true(second.id() != first.id())
  canvas.present(texture=second)
}

///|
test "a surface can acquire a new frame after unconfigure" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let first = canvas.get_current_texture()
  canvas.unconfigure()
  canvas.configure(
    device~,
    configuration=@types.SurfaceConfiguration::new(
      format=@types.TextureFormat::Bgra8unorm,
    ),
  )
  let second = canvas.get_current_texture()
  assert_true(second.id() != first.id())
  canvas.present(texture=second)
}

///|
test "a format the surface cannot present is refused" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Rgba16float,
        ),
      )
    }),
    Some(@types.InvalidCanvasConfiguration),
  )
  assert_false(surface.configured)
}

///|
test "a destroyed device cannot own a canvas" {
  let surface = fake_surface()
  let canvas = CanvasContext::new(surface~)
  let device = device()
  device.destroy()
  assert_eq(
    canvas_error(fn() raise @core.Refused {
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Bgra8unorm,
        ),
      )
    }),
    Some(@types.InvalidResource),
  )
}

///|
#doc(hidden)
pub extend FakeSurface with @hal.Surface::{
  name,
  size,
  configure,
  unconfigure,
  capabilities,
  acquire,
  present,
}
