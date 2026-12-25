// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The Metal headless path: a real device where one is available, and a clear
// skip everywhere else unless `MOONWGPU_METAL_LIVE` asks for a hard failure.

///|
#cfg(target="native")
fn metal_live_required() -> Bool {
  @env.get_env_var("MOONWGPU_METAL_LIVE") is Some(_)
}

///|
#cfg(not(target="native"))
fn metal_live_required() -> Bool {
  false
}

///|
fn metal_device_for_test() -> (@metal.Backend, Device)? raise {
  let backend = @metal.open()
  if !backend.available() {
    if metal_live_required() {
      fail(
        "MOONWGPU_METAL_LIVE is set but no Metal device is available: \{backend.reason()}",
      )
    }
    return None
  }
  Some((backend, Instance::new(backend~).request_adapter().request_device()))
}

///|
test "metal opens a device or describes why it cannot" {
  let backend = @metal.open()
  assert_eq(backend.name(), "metal")
  if backend.available() {
    assert_true(backend.reason().is_empty())
    backend.close()
  } else {
    assert_true(backend.reason().contains("metal"))
  }
}

///|
test "metal buffer write, copy, clear and readback" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let source = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::copy_src() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      let destination = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::map_read(),
        ),
      )
      device
      .queue()
      .write_buffer(
        buffer=source,
        offset=0,
        data=b"\x01\x02\x03\x04\x05\x06\x07\x08\x00\x00\x00\x00\x00\x00\x00\x00",
      )
      let encoder = device.create_command_encoder(label="metal copy")
      encoder.copy_buffer_to_buffer(
        source~,
        source_offset=4,
        destination~,
        destination_offset=0,
        size=4,
      )
      encoder.clear_buffer(buffer=destination, offset=8, size=4)
      device.queue().submit(command_buffers=[encoder.finish()]) catch {
        error => fail("metal submit failed: \{error.message()}")
      }
      device.queue().on_submitted_work_done()
      destination.map_read()
      let bytes = destination.get_mapped_range()
      assert_eq(bytes[0], b'\x05')
      assert_eq(bytes[3], b'\x08')
      assert_eq(bytes[4], b'\x00')
      assert_eq(bytes[8], b'\x00')
      destination.unmap()
      backend.close()
    }
  }
}

///|
test "metal texture write, view and readback" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let texture = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::copy_dst() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = texture.create_view()
      assert_eq(view.format(), @types.TextureFormat::Rgba8unorm)
      device
      .queue()
      .write_texture(
        destination=@types.TexelCopyTextureInfo::new(texture=texture.id()),
        data=b"\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10",
        layout=@types.TexelCopyBufferLayout::new(offset=0, bytes_per_row=8),
      )
      let readback = backend.read_texture(
        texture.id(),
        @types.Origin3d::new(),
        @types.Extent3d::new(width=2, height=2),
        0,
      )
      assert_eq(readback.length(), 16)
      assert_eq(readback[0], b'\x01')
      assert_eq(readback[7], b'\x08')
      assert_eq(readback[15], b'\x10')
      backend.close()
    }
  }
}

///|
test "metal buffer and texture copies keep the expected bytes" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let texture = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::copy_src() |
            @types.TextureUsages::copy_dst(),
        ),
      )
      let upload = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=512,
          usage=@types.BufferUsages::copy_src() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      let download = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=512,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::map_read(),
        ),
      )
      let pixels = b"\x01\x02\x03\x04\x05\x06\x07\x08\x00\x00\x00\x00\x00\x00\x00\x00"
      device.queue().write_buffer(buffer=upload, offset=0, data=pixels)
      device
      .queue()
      .write_buffer(
        buffer=upload,
        offset=256,
        data=b"\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10\x00\x00\x00\x00\x00\x00\x00\x00",
      )
      let encoder = device.create_command_encoder(label="metal copies")
      encoder.copy_buffer_to_texture(
        source=@types.TexelCopyBufferInfo::new(
          buffer=upload.id(),
          layout=@types.TexelCopyBufferLayout::new(
            offset=0,
            bytes_per_row=256,
            rows_per_image=2,
          ),
        ),
        destination=@types.TexelCopyTextureInfo::new(texture=texture.id()),
        copy_size=@types.Extent3d::new(width=2, height=2),
      )
      encoder.clear_texture(
        texture~,
        origin=@types.Origin3d::new(x=0, y=0),
        size=@types.Extent3d::new(width=1, height=1),
      )
      encoder.copy_texture_to_buffer(
        source=@types.TexelCopyTextureInfo::new(texture=texture.id()),
        destination=@types.TexelCopyBufferInfo::new(
          buffer=download.id(),
          layout=@types.TexelCopyBufferLayout::new(
            offset=0,
            bytes_per_row=256,
            rows_per_image=2,
          ),
        ),
        copy_size=@types.Extent3d::new(width=2, height=2),
      )
      device.queue().submit(command_buffers=[encoder.finish()]) catch {
        error => fail("metal copy submit failed: \{error.message()}")
      }
      download.map_read()
      let bytes = download.get_mapped_range()
      assert_eq(bytes[0], b'\x00')
      assert_eq(bytes[3], b'\x00')
      assert_eq(bytes[4], b'\x05')
      assert_eq(bytes[7], b'\x08')
      assert_eq(bytes[256], b'\x09')
      assert_eq(bytes[263], b'\x10')
      download.unmap()
      backend.close()
    }
  }
}

///|
test "metal clear render pass writes the requested colour" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let texture = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = texture.create_view()
      let encoder = device.create_command_encoder(label="metal clear")
      let pass = encoder.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=0.2, g=0.4, b=0.6, a=1.0),
          ),
        ]),
      )
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()])
      let readback = backend.read_texture(
        texture.id(),
        @types.Origin3d::new(),
        @types.Extent3d::new(width=2, height=2),
        0,
      )
      assert_eq(readback[0], b'\x33')
      assert_eq(readback[1], b'\x66')
      assert_eq(readback[2], b'\x99')
      assert_eq(readback[3], b'\xff')
      backend.close()
    }
  }
}

///|
test "metal compute writes the expected storage buffer values" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|@group(0) @binding(0) var<storage, read> inp: array<u32>;
        #|@group(0) @binding(1) var<storage, read_write> outp: array<u32>;
        #|@compute @workgroup_size(4)
        #|fn main(@builtin(global_invocation_id) id: vec3<u32>) {
        #|  let i = id.x;
        #|  outp[i] = inp[i] + 7u;
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_eq(shader.get_compilation_info().messages.length(), 0)
      let input = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_dst(),
        ),
      )
      let output = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_src(),
        ),
      )
      device
      .queue()
      .write_buffer(buffer=input, offset=0, data=u32_bytes([1, 2, 3, 4]))
      let layout = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::ReadOnlyStorage,
              ),
            ),
          ),
          @types.BindGroupLayoutEntry::new(
            binding=1,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Storage,
              ),
            ),
          ),
        ]),
      )
      let pipeline_layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          layout.id(),
        ]),
      )
      let pipeline = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=shader.id(),
          entry_point="main",
          layout=pipeline_layout.id(),
        ),
      )
      let bind_group = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=layout.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=input.id(), size=16),
            ),
          ),
          @types.BindGroupEntry::new(
            binding=1,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=output.id(), size=16),
            ),
          ),
        ]),
      )
      let encoder = device.create_command_encoder(label="metal compute")
      let pass = encoder.begin_compute_pass()
      pass.set_pipeline(pipeline~)
      pass.set_bind_group(index=0, bind_group~)
      pass.dispatch_workgroups(arguments=@types.DispatchArguments::new(x=1))
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()]) catch {
        error => fail("metal compute submit failed: \{error.message()}")
      }
      let bytes = backend.read_buffer(output.id(), 0, 16)
      let out : Array[Byte] = []
      for i in 0..<bytes.length() {
        out.push(bytes[i])
      }
      assert_eq(read_u32_le(out, 0), 8)
      assert_eq(read_u32_le(out, 1), 9)
      assert_eq(read_u32_le(out, 2), 10)
      assert_eq(read_u32_le(out, 3), 11)
      backend.close()
    }
  }
}

///|
test "metal triangle pipeline covers and colours its geometry" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|struct VertexOutput {
        #|  @builtin(position) position: vec4<f32>,
        #|  @location(0) color: vec4<f32>,
        #|};
        #|
        #|@vertex
        #|fn vs_main(
        #|  @location(0) position: vec2<f32>,
        #|  @location(1) color: vec4<f32>,
        #|) -> VertexOutput {
        #|  var out: VertexOutput;
        #|  out.position = vec4<f32>(position, 0.0, 1.0);
        #|  out.color = color;
        #|  return out;
        #|}
        #|
        #|@fragment
        #|fn fs_main(@location(0) color: vec4<f32>) -> @location(0) vec4<f32> {
        #|  return color;
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(
          source=wgsl,
          label="triangle",
        ),
      )
      let info = shader.get_compilation_info()
      if info.has_errors() {
        fail("triangle shader failed: \{info.messages[0].message}")
      }
      let vertices = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=3 * 24,
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device
      .queue()
      .write_buffer(
        buffer=vertices,
        offset=0,
        data=float_bytes([
          -0.5, -0.5, 1.0, 0.0, 0.0, 1.0, 0.5, -0.5, 0.0, 1.0, 0.0, 1.0, 0.0, 0.5,
          0.0, 0.0, 1.0, 1.0,
        ]),
      )
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
            buffers=[
              @types.VertexBufferLayout::new(
                array_stride=24,
                step_mode=@types.VertexStepMode::Vertex,
                attributes=[
                  @types.VertexAttribute::new(
                    format=@types.VertexFormat::Float32x2,
                    offset=0,
                    shader_location=0,
                  ),
                  @types.VertexAttribute::new(
                    format=@types.VertexFormat::Float32x4,
                    offset=8,
                    shader_location=1,
                  ),
                ],
              ),
            ],
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=64, height=64),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = target.create_view()
      let encoder = device.create_command_encoder(label="triangle")
      let pass = encoder.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=0.0, g=0.0, b=0.0, a=0.0),
          ),
        ]),
      )
      pass.set_pipeline(pipeline~)
      pass.set_vertex_buffer(slot=0, buffer=vertices)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()]) catch {
        error => fail("metal triangle submit failed: \{error.message()}")
      }
      let bytes = backend.read_texture(
        target.id(),
        @types.Origin3d::new(),
        @types.Extent3d::new(width=64, height=64),
        0,
      )
      let texels : Array[Byte] = []
      for i in 0..<bytes.length() {
        texels.push(bytes[i])
      }
      let mut covered = 0
      let mut wrong = 0
      for y in 0..<64 {
        for x in 0..<64 {
          let inside = in_triangle(x.to_double() + 0.5, y.to_double() + 0.5)
          let pixel = texel_at(texels, y * 64 + x)
          let is_opaque = pixel[3].to_int() == 255
          if inside {
            covered = covered + 1
          }
          if inside != is_opaque {
            wrong = wrong + 1
          }
        }
      }
      assert_eq(covered, 512)
      assert_eq(wrong, 0)
      let bottom_left = texel_at(texels, 47 * 64 + 18)
      let bottom_right = texel_at(texels, 47 * 64 + 45)
      let top = texel_at(texels, 22 * 64 + 32)
      assert_true(bottom_left[0] > bottom_left[1])
      assert_true(bottom_right[1] > bottom_right[0])
      assert_true(top[2] > top[0])
      backend.close()
    }
  }
}

