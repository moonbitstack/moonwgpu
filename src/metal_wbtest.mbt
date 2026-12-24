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
