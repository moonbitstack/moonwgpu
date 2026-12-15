///|
fn main {
  let css = @moonrgba.Color::srgb(0.5, 0.25, 0.75, alpha=1.0)
  let srgb = @types.Color::from_rgba(css)
  let lin = @types.Color::from_rgba_linear(css)
  println("sRGB: (\{srgb.r}, \{srgb.g}, \{srgb.b}, \{srgb.a})")
  println("linear: (\{lin.r}, \{lin.g}, \{lin.b}, \{lin.a})")
  println("roundtrip x: \{srgb.to_rgba().x}")

  let backend = @memory.Backend::new()
  let device = @moonwgpu.Instance::new(backend~)
    .request_adapter()
    .request_device()
  let tex = device.create_texture(
    descriptor=@types.TextureDescriptor::new(
      size=@types.Extent3d::new(width=2, height=2),
      format=@types.TextureFormat::Rgba8unorm,
      usage=@types.TextureUsages::render_attachment() |
        @types.TextureUsages::copy_src(),
    ),
  )
  let view = tex.create_view()
  let encoder = device.create_command_encoder()
  let pass = encoder.begin_render_pass(
    descriptor=@types.RenderPassDescriptor::new(color_attachments=[
      @types.ColorAttachment::new(
        view=view.id(),
        load_op=@types.LoadOp::Clear,
        clear_value=srgb,
      ),
    ]),
  )
  pass.end()
  device.queue().submit(command_buffers=[encoder.finish()])
  println("submitted clear pass on \{device.backend_name()} SlotMap backend")
}