///|
fn u16_bytes(values : Array[Int32]) -> Bytes {
  let out : Array[Byte] = []
  for value in values {
    out.push((value & 0xff).to_byte())
    out.push(((value >> 8) & 0xff).to_byte())
  }
  Bytes::from_array(out)
}

///|
test "metal draw sampling a texture reads the uploaded texels" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let source = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::texture_binding() |
            @types.TextureUsages::copy_dst(),
        ),
      )
      let texels = Bytes::from_array([
        b'\xc8', b'\x64', b'\x32', b'\xff', b'\xc8', b'\x64', b'\x32', b'\xff', b'\xc8',
        b'\x64', b'\x32', b'\xff', b'\xc8', b'\x64', b'\x32', b'\xff',
      ])
      device
      .queue()
      .write_texture(
        destination=@types.TexelCopyTextureInfo::new(texture=source.id()),
        data=texels,
      )
      let source_view = source.create_view()
      let sampler = device.create_sampler()
      let wgsl =
        #|struct VsOut {
        #|  @builtin(position) pos: vec4<f32>,
        #|  @location(0) uv: vec2<f32>,
        #|};
        #|@group(0) @binding(0) var tex: texture_2d<f32>;
        #|@group(0) @binding(1) var smp: sampler;
        #|@vertex
        #|fn vs_main(@location(0) pos: vec2<f32>, @location(1) uv: vec2<f32>) -> VsOut {
        #|  var out: VsOut;
        #|  out.pos = vec4<f32>(pos, 0.0, 1.0);
        #|  out.uv = uv;
        #|  return out;
        #|}
        #|@fragment
        #|fn fs_main(@location(0) uv: vec2<f32>) -> @location(0) vec4<f32> {
        #|  return textureSample(tex, smp, uv);
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let quad = float_bytes([
        -1.0, -1.0, 0.0, 0.0, 1.0, -1.0, 1.0, 0.0, 1.0, 1.0, 1.0, 1.0, -1.0, -1.0,
        0.0, 0.0, 1.0, 1.0, 1.0, 1.0, -1.0, 1.0, 0.0, 1.0,
      ])
      let vertices = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=quad.length(),
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device.queue().write_buffer(buffer=vertices, offset=0, data=quad)
      let bind_layout = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::fragment(),
            kind=@types.BindingLayout::Texture(
              @types.TextureBindingLayout::new(),
            ),
          ),
          @types.BindGroupLayoutEntry::new(
            binding=1,
            visibility=@types.ShaderStages::fragment(),
            kind=@types.BindingLayout::Sampler(
              @types.SamplerBindingLayout::new(
                kind=@types.SamplerBindingType::NonFiltering,
              ),
            ),
          ),
        ]),
      )
      let bind_group = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=bind_layout.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::TextureView(source_view.id()),
          ),
          @types.BindGroupEntry::new(
            binding=1,
            resource=@types.BindingResource::Sampler(sampler.id()),
          ),
        ]),
      )
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          bind_layout.id(),
        ]),
      )
      let pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
            buffers=[
              @types.VertexBufferLayout::new(
                array_stride=16,
                step_mode=@types.VertexStepMode::Vertex,
                attributes=[
                  @types.VertexAttribute::new(
                    format=@types.VertexFormat::Float32x2,
                    offset=0,
                    shader_location=0,
                  ),
                  @types.VertexAttribute::new(
                    format=@types.VertexFormat::Float32x2,
                    offset=8,
                    shader_location=1,
                  ),
                ],
              ),
            ],
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let target_view = target.create_view()
      let encoder = device.create_command_encoder(label="sample")
      let pass = encoder.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=target_view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      pass.set_pipeline(pipeline~)
      pass.set_bind_group(index=0, bind_group~)
      pass.set_vertex_buffer(slot=0, buffer=vertices)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=6))
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()])
      let pixels = backend.texture_bytes(target.id())
      assert_eq(pixels.length(), 64)
      for i in 0..<16 {
        let base = i * 4
        assert_eq(pixels[base].to_int(), 200)
        assert_eq(pixels[base + 1].to_int(), 100)
        assert_eq(pixels[base + 2].to_int(), 50)
        assert_eq(pixels[base + 3].to_int(), 255)
      }
      backend.close()
    }
  }
}

///|
test "metal indexed, indirect and bundled draws render expected pixels" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|@vertex
        #|fn vs_main(@location(0) pos: vec2<f32>) -> @builtin(position) vec4<f32> {
        #|  return vec4<f32>(pos, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(0.0, 1.0, 0.0, 1.0);
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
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
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      // Quad vertices at indices 1..4 so base_vertex=1 is exercised.
      let vdata = float_bytes([
        0.0, 0.0, -1.0, -1.0, 1.0, -1.0, 1.0, 1.0, -1.0, 1.0,
      ])
      let vertices = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=vdata.length(),
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device.queue().write_buffer(buffer=vertices, offset=0, data=vdata)
      let idata = u16_bytes([0, 1, 2, 0, 2, 3])
      let indices = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::index() | @types.BufferUsages::copy_dst(),
        ),
      )
      device.queue().write_buffer(buffer=indices, offset=0, data=idata)
      let indirect_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=20,
          usage=@types.BufferUsages::indirect() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      // DrawIndexedIndirectArguments: indexCount=6, instanceCount=1, firstIndex=0, baseVertex=1, firstInstance=0
      device
      .queue()
      .write_buffer(
        buffer=indirect_buf,
        offset=0,
        data=u32_bytes([6, 1, 0, 1, 0]),
      )
      let target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = target.create_view()
      // 1. Indexed draw via render bundle
      let bundle_enc = device.create_render_bundle_encoder(
        descriptor=RenderBundleEncoderDescriptor::new(color_formats=[
          @types.TextureFormat::Rgba8unorm,
        ]),
      )
      bundle_enc.set_pipeline(pipeline~)
      bundle_enc.set_vertex_buffer(slot=0, buffer=vertices)
      bundle_enc.set_index_buffer(
        buffer=indices,
        format=@types.IndexFormat::Uint16,
      )
      bundle_enc.draw_indexed(
        arguments=@types.DrawIndexedArguments::new(index_count=6, base_vertex=1),
      )
      let bundle = bundle_enc.finish()
      let encoder = device.create_command_encoder(label="bundle draw")
      let pass = encoder.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      pass.execute_bundles(bundles=[bundle])
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()])
      let px1 = backend.texture_bytes(target.id())
      assert_eq(texel_at(px1, 0), texel(0, 255, 0, 255))
      assert_eq(texel_at(px1, 15), texel(0, 255, 0, 255))
      // 2. Indexed indirect draw
      let enc2 = device.create_command_encoder(label="indirect draw")
      let pass2 = enc2.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      pass2.set_pipeline(pipeline~)
      pass2.set_vertex_buffer(slot=0, buffer=vertices)
      pass2.set_index_buffer(buffer=indices, format=@types.IndexFormat::Uint16)
      pass2.draw_indexed_indirect(buffer=indirect_buf, offset=0)
      pass2.end()
      device.queue().submit(command_buffers=[enc2.finish()])
      let px2 = backend.texture_bytes(target.id())
      assert_eq(texel_at(px2, 5), texel(0, 255, 0, 255))
      backend.close()
    }
  }
}

///|
test "metal depth testing keeps the nearer fragment" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|struct VsOut {
        #|  @builtin(position) pos: vec4<f32>,
        #|  @location(0) color: vec4<f32>,
        #|};
        #|@vertex
        #|fn vs_main(@location(0) pos: vec3<f32>, @location(1) color: vec4<f32>) -> VsOut {
        #|  var out: VsOut;
        #|  out.pos = vec4<f32>(pos, 1.0);
        #|  out.color = color;
        #|  return out;
        #|}
        #|@fragment
        #|fn fs_main(@location(0) color: vec4<f32>) -> @location(0) vec4<f32> {
        #|  return color;
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
            buffers=[
              @types.VertexBufferLayout::new(
                array_stride=28,
                step_mode=@types.VertexStepMode::Vertex,
                attributes=[
                  @types.VertexAttribute::new(
                    format=@types.VertexFormat::Float32x3,
                    offset=0,
                    shader_location=0,
                  ),
                  @types.VertexAttribute::new(
                    format=@types.VertexFormat::Float32x4,
                    offset=12,
                    shader_location=1,
                  ),
                ],
              ),
            ],
          ),
          depth_stencil=@types.DepthStencilState::new(
            format=@types.TextureFormat::Depth32float,
            depth_write_enabled=true,
            depth_compare=@types.CompareFunction::Less,
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      // Draw near green triangle (z = 0.2) FIRST, then far red triangle (z = 0.8) SECOND.
      // Depth test (Less) must reject the red triangle.
      let verts = float_bytes([
        -1.0, -1.0, 0.2, 0.0, 1.0, 0.0, 1.0, 3.0, -1.0, 0.2, 0.0, 1.0, 0.0, 1.0,
        -1.0, 3.0, 0.2, 0.0, 1.0, 0.0, 1.0, -1.0, -1.0, 0.8, 1.0, 0.0, 0.0, 1.0,
        3.0, -1.0, 0.8, 1.0, 0.0, 0.0, 1.0, -1.0, 3.0, 0.8, 1.0, 0.0, 0.0, 1.0,
      ])
      let vbuf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=verts.length(),
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device.queue().write_buffer(buffer=vbuf, offset=0, data=verts)
      let color_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let depth_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Depth32float,
          usage=@types.TextureUsages::render_attachment(),
        ),
      )
      let color_view = color_tex.create_view()
      let depth_view = depth_tex.create_view()
      let encoder = device.create_command_encoder(label="depth")
      let pass = encoder.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(
          color_attachments=[
            @types.ColorAttachment::new(
              view=color_view.id(),
              load_op=@types.LoadOp::Clear,
              clear_value=@types.Color::black(),
            ),
          ],
          depth_stencil_attachment=@types.DepthStencilAttachment::new(
            view=depth_view.id(),
            depth_load_op=@types.LoadOp::Clear,
            depth_clear_value=1.0,
            depth_store=@types.StoreOp::Store,
          ),
        ),
      )
      pass.set_pipeline(pipeline~)
      pass.set_vertex_buffer(slot=0, buffer=vbuf)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=6))
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()])
      let px = backend.texture_bytes(color_tex.id())
      assert_eq(texel_at(px, 0), texel(0, 255, 0, 255))
      assert_eq(texel_at(px, 10), texel(0, 255, 0, 255))
      backend.close()
    }
  }
}

