// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Render a triangle on a real backend and write the read-back pixels to a BMP
/// image that any viewer can open.
///
/// Metal and Vulkan are tried in order; the first available backend renders a
/// 256x256 texture, reads it back, and saves it as
/// `_build/moonwgpu-render.bmp`. GLES is reported rather than used for the
/// draw because it does not execute render pipelines.
///
///     moon run src/examples/07-render --target native

///|
#cfg(any(target="native", target="wasm"))
async fn main {
  let metal = @metal.open()
  if metal.available() {
    let bmp = render(metal, "metal (\{metal.device_name()})")
    metal.close()
    save(bmp)
    return
  }
  let vulkan = @vulkan.open()
  if vulkan.available() {
    let bmp = render(vulkan, "vulkan (\{vulkan.device_name()})")
    vulkan.close()
    save(bmp)
    return
  }
  let gles = @gles.open()
  if gles.available() {
    println(
      "gles:    available, but this backend does not execute render pipelines",
    )
    gles.close()
  } else {
    println(
      "device:  none — metal: \{metal.reason()}; vulkan: \{vulkan.reason()}; gles: \{gles.reason()}",
    )
  }
}

///|
#cfg(any(target="js", target="wasm-gc"))
fn main {
  println("07-render writes an image file; run it with --target native")
}

///|
#cfg(any(target="native", target="wasm"))
async fn save(bmp : Bytes) -> Unit {
  @fs.write_binary("_build/moonwgpu-render.bmp", bmp)
  println("wrote:   _build/moonwgpu-render.bmp")
  println("open:    _build/moonwgpu-render.bmp with any image viewer")
}

///|
#cfg(any(target="native", target="wasm"))
fn render(backend : &@hal.Hal, label : String) -> Bytes raise {
  println("backend: \{label}")
  let device = @moonwgpu.Instance::new(backend~)
    .request_adapter()
    .request_device()
  let size = 256
  let vertices = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=24,
      usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
    ),
  )
  device
  .queue()
  .write_buffer(
    buffer=vertices,
    offset=0,
    data=floats([-0.6, -0.6, 0.6, -0.6, -0.6, 0.6]),
  )
  let target = device.create_texture(
    descriptor=@types.TextureDescriptor::new(
      size=@types.Extent3d::new(width=size, height=size),
      format=@types.TextureFormat::Rgba8unorm,
      usage=@types.TextureUsages::render_attachment() |
        @types.TextureUsages::copy_src(),
    ),
  )
  let view = target.create_view()
  let vertex_wgsl =
    #|@vertex
    #|fn main(@location(0) position: vec2<f32>) -> @builtin(position) vec4<f32> {
    #|  return vec4<f32>(position, 0.0, 1.0);
    #|}
  let fragment_wgsl =
    #|@fragment
    #|fn main() -> @location(0) vec4<f32> {
    #|  return vec4<f32>(1.0, 0.5, 0.25, 1.0);
    #|}
  let vertex_shader = device.create_shader_module(
    descriptor=@types.ShaderModuleDescriptor::wgsl(
      source=vertex_wgsl,
      label="render vertex",
    ),
  )
  let fragment_shader = device.create_shader_module(
    descriptor=@types.ShaderModuleDescriptor::wgsl(
      source=fragment_wgsl,
      label="render fragment",
    ),
  )
  let layout = device.create_pipeline_layout(
    descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
  )
  let pipeline = device.create_render_pipeline(
    descriptor=@types.RenderPipelineDescriptor::new(
      layout=layout.id(),
      vertex=@types.VertexState::new(
        shader=vertex_shader.id(),
        entry_point="main",
        buffers=[
          @types.VertexBufferLayout::new(
            array_stride=8,
            step_mode=@types.VertexStepMode::Vertex,
            attributes=[
              @types.VertexAttribute::new(
                format=@types.VertexFormat::Float32x2,
                offset=0,
                shader_location=0,
              ),
            ],
          ),
        ],
      ),
      fragment=@types.FragmentState::new(
        shader=fragment_shader.id(),
        entry_point="main",
        targets=[
          @types.ColorTargetState::new(format=@types.TextureFormat::Rgba8unorm),
        ],
      ),
      label="render triangle",
    ),
  )
  let encoder = device.create_command_encoder(label="render triangle")
  let pass = encoder.begin_render_pass(
    descriptor=@types.RenderPassDescriptor::new(color_attachments=[
      @types.ColorAttachment::new(
        view=view.id(),
        load_op=@types.LoadOp::Clear,
        clear_value=@types.Color::new(r=0.05, g=0.08, b=0.14, a=1.0),
      ),
    ]),
  )
  pass.set_pipeline(pipeline~)
  pass.set_vertex_buffer(slot=0, buffer=vertices)
  pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
  pass.end()
  device.queue().submit(command_buffers=[encoder.finish()])
  let pixels = backend.read_texture(
    target.id(),
    @types.Origin3d::new(),
    target.size(),
    0,
  )
  let total = size.to_int() * size.to_int()
  let mut covered = 0
  for index in 0..<total {
    if pixels[index * 4].to_int() == 255 {
      covered = covered + 1
    }
  }
  println(
    "render:  \{size}x\{size}, \{covered} of \{total} pixels in the triangle's colour",
  )
  bmp_bytes(size, size, pixels)
}

///|
#cfg(any(target="native", target="wasm"))
fn floats(values : Array[Float]) -> Bytes {
  let out : Array[Byte] = []
  for value in values {
    let bits = value.reinterpret_as_uint()
    for i in 0..<4 {
      out.push(((bits >> (i * 8)).reinterpret_as_int() & 0xff).to_byte())
    }
  }
  Bytes::from_array(out)
}

///|
#cfg(any(target="native", target="wasm"))
fn le16(out : Array[Byte], value : Int32) -> Unit {
  out.push((value & 0xff).to_byte())
  out.push(((value >> 8) & 0xff).to_byte())
}

///|
#cfg(any(target="native", target="wasm"))
fn le32(out : Array[Byte], value : Int32) -> Unit {
  out.push((value & 0xff).to_byte())
  out.push(((value >> 8) & 0xff).to_byte())
  out.push(((value >> 16) & 0xff).to_byte())
  out.push(((value >> 24) & 0xff).to_byte())
}

///|
#cfg(any(target="native", target="wasm"))
fn bmp_bytes(width : Int32, height : Int32, rgba : Bytes) -> Bytes {
  let w = width.to_int()
  let h = height.to_int()
  let row_bytes = w * 3
  let row_stride = (row_bytes + 3) / 4 * 4
  let image_size = row_stride * h
  let out : Array[Byte] = []
  out.push(b'B')
  out.push(b'M')
  le32(out, 54 + image_size)
  le16(out, 0)
  le16(out, 0)
  le32(out, 54)
  le32(out, 40)
  le32(out, w)
  le32(out, h)
  le16(out, 1)
  le16(out, 24)
  le32(out, 0)
  le32(out, image_size)
  le32(out, 2835)
  le32(out, 2835)
  le32(out, 0)
  le32(out, 0)
  for row in 0..<h {
    let source_row = h - 1 - row
    for x in 0..<w {
      let at = (source_row * w + x) * 4
      out.push(rgba[at + 2])
      out.push(rgba[at + 1])
      out.push(rgba[at])
    }
    for _ in row_bytes..<row_stride {
      out.push(b'\x00')
    }
  }
  Bytes::from_array(out)
}
