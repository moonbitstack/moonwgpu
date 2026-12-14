// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn u32_bytes(values : Array[Int32]) -> Bytes {
  let out : Array[Byte] = []
  for v in values {
    out.push((v & 0xff).to_byte())
    out.push(((v >> 8) & 0xff).to_byte())
    out.push(((v >> 16) & 0xff).to_byte())
    out.push(((v >> 24) & 0xff).to_byte())
  }
  Bytes::from_array(out)
}

///|
fn read_u32_le(bytes : Array[Byte], index : Int32) -> Int32 {
  let at = index * 4
  bytes[at].to_int() |
  (bytes[at + 1].to_int() << 8) |
  (bytes[at + 2].to_int() << 16) |
  (bytes[at + 3].to_int() << 24)
}

///|
test "cts api/operation/shader_module/wgsl_compilation_info on Vulkan" {
  match device_for_test() {
    None => return
    Some((backend, device)) => {
      let ok_mod = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(
          source=(
            #|@group(0) @binding(0) var<storage, read_write> out: array<u32>;
            #|@compute @workgroup_size(1)
            #|fn main(@builtin(global_invocation_id) id: vec3<u32>) {
            #|  out[id.x] = 42u;
            #|}
          ),
        ),
      )
      assert_eq(ok_mod.get_compilation_info().messages.length(), 0)

      let bad_mod = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source="fn broken( {"),
      )
      let msgs = bad_mod.get_compilation_info().messages
      assert_true(msgs.length() > 0)
      assert_eq(msgs[0].kind, @types.CompilationMessageType::Error)
      assert_true(msgs[0].line_num >= 1)
      backend.close()
    }
  }
}

///|
test "cts api/operation/compute/multi_bind_group compiles WGSL and binds set=0 and set=1" {
  match device_for_test() {
    None => return
    Some((backend, device)) => {
      let wgsl =
        #|@group(0) @binding(0) var<storage, read> a: array<u32>;
        #|@group(1) @binding(0) var<storage, read> b: array<u32>;
        #|@group(1) @binding(1) var<storage, read_write> out: array<u32>;
        #|@compute @workgroup_size(4)
        #|fn main(@builtin(global_invocation_id) id: vec3<u32>) {
        #|  let i = id.x;
        #|  out[i] = a[i] * 3u + b[i];
        #|}
      let shader = device.create_shader_module(
        descriptor=@types.ShaderModuleDescriptor::wgsl(source=wgsl),
      )
      assert_eq(shader.get_compilation_info().messages.length(), 0)

      let size = 16
      let buf_a = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size~,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_dst(),
        ),
      )
      let buf_b = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size~,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_dst(),
        ),
      )
      let buf_out = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size~,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_src(),
        ),
      )
      let readback = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size~,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::map_read(),
        ),
      )
      device
      .queue()
      .write_buffer(buffer=buf_a, offset=0, data=u32_bytes([1, 2, 3, 4]))
      device
      .queue()
      .write_buffer(buffer=buf_b, offset=0, data=u32_bytes([10, 20, 30, 40]))

      let layout0 = device.create_bind_group_layout(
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
        ]),
      )
      let layout1 = device.create_bind_group_layout(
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
      let pipe_layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          layout0.id(),
          layout1.id(),
        ]),
      )
      let pipeline = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=shader.id(),
          entry_point="main",
          layout=pipe_layout.id(),
        ),
      )
      let bg0 = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=layout0.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=buf_a.id(), size~),
            ),
          ),
        ]),
      )
      let bg1 = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=layout1.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=buf_b.id(), size~),
            ),
          ),
          @types.BindGroupEntry::new(
            binding=1,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=buf_out.id(), size~),
            ),
          ),
        ]),
      )

      let encoder = device.create_command_encoder(label="multi-bg")
      let pass = encoder.begin_compute_pass()
      pass.set_pipeline(pipeline~)
      pass.set_bind_group(index=0, bind_group=bg0)
      pass.set_bind_group(index=1, bind_group=bg1)
      pass.dispatch_workgroups(arguments=@types.DispatchArguments::new(x=1))
      pass.end()
      encoder.copy_buffer_to_buffer(
        source=buf_out,
        source_offset=0,
        destination=readback,
        destination_offset=0,
        size~,
      )
      device.queue().submit(command_buffers=[encoder.finish()])
      let bytes = backend.buffer_bytes(readback.id())
      assert_eq(read_u32_le(bytes, 0), 13)
      assert_eq(read_u32_le(bytes, 1), 26)
      assert_eq(read_u32_le(bytes, 2), 39)
      assert_eq(read_u32_le(bytes, 3), 52)
      backend.close()
    }
  }
}

///|
test "cts api/operation/command_buffer/copyBufferToBuffer and copyTextureToBuffer on Vulkan" {
  match device_for_test() {
    None => return
    Some((backend, device)) => {
      let src = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::copy_src() |
            @types.BufferUsages::copy_dst(),
        ),
      )
      let dst = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::map_read(),
        ),
      )
      device
      .queue()
      .write_buffer(buffer=src, offset=4, data=b"\xaa\xbb\xcc\xdd")
      let tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = tex.create_view()
      let tex_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=512,
          usage=@types.BufferUsages::copy_dst() |
            @types.BufferUsages::map_read(),
        ),
      )
      let enc = device.create_command_encoder()
      enc.copy_buffer_to_buffer(
        source=src,
        source_offset=4,
        destination=dst,
        destination_offset=8,
        size=4,
      )
      let pass = enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=0.0, g=1.0, b=0.0, a=1.0),
          ),
        ]),
      )
      pass.end()
      enc.copy_texture_to_buffer(
        source=@types.TexelCopyTextureInfo::new(texture=tex.id()),
        destination=@types.TexelCopyBufferInfo::new(
          buffer=tex_buf.id(),
          layout=@types.TexelCopyBufferLayout::new(bytes_per_row=256),
        ),
        copy_size=@types.Extent3d::new(width=2, height=2),
      )
      device.queue().submit(command_buffers=[enc.finish()])
      let b = backend.buffer_bytes(dst.id())
      assert_eq(b[8], b'\xaa')
      assert_eq(b[11], b'\xdd')
      let tb = backend.buffer_bytes(tex_buf.id())
      assert_eq(tb[0], b'\x00')
      assert_eq(tb[1], b'\xff')
      assert_eq(tb[2], b'\x00')
      assert_eq(tb[3], b'\xff')
      backend.close()
    }
  }
}