///|
test "metal stencil test masks draws by stencil reference" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|@vertex
        #|fn vs_main(@location(0) pos: vec2<f32>) -> @builtin(position) vec4<f32> {
        #|  return vec4<f32>(pos, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_blue() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(0.0, 0.0, 1.0, 1.0);
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let vstate = @types.VertexState::new(
        shader=shader.id(),
        entry_point="vs_main",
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
      )
      // Pipeline 1 writes stencil=ref on left half, no color write
      let write_face = @types.StencilFaceState::new(
        compare=@types.CompareFunction::Always,
        pass_op=@types.StencilOperation::Replace,
      )
      let mask_pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=vstate,
          depth_stencil=@types.DepthStencilState::new(
            format=@types.TextureFormat::Depth24plusStencil8,
            stencil=@types.StencilState::new(front=write_face, back=write_face),
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_blue",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
                write_mask=@types.ColorWrites::none(),
              ),
            ],
          ),
        ),
      )
      // Pipeline 2 draws blue only where stencil == ref
      let test_face = @types.StencilFaceState::new(
        compare=@types.CompareFunction::Equal,
      )
      let draw_pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=vstate,
          depth_stencil=@types.DepthStencilState::new(
            format=@types.TextureFormat::Depth24plusStencil8,
            stencil=@types.StencilState::new(front=test_face, back=test_face),
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_blue",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      // Left half quad + full screen quad
      let verts = float_bytes([
        -1.0, -1.0, 0.0, -1.0, 0.0, 1.0, -1.0, -1.0, 0.0, 1.0, -1.0, 1.0, -1.0, -1.0,
        1.0, -1.0, 1.0, 1.0, -1.0, -1.0, 1.0, 1.0, -1.0, 1.0,
      ])
      let vbuf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=verts.length(),
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device.queue().write_buffer(buffer=vbuf, offset=0, data=verts)
      let color_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let ds_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Depth24plusStencil8,
          usage=@types.TextureUsages::render_attachment(),
        ),
      )
      let encoder = device.create_command_encoder(label="stencil")
      let pass = encoder.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(
          color_attachments=[
            @types.ColorAttachment::new(
              view=color_tex.create_view().id(),
              load_op=@types.LoadOp::Clear,
              clear_value=@types.Color::black(),
            ),
          ],
          depth_stencil_attachment=@types.DepthStencilAttachment::new(
            view=ds_tex.create_view().id(),
            depth_load_op=@types.LoadOp::Clear,
            depth_clear_value=1.0,
            stencil_load_op=@types.LoadOp::Clear,
            stencil_clear_value=0,
          ),
        ),
      )
      pass.set_vertex_buffer(slot=0, buffer=vbuf)
      pass.set_stencil_reference(reference=7)
      pass.set_pipeline(pipeline=mask_pipeline)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=6))
      pass.set_pipeline(pipeline=draw_pipeline)
      pass.draw(
        arguments=@types.DrawArguments::new(vertex_count=6, first_vertex=6),
      )
      pass.end()
      device.queue().submit(command_buffers=[encoder.finish()])
      let px = backend.texture_bytes(color_tex.id())
      // Left pixels (x=0,1) should be blue; right pixels (x=2,3) remain black.
      assert_eq(texel_at(px, 0), texel(0, 0, 255, 255))
      assert_eq(texel_at(px, 1), texel(0, 0, 255, 255))
      assert_eq(texel_at(px, 2), texel(0, 0, 0, 255))
      assert_eq(texel_at(px, 3), texel(0, 0, 0, 255))
      backend.close()
    }
  }
}

///|
test "metal blending, cull mode, viewport and scissor match WebGPU" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|@vertex
        #|fn vs_main(@location(0) pos: vec2<f32>) -> @builtin(position) vec4<f32> {
        #|  return vec4<f32>(pos, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(1.0, 0.0, 0.0, 0.5);
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let vstate = @types.VertexState::new(
        shader=shader.id(),
        entry_point="vs_main",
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
      )
      let blend_pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=vstate,
          primitive=@types.PrimitiveState::new(
            front_face=@types.FrontFace::Ccw,
            cull_mode=@types.CullMode::Back,
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
                blend=@types.BlendState::new(
                  color=@types.BlendComponent::new(
                    src_factor=@types.BlendFactor::Constant,
                    dst_factor=@types.BlendFactor::OneMinusConstant,
                    operation=@types.BlendOperation::Add,
                  ),
                  alpha=@types.BlendComponent::new(
                    src_factor=@types.BlendFactor::One,
                    dst_factor=@types.BlendFactor::Zero,
                    operation=@types.BlendOperation::Add,
                  ),
                ),
              ),
            ],
          ),
        ),
      )
      // CCW fullscreen triangle (kept by Back cull) + CW fullscreen triangle (culled by Back cull)
      let verts = float_bytes([
        -1.0, -1.0, 3.0, -1.0, -1.0, 3.0, -1.0, -1.0, -1.0, 3.0, 3.0, -1.0,
      ])
      let vbuf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=verts.length(),
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device.queue().write_buffer(buffer=vbuf, offset=0, data=verts)
      let target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = target.create_view()
      // Draw 1: CCW with scissor (0,0,2,2) and blend constant 0.5 over blue (0,0,1,1) -> (128, 0, 128, 128)
      let enc = device.create_command_encoder(label="blend-cull")
      let pass = enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=0.0, g=0.0, b=1.0, a=1.0),
          ),
        ]),
      )
      pass.set_pipeline(pipeline=blend_pipeline)
      pass.set_vertex_buffer(slot=0, buffer=vbuf)
      pass.set_viewport(
        x=0.0,
        y=0.0,
        width=4.0,
        height=4.0,
        min_depth=0.0,
        max_depth=1.0,
      )
      pass.set_scissor_rect(x=0, y=0, width=2, height=2)
      pass.set_blend_constant(
        color=@types.Color::new(r=0.5, g=0.5, b=0.5, a=0.5),
      )
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      // Draw 2: CW triangle over full scissor -> must be back-face culled!
      pass.set_scissor_rect(x=0, y=0, width=4, height=4)
      pass.draw(
        arguments=@types.DrawArguments::new(vertex_count=3, first_vertex=3),
      )
      pass.end()
      device.queue().submit(command_buffers=[enc.finish()])
      let px = backend.texture_bytes(target.id())
      // Inside scissor (0,0): blended red+blue ~ (128, 0, 128)
      let inside = texel_at(px, 0)
      assert_true(inside[0].to_int() >= 126 && inside[0].to_int() <= 129)
      assert_eq(inside[1].to_int(), 0)
      assert_true(inside[2].to_int() >= 126 && inside[2].to_int() <= 129)
      // Outside scissor (3,3): untouched clear blue (CW triangle was culled!)
      assert_eq(texel_at(px, 15), texel(0, 0, 255, 255))
      backend.close()
    }
  }
}

///|
test "metal 4x multisample pass resolves into a single-sample texture" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|@vertex
        #|fn vs_main(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
        #|  var x = -1.0;
        #|  var y = -1.0;
        #|  if (idx == 1u) { x = 3.0; }
        #|  if (idx == 2u) { y = 3.0; }
        #|  return vec4<f32>(x, y, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(0.2, 0.8, 0.4, 1.0);
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
          ),
          multisample=@types.MultisampleState::new(count=4),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let msaa = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          sample_count=4,
          usage=@types.TextureUsages::render_attachment(),
        ),
      )
      let resolved = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let enc = device.create_command_encoder(label="msaa")
      let pass = enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=msaa.create_view().id(),
            resolve_target=resolved.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
            store=@types.StoreOp::Discard,
          ),
        ]),
      )
      pass.set_pipeline(pipeline~)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      pass.end()
      device.queue().submit(command_buffers=[enc.finish()])
      let px = backend.texture_bytes(resolved.id())
      assert_eq(texel_at(px, 0), texel(51, 204, 102, 255))
      assert_eq(texel_at(px, 15), texel(51, 204, 102, 255))
      backend.close()
    }
  }
}

///|
test "metal multi-group bindings, dynamic offsets, storage textures and workgroup barriers" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      // Compute shader using group 0 (dynamic uniform + storage buffer),
      // group 1 (storage texture write), and var<workgroup> + workgroupBarrier.
      let wgsl =
        #|struct Params { addend: u32, _p0: u32, _p1: u32, _p2: u32 };
        #|@group(0) @binding(0) var<uniform> params: Params;
        #|@group(0) @binding(1) var<storage, read_write> outp: array<u32>;
        #|@group(1) @binding(0) var img: texture_storage_2d<rgba8unorm, write>;
        #|var<workgroup> scratch: array<u32, 4>;
        #|@compute @workgroup_size(4)
        #|fn main(@builtin(local_invocation_index) idx: u32) {
        #|  scratch[idx] = idx * 10u + params.addend;
        #|  workgroupBarrier();
        #|  outp[idx] = scratch[3u - idx];
        #|  textureStore(img, vec2<i32>(i32(idx), 0), vec4<f32>(1.0, 0.5, 0.25, 1.0));
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      let info = shader.get_compilation_info()
      if info.has_errors() {
        fail("multi-group compute shader failed: \{info.messages[0].message}")
      }
      let uniform_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=512,
          usage=@types.BufferUsages::uniform() | @types.BufferUsages::copy_dst(),
        ),
      )
      // Slot 0 (offset 0): addend = 1; Slot 1 (offset 256): addend = 5
      device
      .queue()
      .write_buffer(buffer=uniform_buf, offset=0, data=u32_bytes([1, 0, 0, 0]))
      device
      .queue()
      .write_buffer(
        buffer=uniform_buf,
        offset=256,
        data=u32_bytes([5, 0, 0, 0]),
      )
      let out_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_src(),
        ),
      )
      let storage_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=1),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::storage_binding() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let indirect_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=12,
          usage=@types.BufferUsages::indirect() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      device
      .queue()
      .write_buffer(buffer=indirect_buf, offset=0, data=u32_bytes([1, 1, 1]))
      let bgl0 = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Uniform,
                has_dynamic_offset=true,
              ),
            ),
          ),
          @types.BindGroupLayoutEntry::new(
            binding=1,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Storage,
              ),
            ),
          ),
        ]),
      )
      let bgl1 = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::StorageTexture(
              @types.StorageTextureBindingLayout::new(
                format=@types.TextureFormat::Rgba8unorm,
                access=@types.StorageTextureAccess::WriteOnly,
              ),
            ),
          ),
        ]),
      )
      let playout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          bgl0.id(),
          bgl1.id(),
        ]),
      )
      let pipeline = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=shader.id(),
          entry_point="main",
          layout=playout.id(),
        ),
      )
      let bg0 = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=bgl0.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=uniform_buf.id(), size=16),
            ),
          ),
          @types.BindGroupEntry::new(
            binding=1,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=out_buf.id(), size=16),
            ),
          ),
        ]),
      )
      let bg1 = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=bgl1.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::TextureView(
              storage_tex.create_view().id(),
            ),
          ),
        ]),
      )
      let enc = device.create_command_encoder(label="multi-group")
      let pass = enc.begin_compute_pass()
      pass.set_pipeline(pipeline~)
      pass.set_bind_group(index=0, bind_group=bg0, dynamic_offsets=[256])
      pass.set_bind_group(index=1, bind_group=bg1)
      pass.dispatch_workgroups_indirect(buffer=indirect_buf, offset=0)
      pass.end()
      device.queue().submit(command_buffers=[enc.finish()])
      let out = backend.buffer_bytes(out_buf.id())
      // Reversed scratch[3 - idx] with addend=5 -> [35, 25, 15, 5]
      assert_eq(read_u32_le(out, 0), 35)
      assert_eq(read_u32_le(out, 1), 25)
      assert_eq(read_u32_le(out, 2), 15)
      assert_eq(read_u32_le(out, 3), 5)
      let texels = backend.texture_bytes(storage_tex.id())
      for x in 0..<4 {
        let px = texel_at(texels, x)
        assert_eq(px[0].to_int(), 255)
        assert_true(px[1].to_int() >= 127 && px[1].to_int() <= 128)
        assert_true(px[2].to_int() >= 63 && px[2].to_int() <= 64)
        assert_eq(px[3].to_int(), 255)
      }
      backend.close()
    }
  }
}

///|
test "metal shader compilation errors report diagnostics instead of panicking" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let bad_wgsl = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(
          source="fn broken( { not valid wgsl",
        ),
      )
      assert_true(bad_wgsl.get_compilation_info().has_errors())
      let spirv = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::spirv(
          words=@shaders.triangle_vertex,
        ),
      )
      let spirv_info = spirv.get_compilation_info()
      assert_true(spirv_info.has_errors())
      assert_true(spirv_info.messages[0].message.contains("SPIR-V"))
      backend.close()
    }
  }
}

///|
#cfg(target="native")
fn metal_window_live_enabled() -> Bool {
  @env.get_env_var("MOONWGPU_METAL_SURFACE_LIVE") is Some(_)
}

///|
#cfg(not(target="native"))
fn metal_window_live_enabled() -> Bool {
  false
}

///|
test "metal CAMetalLayer surface renders triangles across multiple frames and recycles drawables" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let surface = backend.create_layer_surface(
        width=64,
        height=64,
        scale=1.0,
        maximum_drawable_count=3,
        label="headless CAMetalLayer",
      )
      assert_eq(surface.maximum_drawable_count(), 3)
      assert_eq(surface.scale(), 1.0)
      let canvas = CanvasContext::new(surface~)
      let caps = canvas.capabilities()
      assert_true(caps.formats.contains(@types.TextureFormat::Bgra8unorm))
      assert_true(caps.formats.contains(@types.TextureFormat::Bgra8unormSrgb))
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Bgra8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
          color_space=@types.PredefinedColorSpace::DisplayP3,
          alpha_mode=@types.CanvasAlphaMode::Opaque,
        ),
      )
      let wgsl =
        #|@vertex
        #|fn vs_main(@location(0) pos: vec2<f32>) -> @builtin(position) vec4<f32> {
        #|  return vec4<f32>(pos, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(1.0, 0.5, 0.25, 1.0);
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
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
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Bgra8unorm,
              ),
            ],
          ),
        ),
      )
      let vbuf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=24,
          usage=@types.BufferUsages::vertex() | @types.BufferUsages::copy_dst(),
        ),
      )
      device
      .queue()
      .write_buffer(
        buffer=vbuf,
        offset=0,
        data=float_bytes([-0.5, -0.5, 0.5, -0.5, 0.0, 0.5]),
      )
      // Render 8 consecutive frames (> maximumDrawableCount=3) to prove drawables recycle.
      for frame_idx in 0..<8 {
        let frame = canvas.get_current_texture()
        assert_eq(frame.width(), 64)
        assert_eq(frame.height(), 64)
        let view = frame.create_view()
        let enc = device.create_command_encoder(label="surface frame")
        let pass = enc.begin_render_pass(
          descriptor=@types.RenderPassDescriptor::new(color_attachments=[
            @types.ColorAttachment::new(
              view=view.id(),
              load_op=@types.LoadOp::Clear,
              clear_value=@types.Color::new(r=0.0, g=0.0, b=0.0, a=1.0),
            ),
          ]),
        )
        pass.set_pipeline(pipeline~)
        pass.set_vertex_buffer(slot=0, buffer=vbuf)
        pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
        pass.end()
        device.queue().submit(command_buffers=[enc.finish()])
        if frame_idx == 0 || frame_idx == 7 {
          // Read back BGRA pixels directly from the CAMetalDrawable texture!
          let pixels = backend.texture_bytes(frame.id())
          assert_eq(pixels.length(), 64 * 64 * 4)
          // Center of triangle (32, 32): BGRA order -> B=64, G=128, R=255, A=255
          let center = texel_at(pixels, 32 * 64 + 32)
          assert_true(center[0].to_int() >= 63 && center[0].to_int() <= 64)
          assert_true(center[1].to_int() >= 127 && center[1].to_int() <= 128)
          assert_eq(center[2].to_int(), 255)
          assert_eq(center[3].to_int(), 255)
          // Corner (0, 0) outside triangle: black clear
          assert_eq(texel_at(pixels, 0), texel(0, 0, 0, 255))
        }
        canvas.present(texture=frame)
        device.queue().on_submitted_work_done()
      }
      canvas.unconfigure()
      surface.close()
      backend.close()
    }
  }
}

///|
test "metal CAMetalLayer surface handles Retina scale, resize, occlusion and lifecycle errors" {
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let surface = backend.create_layer_surface(
        width=32,
        height=16,
        scale=2.0,
        maximum_drawable_count=2,
        label="retina surface",
      )
      assert_eq(surface.maximum_drawable_count(), 2)
      assert_eq(surface.size().width, 64)
      assert_eq(surface.size().height, 32)
      let canvas = CanvasContext::new(surface~)
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Bgra8unormSrgb,
          usage=@types.TextureUsages::render_attachment(),
          alpha_mode=@types.CanvasAlphaMode::Premultiplied,
        ),
      )
      // Acquire and present one frame, then refuse double-present
      let f1 = canvas.get_current_texture()
      assert_eq(f1.width(), 64)
      assert_eq(f1.height(), 32)
      canvas.present(texture=f1)
      let double_present_refused = try {
        canvas.present(texture=f1)
        false
      } catch {
        _ => true
      }
      assert_true(double_present_refused)
      // Occluded / invisible surface fails immediately instead of blocking
      surface.set_visible(false)
      let occluded_refused = try {
        canvas.get_current_texture() |> ignore
        false
      } catch {
        _ => true
      }
      assert_true(occluded_refused)
      surface.set_visible(true)
      // Resize to 0x0 is refused cleanly
      surface.resize(width=0, height=0)
      let zero_refused = try {
        canvas.get_current_texture() |> ignore
        false
      } catch {
        _ => true
      }
      assert_true(zero_refused)
      // Resize to new non-zero size -> direct acquire reports suboptimal=true
      surface.resize(width=48, height=24, scale=2.0)
      let raw_frame = surface.acquire()
      assert_true(raw_frame.suboptimal)
      surface.unconfigure()
      // Reconfigure at new size -> acquires cleanly at 96x48
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Bgra8unorm,
        ),
      )
      let f2 = canvas.get_current_texture()
      assert_eq(f2.width(), 96)
      assert_eq(f2.height(), 48)
      // Destroying frame without present refuses subsequent present and cleans up on unconfigure
      f2.destroy()
      let destroyed_refused = try {
        canvas.present(texture=f2)
        false
      } catch {
        _ => true
      }
      assert_true(destroyed_refused)
      canvas.unconfigure()
      surface.close()
      backend.close()
    }
  }
}

///|
test "metal native window surface renders and presents frames on macOS" {
  if !metal_window_live_enabled() {
    return
  }
  match metal_device_for_test() {
    None => return
    Some((backend, device)) => {
      let surface = backend.create_window_surface(
        width=240,
        height=180,
        title="moonwgpu metal smoke",
      )
      assert_true(surface.is_open())
      let canvas = CanvasContext::new(surface~)
      canvas.configure(
        device~,
        configuration=@types.SurfaceConfiguration::new(
          format=@types.TextureFormat::Bgra8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      for i in 0..<4 {
        surface.poll_events() |> ignore
        let frame = canvas.get_current_texture()
        let view = frame.create_view()
        let enc = device.create_command_encoder(label="window frame")
        let pass = enc.begin_render_pass(
          descriptor=@types.RenderPassDescriptor::new(color_attachments=[
            @types.ColorAttachment::new(
              view=view.id(),
              load_op=@types.LoadOp::Clear,
              clear_value=@types.Color::new(
                r=0.1 * i.to_double(),
                g=0.4,
                b=0.8,
                a=1.0,
              ),
            ),
          ]),
        )
        pass.end()
        device.queue().submit(command_buffers=[enc.finish()])
        canvas.present(texture=frame)
        device.queue().on_submitted_work_done()
      }
      canvas.unconfigure()
      surface.close()
      backend.close()
    }
  }
}

///|
fn read_u64_le(bytes : Array[Byte], index : Int32) -> UInt64 {
  let base = index * 8
  let mut v = 0UL
  for i in 0..<8 {
    v = v | (bytes[base + i].to_int().to_uint64() << (i * 8))
  }
  v
}

///|
fn metal_device_with_features(
  required : @types.Features,
) -> (@metal.Backend, Adapter, Device)? raise {
  let backend = @metal.open()
  if !backend.available() {
    if metal_live_required() {
      fail(
        "MOONWGPU_METAL_LIVE is set but no Metal device is available: \{backend.reason()}",
      )
    }
    return None
  }
  let adapter = Instance::new(backend~).request_adapter()
  let device = adapter.request_device(
    descriptor=DeviceDescriptor::new(required_features=required),
  )
  Some((backend, adapter, device))
}

///|
test "metal compressed texture formats gate on features and round-trip bytes" {
  match metal_device_for_test() {
    None => return
    Some((backend, plain_device)) => {
      let adapter = Instance::new(backend~).request_adapter()
      let avail = adapter.features()
      // Negative: without TextureCompressionBc enabled on device, BC1 is refused.
      let bc_refused = try {
        plain_device.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=4, height=4),
            format=@types.TextureFormat::Bc1RgbaUnorm,
            usage=@types.TextureUsages::copy_dst() |
              @types.TextureUsages::copy_src(),
          ),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.MissingFeature, ..) => true
        _ => false
      }
      assert_true(bc_refused)
      // Negative: unadvertised feature DualSourceBlending is refused at request_device.
      let dual_refused = try {
        adapter.request_device(
          descriptor=DeviceDescriptor::new(
            required_features=@types.Features::of(
              @types.FeatureName::DualSourceBlending,
            ),
          ),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.MissingFeature, ..) => true
        _ => false
      }
      assert_true(dual_refused)
      // Positive: BC1 when hardware supports BC
      if avail.contains(@types.FeatureName::TextureCompressionBc) {
        let dev = adapter.request_device(
          descriptor=DeviceDescriptor::new(
            required_features=@types.Features::of(
              @types.FeatureName::TextureCompressionBc,
            ),
          ),
        )
        let bc1 = dev.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=4, height=4),
            format=@types.TextureFormat::Bc1RgbaUnorm,
            usage=@types.TextureUsages::copy_dst() |
              @types.TextureUsages::copy_src() |
              @types.TextureUsages::texture_binding(),
          ),
        )
        let block8 = b"\x11\x22\x33\x44\x55\x66\x77\x88"
        dev
        .queue()
        .write_texture(
          destination=@types.TexelCopyTextureInfo::new(texture=bc1.id()),
          data=block8,
        )
        let rb = backend.texture_bytes(bc1.id())
        assert_eq(rb.length(), 8)
        assert_eq(rb[0], b'\x11')
        assert_eq(rb[7], b'\x88')
      }
      // Positive: ETC2 & ASTC on Apple Silicon (Apple2+)
      if avail.contains(@types.FeatureName::TextureCompressionEtc2) &&
        avail.contains(@types.FeatureName::TextureCompressionAstc) {
        let dev = adapter.request_device(
          descriptor=DeviceDescriptor::new(
            required_features=@types.Features::of(
                @types.FeatureName::TextureCompressionEtc2,
              ) |
              @types.Features::of(@types.FeatureName::TextureCompressionAstc),
          ),
        )
        let etc2 = dev.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=4, height=4),
            format=@types.TextureFormat::Etc2Rgb8unorm,
            usage=@types.TextureUsages::copy_dst() |
              @types.TextureUsages::copy_src(),
          ),
        )
        dev
        .queue()
        .write_texture(
          destination=@types.TexelCopyTextureInfo::new(texture=etc2.id()),
          data=b"\xa1\xb2\xc3\xd4\xe5\xf6\x07\x18",
        )
        let rb_etc = backend.texture_bytes(etc2.id())
        assert_eq(rb_etc.length(), 8)
        assert_eq(rb_etc[0], b'\xa1')
        let astc = dev.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=4, height=4),
            format=@types.TextureFormat::Astc4x4Unorm,
            usage=@types.TextureUsages::copy_dst() |
              @types.TextureUsages::copy_src(),
          ),
        )
        dev
        .queue()
        .write_texture(
          destination=@types.TexelCopyTextureInfo::new(texture=astc.id()),
          data=b"\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x10",
        )
        let rb_astc = backend.texture_bytes(astc.id())
        assert_eq(rb_astc.length(), 16)
        assert_eq(rb_astc[15], b'\x10')
      }
      backend.close()
    }
  }
}

///|
test "metal timestamp and occlusion queries resolve GPU results and gate on feature" {
  match metal_device_for_test() {
    None => return
    Some((backend, plain_device)) => {
      let adapter = Instance::new(backend~).request_adapter()
      // Negative: timestamp query set refused without TimestampQuery feature.
      let ts_refused = try {
        plain_device.create_query_set(
          descriptor=@types.QuerySetDescriptor::new(
            kind=@types.QueryType::Timestamp,
            count=2,
          ),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.MissingFeature, ..) => true
        _ => false
      }
      assert_true(ts_refused)

      // Positive: Occlusion query (core WebGPU) — query 0 sees visible triangle, query 1 is scissored out.
      let occ_qs = plain_device.create_query_set(
        descriptor=@types.QuerySetDescriptor::new(
          kind=@types.QueryType::Occlusion,
          count=2,
        ),
      )
      let occ_dst = plain_device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::query_resolve() |
            @types.BufferUsages::copy_src(),
        ),
      )
      let wgsl =
        #|@vertex
        #|fn vs_main(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
        #|  var x = -1.0;
        #|  var y = -1.0;
        #|  if (idx == 1u) { x = 3.0; }
        #|  if (idx == 2u) { y = 3.0; }
        #|  return vec4<f32>(x, y, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(1.0, 1.0, 1.0, 1.0);
        #|}
      let shader = plain_device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let layout = plain_device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let pipeline = plain_device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=layout.id(),
          vertex=@types.VertexState::new(
            shader=shader.id(),
            entry_point="vs_main",
          ),
          fragment=@types.FragmentState::new(
            shader=shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let target = plain_device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=8, height=8),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment(),
        ),
      )
      let enc = plain_device.create_command_encoder(label="occlusion")
      let pass = enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(
          color_attachments=[
            @types.ColorAttachment::new(
              view=target.create_view().id(),
              load_op=@types.LoadOp::Clear,
              clear_value=@types.Color::black(),
            ),
          ],
          occlusion_query_set=occ_qs.id(),
        ),
      )
      pass.set_pipeline(pipeline~)
      pass.begin_occlusion_query(query_index=0)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      pass.end_occlusion_query()
      pass.set_scissor_rect(x=0, y=0, width=0, height=0)
      pass.begin_occlusion_query(query_index=1)
      pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      pass.end_occlusion_query()
      pass.end()
      enc.resolve_query_set(
        query_set=occ_qs,
        first_query=0,
        query_count=2,
        destination=occ_dst,
        destination_offset=0,
      )
      plain_device.queue().submit(command_buffers=[enc.finish()])
      let occ_bytes = backend.buffer_bytes(occ_dst.id())
      assert_true(read_u64_le(occ_bytes, 0) > 0UL)
      assert_eq(read_u64_le(occ_bytes, 1), 0UL)

      // Positive: Timestamp queries on compute pass when supported by hardware.
      if adapter.features().contains(@types.FeatureName::TimestampQuery) {
        let ts_dev = adapter.request_device(
          descriptor=DeviceDescriptor::new(
            required_features=@types.Features::of(
              @types.FeatureName::TimestampQuery,
            ),
          ),
        )
        let ts_qs = ts_dev.create_query_set(
          descriptor=@types.QuerySetDescriptor::new(
            kind=@types.QueryType::Timestamp,
            count=2,
          ),
        )
        let ts_dst = ts_dev.create_buffer(
          descriptor=@types.BufferDescriptor::new(
            size=16,
            usage=@types.BufferUsages::query_resolve() |
              @types.BufferUsages::copy_src(),
          ),
        )
        let comp_wgsl =
          #|@group(0) @binding(0) var<storage, read_write> outp: array<u32>;
          #|@compute @workgroup_size(4)
          #|fn main(@builtin(global_invocation_id) id: vec3<u32>) {
          #|  outp[id.x] = id.x + 1u;
          #|}
        let cshader = ts_dev.create_shader_module(
          descriptor=@types.ShaderModuleDescriptor::wgsl(source=comp_wgsl),
        )
        assert_false(cshader.get_compilation_info().has_errors())
        let cbuf = ts_dev.create_buffer(
          descriptor=@types.BufferDescriptor::new(
            size=16,
            usage=@types.BufferUsages::storage(),
          ),
        )
        let bgl = ts_dev.create_bind_group_layout(
          descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
            @types.BindGroupLayoutEntry::new(
              binding=0,
              visibility=@types.ShaderStages::compute(),
              kind=@types.BindingLayout::Buffer(
                @types.BufferBindingLayout::new(
                  kind=@types.BufferBindingType::Storage,
                ),
              ),
            ),
          ]),
        )
        let pl = ts_dev.create_pipeline_layout(
          descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
            bgl.id(),
          ]),
        )
        let cpipe = ts_dev.create_compute_pipeline(
          descriptor=@types.ComputePipelineDescriptor::new(
            shader=cshader.id(),
            entry_point="main",
            layout=pl.id(),
          ),
        )
        let bg = ts_dev.create_bind_group(
          descriptor=@types.BindGroupDescriptor::new(layout=bgl.id(), entries=[
            @types.BindGroupEntry::new(
              binding=0,
              resource=@types.BindingResource::Buffer(
                @types.BufferBinding::new(buffer=cbuf.id(), size=16),
              ),
            ),
          ]),
        )
        let cenc = ts_dev.create_command_encoder(label="timestamps")
        let cpass = cenc.begin_compute_pass(
          descriptor=@types.ComputePassDescriptor::new(
            timestamp_writes=@types.PassTimestampWrites::new(
              query_set=ts_qs.id(),
              beginning_of_pass_write_index=0,
              end_of_pass_write_index=1,
            ),
          ),
        )
        cpass.set_pipeline(pipeline=cpipe)
        cpass.set_bind_group(index=0, bind_group=bg)
        cpass.dispatch_workgroups(arguments=@types.DispatchArguments::new(x=1))
        cpass.end()
        cenc.resolve_query_set(
          query_set=ts_qs,
          first_query=0,
          query_count=2,
          destination=ts_dst,
          destination_offset=0,
        )
        ts_dev.queue().submit(command_buffers=[cenc.finish()])
        let ts_bytes = backend.buffer_bytes(ts_dst.id())
        let t0 = read_u64_le(ts_bytes, 0)
        let t1 = read_u64_le(ts_bytes, 1)
        assert_true(t0 > 0UL)
        assert_true(t1 >= t0)
      }
      backend.close()
    }
  }
}

///|
test "metal optional features: swizzle, rg11b10ufloat, bgra8 storage, depth-clip-control, f16 and subgroups" {
  let needed = @types.Features::of(@types.FeatureName::DepthClipControl) |
    @types.Features::of(@types.FeatureName::Depth32floatStencil8) |
    @types.Features::of(@types.FeatureName::Rg11b10ufloatRenderable) |
    @types.Features::of(@types.FeatureName::Bgra8unormStorage) |
    @types.Features::of(@types.FeatureName::TextureComponentSwizzle) |
    @types.Features::of(@types.FeatureName::ShaderF16) |
    @types.Features::of(@types.FeatureName::Subgroups) |
    @types.Features::of(@types.FeatureName::IndirectFirstInstance) |
    @types.Features::of(@types.FeatureName::ClipDistances) |
    @types.Features::of(@types.FeatureName::PrimitiveIndex) |
    @types.Features::of(@types.FeatureName::Float32Blendable)
  match metal_device_with_features(needed) {
    None => return
    Some((backend, adapter, device)) => {
      // Negative checks on a plain device without features
      let plain = adapter.request_device()
      let swizzle_refused = try {
        let t = plain.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=2, height=2),
            format=@types.TextureFormat::Rgba8unorm,
            usage=@types.TextureUsages::texture_binding(),
          ),
        )
        t.create_view(
          descriptor=@types.TextureViewDescriptor::new(swizzle="bgra"),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.MissingFeature, ..) => true
        _ => false
      }
      assert_true(swizzle_refused)
      let rg11_refused = try {
        plain.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=2, height=2),
            format=@types.TextureFormat::Rg11b10ufloat,
            usage=@types.TextureUsages::render_attachment(),
          ),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.MissingFeature, ..) => true
        _ => false
      }
      assert_true(rg11_refused)
      let bgra_storage_refused = try {
        plain.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=2, height=2),
            format=@types.TextureFormat::Bgra8unorm,
            usage=@types.TextureUsages::storage_binding(),
          ),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.InvalidTextureUsage, ..) => true
        _ => false
      }
      assert_true(bgra_storage_refused)
      let depth32_refused = try {
        plain.create_texture(
          descriptor=@types.TextureDescriptor::new(
            size=@types.Extent3d::new(width=4, height=4),
            format=@types.TextureFormat::Depth32floatStencil8,
            usage=@types.TextureUsages::render_attachment(),
          ),
        )
        |> ignore
        false
      } catch {
        @core.Refused::Validation(kind=@types.MissingFeature, ..) => true
        _ => false
      }
      assert_true(depth32_refused)
      let f16_wgsl =
        #|enable f16;
        #|@compute @workgroup_size(1)
        #|fn main() {
        #|  let value: f16 = 1.0h;
        #|}
      let f16_refused = plain.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=f16_wgsl),
      )
      assert_true(f16_refused.get_compilation_info().has_errors())
      let subgroups_wgsl =
        #|enable subgroups;
        #|@compute @workgroup_size(1)
        #|fn main() {
        #|  let value = subgroupAdd(1u);
        #|}
      let subgroups_refused = plain.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=subgroups_wgsl),
      )
      assert_true(subgroups_refused.get_compilation_info().has_errors())
      let clip_wgsl =
        #|enable clip_distances;
        #|struct VertexOut {
        #|  @builtin(position) position: vec4<f32>,
        #|  @builtin(clip_distances) clip: array<f32, 1>,
        #|}
        #|@vertex
        #|fn main() -> VertexOut {
        #|  var out: VertexOut;
        #|  out.position = vec4<f32>(0.0, 0.0, 0.0, 1.0);
        #|  out.clip[0] = 0.5;
        #|  return out;
        #|}
      let clip_refused = plain.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=clip_wgsl),
      )
      assert_true(clip_refused.get_compilation_info().has_errors())
      let clip_enabled_wgsl =
        #|enable clip_distances;
        #|struct VertexOut {
        #|  @builtin(position) position: vec4<f32>,
        #|  @builtin(clip_distances) clip: array<f32, 1>,
        #|}
        #|@vertex
        #|fn vs(@builtin(vertex_index) idx: u32) -> VertexOut {
        #|  var x = -1.0;
        #|  var y = -1.0;
        #|  if (idx == 1u) { x = 3.0; }
        #|  if (idx == 2u) { y = 3.0; }
        #|  var out: VertexOut;
        #|  out.position = vec4<f32>(x, y, 0.0, 1.0);
        #|  out.clip[0] = -1.0;
        #|  return out;
        #|}
        #|@fragment
        #|fn fs() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(1.0, 0.0, 0.0, 1.0);
        #|}
      let clip_shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=clip_enabled_wgsl),
      )
      assert_false(clip_shader.get_compilation_info().has_errors())
      let primitive_wgsl =
        #|@vertex
        #|fn vs(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
        #|  var x = -1.0;
        #|  var y = -1.0;
        #|  if (idx == 1u) { x = 3.0; }
        #|  if (idx == 2u) { y = 3.0; }
        #|  return vec4<f32>(x, y, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs(@builtin(primitive_index) idx: u32) -> @location(0) vec4<f32> {
        #|  return vec4<f32>(f32(idx + 1u) / 4.0, 0.0, 0.0, 1.0);
        #|}
      let primitive_shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=primitive_wgsl),
      )
      assert_false(primitive_shader.get_compilation_info().has_errors())
      let float_blend_wgsl =
        #|@vertex
        #|fn vs(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
        #|  var x = -1.0;
        #|  var y = -1.0;
        #|  if (idx == 1u) { x = 3.0; }
        #|  if (idx == 2u) { y = 3.0; }
        #|  return vec4<f32>(x, y, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(0.5, 0.25, 0.125, 1.0);
        #|}
      let float_blend_shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=float_blend_wgsl),
      )
      assert_false(float_blend_shader.get_compilation_info().has_errors())
      let depth32 = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Depth32floatStencil8,
          usage=@types.TextureUsages::render_attachment(),
        ),
      )
      let depth_view = depth32.create_view(
        descriptor=@types.TextureViewDescriptor::new(
          aspect=@types.TextureAspect::DepthOnly,
        ),
      )
      let stencil_view = depth32.create_view(
        descriptor=@types.TextureViewDescriptor::new(
          aspect=@types.TextureAspect::StencilOnly,
        ),
      )
      assert_eq(depth_view.format(), @types.TextureFormat::Depth32float)
      assert_eq(stencil_view.format(), @types.TextureFormat::Stencil8)

      // 1. Positive: Rg11b10ufloat render attachment clear + readback
      let rg11 = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rg11b10ufloat,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let enc0 = device.create_command_encoder(label="rg11")
      let p0 = enc0.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=rg11.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=1.0, g=1.0, b=1.0, a=1.0),
          ),
        ]),
      )
      p0.end()
      device.queue().submit(command_buffers=[enc0.finish()])
      let rg11_bytes = backend.texture_bytes(rg11.id())
      assert_eq(rg11_bytes.length(), 16)
      assert_true(read_u32_le(rg11_bytes, 0) != 0)

      // 2. Positive: Bgra8unorm storage write + f16 + subgroupAdd in compute
      let bgra_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=1),
          format=@types.TextureFormat::Bgra8unorm,
          usage=@types.TextureUsages::storage_binding() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let out_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_src(),
        ),
      )
      let f16_wgsl =
        #|enable f16;
        #|enable subgroups;
        #|@group(0) @binding(0) var<storage, read_write> outp: array<u32>;
        #|@group(0) @binding(1) var img: texture_storage_2d<bgra8unorm, write>;
        #|@compute @workgroup_size(4)
        #|fn main(@builtin(local_invocation_index) idx: u32) {
        #|  let h: f16 = f16(idx + 1u) * 2.0h;
        #|  let sum: u32 = subgroupAdd(u32(h));
        #|  outp[idx] = sum;
        #|  textureStore(img, vec2<i32>(i32(idx), 0), vec4<f32>(1.0, 0.5, 0.25, 1.0));
        #|}
      let f16_shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=f16_wgsl),
      )
      let info = f16_shader.get_compilation_info()
      if info.has_errors() {
        fail("f16/subgroups/bgra8 shader failed: \{info.messages[0].message}")
      }
      let bgl = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Storage,
              ),
            ),
          ),
          @types.BindGroupLayoutEntry::new(
            binding=1,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::StorageTexture(
              @types.StorageTextureBindingLayout::new(
                format=@types.TextureFormat::Bgra8unorm,
                access=@types.StorageTextureAccess::WriteOnly,
              ),
            ),
          ),
        ]),
      )
      let pl = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          bgl.id(),
        ]),
      )
      let cpipe = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=f16_shader.id(),
          entry_point="main",
          layout=pl.id(),
        ),
      )
      let bg = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=bgl.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=out_buf.id(), size=16),
            ),
          ),
          @types.BindGroupEntry::new(
            binding=1,
            resource=@types.BindingResource::TextureView(
              bgra_tex.create_view().id(),
            ),
          ),
        ]),
      )
      let enc1 = device.create_command_encoder(label="f16+subgroups+bgra")
      let cpass = enc1.begin_compute_pass()
      cpass.set_pipeline(pipeline=cpipe)
      cpass.set_bind_group(index=0, bind_group=bg)
      cpass.dispatch_workgroups(arguments=@types.DispatchArguments::new(x=1))
      cpass.end()
      device.queue().submit(command_buffers=[enc1.finish()])
      let sums = backend.buffer_bytes(out_buf.id())
      // subgroupAdd of [2, 4, 6, 8] = 20
      assert_eq(read_u32_le(sums, 0), 20)
      let bgra_px = backend.texture_bytes(bgra_tex.id())
      // BGRA order for (R=1.0, G=0.5, B=0.25, A=1.0) -> B=64, G=128, R=255, A=255
      let px0 = texel_at(bgra_px, 0)
      assert_true(px0[0].to_int() >= 63 && px0[0].to_int() <= 64)
      assert_true(px0[1].to_int() >= 127 && px0[1].to_int() <= 128)
      assert_eq(px0[2].to_int(), 255)
      assert_eq(px0[3].to_int(), 255)

      // 3. Positive: Texture component swizzle ("bgra") swaps R and B channels when sampled
      let src_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::texture_binding() |
            @types.TextureUsages::copy_dst(),
        ),
      )
      device
      .queue()
      .write_texture(
        destination=@types.TexelCopyTextureInfo::new(texture=src_tex.id()),
        data=Bytes::from_array([
          b'\xc8', b'\x64', b'\x32', b'\xff', b'\xc8', b'\x64', b'\x32', b'\xff',
          b'\xc8', b'\x64', b'\x32', b'\xff', b'\xc8', b'\x64', b'\x32', b'\xff',
        ]),
      )
      let swizzled_view = src_tex.create_view(
        descriptor=@types.TextureViewDescriptor::new(swizzle="bgra"),
      )
      let smp = device.create_sampler()
      let sw_wgsl =
        #|@group(0) @binding(0) var tex: texture_2d<f32>;
        #|@group(0) @binding(1) var smp: sampler;
        #|@vertex
        #|fn vs_main(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
        #|  var x = -1.0;
        #|  var y = -1.0;
        #|  if (idx == 1u) { x = 3.0; }
        #|  if (idx == 2u) { y = 3.0; }
        #|  return vec4<f32>(x, y, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return textureSample(tex, smp, vec2<f32>(0.5, 0.5));
        #|}
      let sw_shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=sw_wgsl),
      )
      assert_false(sw_shader.get_compilation_info().has_errors())
      let sw_bgl = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::fragment(),
            kind=@types.BindingLayout::Texture(
              @types.TextureBindingLayout::new(),
            ),
          ),
          @types.BindGroupLayoutEntry::new(
            binding=1,
            visibility=@types.ShaderStages::fragment(),
            kind=@types.BindingLayout::Sampler(
              @types.SamplerBindingLayout::new(
                kind=@types.SamplerBindingType::NonFiltering,
              ),
            ),
          ),
        ]),
      )
      let sw_bg = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=sw_bgl.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::TextureView(swizzled_view.id()),
          ),
          @types.BindGroupEntry::new(
            binding=1,
            resource=@types.BindingResource::Sampler(smp.id()),
          ),
        ]),
      )
      let sw_pl = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          sw_bgl.id(),
        ]),
      )
      let sw_pipe = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=sw_pl.id(),
          primitive=@types.PrimitiveState::new(unclipped_depth=true),
          vertex=@types.VertexState::new(
            shader=sw_shader.id(),
            entry_point="vs_main",
          ),
          fragment=@types.FragmentState::new(
            shader=sw_shader.id(),
            entry_point="fs_main",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let dst_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let enc2 = device.create_command_encoder(label="swizzle")
      let p2 = enc2.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=dst_tex.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      p2.set_pipeline(pipeline=sw_pipe)
      p2.set_bind_group(index=0, bind_group=sw_bg)
      p2.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      p2.end()
      device.queue().submit(command_buffers=[enc2.finish()])
      let sw_px = backend.texture_bytes(dst_tex.id())
      // Swizzled "bgra" turns (200, 100, 50, 255) into (50, 100, 200, 255)
      assert_eq(texel_at(sw_px, 0), texel(50, 100, 200, 255))

      // 4. Positive: ExternalTexture import/expire and copy_external_image_to_texture (flip_y + premultiply + DisplayP3)
      let ext_img = @types.ExternalImage::new(
        size=@types.Extent3d::new(width=2, height=2),
        format=@types.TextureFormat::Rgba8unorm,
        data=Bytes::from_array([
          // Row 0: (200, 100, 0, 128), (0, 200, 100, 255)
          b'\xc8', b'\x64', b'\x00', b'\x80', b'\x00', b'\xc8', b'\x64', b'\xff',
          // Row 1: (100, 50, 200, 255), (255, 255, 255, 0)
           b'\x64', b'\x32', b'\xc8', b'\xff', b'\xff', b'\xff', b'\xff', b'\x00',
        ]),
      )
      let ext = device.import_external_texture(
        descriptor=@types.ExternalTextureDescriptor::new(
          image=ext_img,
          color_space=@types.PredefinedColorSpace::DisplayP3,
        ),
      )
      assert_false(ext.expired)
      ext.expire()
      assert_true(ext.expired)
      let ext_dst = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::copy_dst() |
            @types.TextureUsages::copy_src(),
        ),
      )
      device
      .queue()
      .copy_external_image_to_texture(
        source=@types.CopyExternalImageSourceInfo::new(
          image=ext_img,
          flip_y=true,
        ),
        destination=@types.CopyExternalImageDestInfo::new(
          texture=ext_dst.id(),
          premultiplied_alpha=true,
          color_space=@types.PredefinedColorSpace::DisplayP3,
        ),
        copy_size=@types.Extent3d::new(width=2, height=2),
      )
      let ext_rb = backend.texture_bytes(ext_dst.id())
      // Flipped row 0 came from source row 1: (100, 50, 200, 255) and premultiplied (0, 0, 0, 0)
      assert_eq(texel_at(ext_rb, 0), texel(100, 50, 200, 255))
      assert_eq(texel_at(ext_rb, 1), texel(0, 0, 0, 0))
      // Flipped row 1 came from source row 0: premultiplied (200*128/255=100, 100*128/255=50, 0, 128)
      assert_eq(texel_at(ext_rb, 2), texel(100, 50, 0, 128))
      assert_eq(texel_at(ext_rb, 3), texel(0, 200, 100, 255))

      // 5. Positive: clip_distances clips the whole triangle (clear stays visible).
      let clip_target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=8, height=8),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let clip_layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      )
      let clip_pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=clip_layout.id(),
          vertex=@types.VertexState::new(
            shader=clip_shader.id(),
            entry_point="vs",
          ),
          fragment=@types.FragmentState::new(
            shader=clip_shader.id(),
            entry_point="fs",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let clip_enc = device.create_command_encoder(label="clip-distances")
      let clip_pass = clip_enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=clip_target.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      clip_pass.set_pipeline(pipeline=clip_pipeline)
      clip_pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      clip_pass.end()
      device.queue().submit(command_buffers=[clip_enc.finish()])
      let clip_pixels = backend.texture_bytes(clip_target.id())
      assert_eq(texel_at(clip_pixels, 0), texel(0, 0, 0, 255))

      // 6. Positive: primitive_index is available to the fragment stage.
      let primitive_target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let primitive_pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=clip_layout.id(),
          vertex=@types.VertexState::new(
            shader=primitive_shader.id(),
            entry_point="vs",
          ),
          fragment=@types.FragmentState::new(
            shader=primitive_shader.id(),
            entry_point="fs",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba8unorm,
              ),
            ],
          ),
        ),
      )
      let primitive_enc = device.create_command_encoder(label="primitive-index")
      let primitive_pass = primitive_enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=primitive_target.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      primitive_pass.set_pipeline(pipeline=primitive_pipeline)
      primitive_pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      primitive_pass.end()
      device.queue().submit(command_buffers=[primitive_enc.finish()])
      let primitive_pixels = backend.texture_bytes(primitive_target.id())
      assert_eq(texel_at(primitive_pixels, 0), texel(64, 0, 0, 255))

      // 6b. Positive: a non-zero first_instance is accepted when enabled.
      let instance_target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let instance_enc = device.create_command_encoder(label="first-instance")
      let instance_pass = instance_enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=instance_target.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      instance_pass.set_pipeline(pipeline=primitive_pipeline)
      instance_pass.draw(
        arguments=@types.DrawArguments::new(vertex_count=3, first_instance=1),
      )
      instance_pass.end()
      device.queue().submit(command_buffers=[instance_enc.finish()])

      // 7. Positive: float32-blendable creates and renders to Rgba32float.
      let blend_target = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba32float,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let blend_pipeline = device.create_render_pipeline(
        descriptor=@types.RenderPipelineDescriptor::new(
          layout=clip_layout.id(),
          vertex=@types.VertexState::new(
            shader=float_blend_shader.id(),
            entry_point="vs",
          ),
          fragment=@types.FragmentState::new(
            shader=float_blend_shader.id(),
            entry_point="fs",
            targets=[
              @types.ColorTargetState::new(
                format=@types.TextureFormat::Rgba32float,
                blend=@types.BlendState::new(
                  color=@types.BlendComponent::new(
                    src_factor=@types.BlendFactor::Src,
                    dst_factor=@types.BlendFactor::One,
                  ),
                  alpha=@types.BlendComponent::new(
                    src_factor=@types.BlendFactor::One,
                    dst_factor=@types.BlendFactor::Zero,
                  ),
                ),
              ),
            ],
          ),
        ),
      )
      let blend_enc = device.create_command_encoder(label="float32-blendable")
      let blend_pass = blend_enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=blend_target.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::black(),
          ),
        ]),
      )
      blend_pass.set_pipeline(pipeline=blend_pipeline)
      blend_pass.draw(arguments=@types.DrawArguments::new(vertex_count=3))
      blend_pass.end()
      device.queue().submit(command_buffers=[blend_enc.finish()])
      let blend_pixels = backend.texture_bytes(blend_target.id())
      assert_true(blend_pixels.length() > 0)
      backend.close()
    }
  }
}

///|
test "metal live deferred resource release and async sequence tracking" {
  match metal_device_for_test() {
    None => ()
    Some((backend, device)) => {
      let src_a = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=64,
          usage=@types.BufferUsages::copy_src() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      let mid = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=64,
          usage=@types.BufferUsages::copy_src() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      let dst = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=64,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::copy_src(),
        ),
      )
      let payload = FixedArray::makei(64, fn(i) { (i * 3 + 7).to_byte() })
      device
      .queue()
      .write_buffer(buffer=src_a, offset=0, data=Bytes::from_array(payload))

      // Submit copy 1 (src_a -> mid) and immediately destroy src_a while GPU work is in flight.
      let enc1 = device.create_command_encoder(label="deferred-1")
      enc1.copy_buffer_to_buffer(
        source=src_a,
        source_offset=0,
        destination=mid,
        destination_offset=0,
        size=64,
      )
      device.queue().submit(command_buffers=[enc1.finish()])
      src_a.destroy()

      // Submit copy 2 (mid -> dst) and immediately destroy mid while GPU work is in flight.
      let enc2 = device.create_command_encoder(label="deferred-2")
      enc2.copy_buffer_to_buffer(
        source=mid,
        source_offset=0,
        destination=dst,
        destination_offset=0,
        size=64,
      )
      device.queue().submit(command_buffers=[enc2.finish()])
      mid.destroy()

      // Also test deferred texture destruction while a clear+copy is in flight.
      let tmp_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let dst_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::copy_dst() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let enc3 = device.create_command_encoder(label="deferred-tex")
      let pass = enc3.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=tmp_tex.create_view().id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=0.25, g=0.5, b=0.75, a=1.0),
          ),
        ]),
      )
      pass.end()
      enc3.copy_texture_to_texture(
        source=@types.TexelCopyTextureInfo::new(texture=tmp_tex.id()),
        destination=@types.TexelCopyTextureInfo::new(texture=dst_tex.id()),
        copy_size=@types.Extent3d::new(width=4, height=4),
      )
      device.queue().submit(command_buffers=[enc3.finish()])
      tmp_tex.destroy()

      // Wait explicitly via queue completion event and verify exact outputs & counters.
      device.queue().on_submitted_work_done()
      assert_true(backend.submissions() >= 3L)
      assert_eq(backend.completed_submissions(), backend.submissions())
      assert_eq(backend.pending_submissions(), 0L)

      let got_buf = backend.buffer_bytes(dst.id())
      for i in 0..<64 {
        assert_eq(got_buf[i], payload[i])
      }
      let got_tex = backend.texture_bytes(dst_tex.id())
      let px = texel_at(got_tex, 0)
      assert_true(px[0].to_int() >= 63 && px[0].to_int() <= 64)
      assert_true(px[1].to_int() >= 127 && px[1].to_int() <= 128)
      assert_true(px[2].to_int() >= 191 && px[2].to_int() <= 192)
      assert_eq(px[3].to_int(), 255)
      backend.close()
    }
  }
}

///|
test "metal live heap pool, staging reuse, caching, residency set and metal 4 readiness" {
  match metal_device_for_test() {
    None => ()
    Some((backend, device)) => {
      let caps = backend.capabilities()
      assert_eq(backend.residency_set_active(), caps.supports_residency_sets)
      let m4 = backend.metal4_capabilities()
      if caps.supports_metal4 {
        // Expect all 5 Metal 4 primitives: queue(1), allocator(2), cmdbuf(4), compiler(8), argtable(16)
        assert_eq(m4, 31)
      } else {
        assert_eq(m4, 0)
      }

      // 1. Small shared buffers suballocate from the queue's MTLHeap pool; large buffers fall back cleanly.
      let small_a = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=256,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::copy_src(),
        ),
      )
      let small_b = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=4096,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::copy_src(),
        ),
      )
      assert_true(backend.heap_allocations() >= 2L)
      let large = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=524288,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::copy_src(),
        ),
      )
      device
      .queue()
      .write_buffer(
        buffer=large,
        offset=524284,
        data=Bytes::from_array([b'\xde', b'\xad', b'\xbe', b'\xef']),
      )
      let enc_lg = device.create_command_encoder(label="large-to-small")
      enc_lg.copy_buffer_to_buffer(
        source=large,
        source_offset=524284,
        destination=small_a,
        destination_offset=0,
        size=4,
      )
      device.queue().submit(command_buffers=[enc_lg.finish()])
      let small_rb = backend.buffer_bytes(small_a.id())
      assert_eq(small_rb[0], b'\xde')
      assert_eq(small_rb[1], b'\xad')
      assert_eq(small_rb[2], b'\xbe')
      assert_eq(small_rb[3], b'\xef')
      small_b.destroy()

      // 2. Reusable staging buffer on private texture readback/upload (Depth32float uses MTLStorageModePrivate).
      let depth_tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=4, height=4),
          format=@types.TextureFormat::Depth32float,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src() |
            @types.TextureUsages::copy_dst(),
        ),
      )
      let depth_enc = device.create_command_encoder(label="clear-depth")
      let dpass = depth_enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(
          color_attachments=[],
          depth_stencil_attachment=@types.DepthStencilAttachment::new(
            view=depth_tex.create_view().id(),
            depth_load_op=@types.LoadOp::Clear,
            depth_store=@types.StoreOp::Store,
            depth_clear_value=0.5,
          ),
        ),
      )
      dpass.end()
      device.queue().submit(command_buffers=[depth_enc.finish()])
      let _ = backend.texture_bytes(depth_tex.id())
      let _ = backend.texture_bytes(depth_tex.id())
      let depth_rb = backend.texture_bytes(depth_tex.id())
      assert_true(backend.staging_reuses() >= 2L)
      // 0.5f in IEEE-754 little-endian is 0x3f000000 -> [0x00, 0x00, 0x00, 0x3f]
      assert_eq(depth_rb[0], b'\x00')
      assert_eq(depth_rb[1], b'\x00')
      assert_eq(depth_rb[2], b'\x00')
      assert_eq(depth_rb[3], b'\x3f')

      // 3. MSL library cache and compute/render pipeline caches hit on duplicate creation.
      let wgsl =
        #|@group(0) @binding(0) var<storage, read_write> data: array<u32>;
        #|@compute @workgroup_size(1)
        #|fn main(@builtin(global_invocation_id) id: vec3<u32>) {
        #|  data[id.x] = data[id.x] + 1u;
        #|}
      let sm1 = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      let sm2 = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_true(backend.library_cache_hits() >= 1L)
      let bgl = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Storage,
              ),
            ),
          ),
        ]),
      )
      let pl = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          bgl.id(),
        ]),
      )
      let _cp1 = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=sm1.id(),
          entry_point="main",
          layout=pl.id(),
        ),
      )
      let _cp2 = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=sm2.id(),
          entry_point="main",
          layout=pl.id(),
        ),
      )
      assert_true(backend.pipeline_cache_hits() >= 1L)

      let r_wgsl =
        #|@vertex
        #|fn vs_main(@builtin(vertex_index) idx: u32) -> @builtin(position) vec4<f32> {
        #|  return vec4<f32>(0.0, 0.0, 0.0, 1.0);
        #|}
        #|@fragment
        #|fn fs_main() -> @location(0) vec4<f32> {
        #|  return vec4<f32>(1.0, 0.0, 0.0, 1.0);
        #|}
      let rsm = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=r_wgsl),
      )
      let rdesc = @types.RenderPipelineDescriptor::new(
        vertex=@types.VertexState::new(shader=rsm.id(), entry_point="vs_main"),
        fragment=@types.FragmentState::new(
          shader=rsm.id(),
          entry_point="fs_main",
          targets=[
            @types.ColorTargetState::new(
              format=@types.TextureFormat::Rgba8unorm,
            ),
          ],
        ),
      )
      let hits_before = backend.pipeline_cache_hits()
      let _rp1 = device.create_render_pipeline(descriptor=rdesc)
      let _rp2 = device.create_render_pipeline(descriptor=rdesc)
      assert_true(backend.pipeline_cache_hits() > hits_before)
      backend.close()
    }
  }
}

///|
test "metal live command buffer budget soak test" {
  match metal_device_for_test() {
    None => ()
    Some((backend, device)) => {
      let wgsl =
        #|@group(0) @binding(0) var<storage, read_write> acc: array<u32>;
        #|@group(0) @binding(1) var<uniform> step_val: u32;
        #|@compute @workgroup_size(1)
        #|fn main() {
        #|  acc[0] = acc[0] + step_val;
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_false(shader.get_compilation_info().has_errors())
      let bgl = device.create_bind_group_layout(
        descriptor=@types.BindGroupLayoutDescriptor::new(entries=[
          @types.BindGroupLayoutEntry::new(
            binding=0,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Storage,
              ),
            ),
          ),
          @types.BindGroupLayoutEntry::new(
            binding=1,
            visibility=@types.ShaderStages::compute(),
            kind=@types.BindingLayout::Buffer(
              @types.BufferBindingLayout::new(
                kind=@types.BufferBindingType::Uniform,
              ),
            ),
          ),
        ]),
      )
      let pl = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          bgl.id(),
        ]),
      )
      let pipe = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=shader.id(),
          entry_point="main",
          layout=pl.id(),
        ),
      )
      let acc_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() |
            @types.BufferUsages::copy_dst() |
            @types.BufferUsages::copy_src(),
        ),
      )
      device
      .queue()
      .write_buffer(
        buffer=acc_buf,
        offset=0,
        data=Bytes::from_array([b'\x00', b'\x00', b'\x00', b'\x00']),
      )
      // Submit 80 back-to-back command buffers (exceeding the 64-CB budget)
      // creating and immediately destroying a heap-pooled uniform buffer each iteration.
      for _ in 0..<80 {
        let step_buf = device.create_buffer(
          descriptor=@types.BufferDescriptor::new(
            size=16,
            usage=@types.BufferUsages::uniform() |
              @types.BufferUsages::copy_dst(),
          ),
        )
        device
        .queue()
        .write_buffer(
          buffer=step_buf,
          offset=0,
          data=Bytes::from_array([b'\x01', b'\x00', b'\x00', b'\x00']),
        )
        let bg = device.create_bind_group(
          descriptor=@types.BindGroupDescriptor::new(layout=bgl.id(), entries=[
            @types.BindGroupEntry::new(
              binding=0,
              resource=@types.BindingResource::Buffer(
                @types.BufferBinding::new(buffer=acc_buf.id(), size=16),
              ),
            ),
            @types.BindGroupEntry::new(
              binding=1,
              resource=@types.BindingResource::Buffer(
                @types.BufferBinding::new(buffer=step_buf.id(), size=16),
              ),
            ),
          ]),
        )
        let enc = device.create_command_encoder(label="soak")
        let pass = enc.begin_compute_pass()
        pass.set_pipeline(pipeline=pipe)
        pass.set_bind_group(index=0, bind_group=bg)
        pass.dispatch_workgroups(arguments=@types.DispatchArguments::new(x=1))
        pass.end()
        device.queue().submit(command_buffers=[enc.finish()])
        step_buf.destroy()
      }
      device.queue().on_submitted_work_done()
      assert_eq(backend.submissions(), 80L)
      assert_eq(backend.completed_submissions(), 80L)
      assert_eq(backend.pending_submissions(), 0L)
      let out = backend.buffer_bytes(acc_buf.id())
      assert_eq(read_u32_le(out, 0), 80)
      backend.close()
    }
  }
}
