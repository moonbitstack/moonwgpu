// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
#cfg(target="native")
fn gles_live_required() -> Bool {
  @env.get_env_var("MOONWGPU_GLES_LIVE") is Some(_)
}

///|
#cfg(not(target="native"))
fn gles_live_required() -> Bool {
  false
}

///|
fn gles_device_for_test() -> (@gles.Backend, Device)? raise {
  let backend = @gles.open()
  if !backend.available() {
    if gles_live_required() {
      fail(
        "MOONWGPU_GLES_LIVE is set but no GLES 3.1 context is available: \{backend.reason()}",
      )
    }
    return None
  }
  let device = Instance::new(backend~).request_adapter().request_device()
  Some((backend, device))
}

///|
test "hal/gles buffer copy, texture clear, and WGSL compute on Mesa EGL/GLES 3.1" {
  match gles_device_for_test() {
    None => return
    Some((backend, device)) => {
      // 1. Buffer write + copy + readback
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
      .write_buffer(buffer=src, offset=0, data=b"\x10\x20\x30\x40")

      // 2. Texture clear + readback
      let tex = device.create_texture(
        descriptor=@types.TextureDescriptor::new(
          size=@types.Extent3d::new(width=2, height=2),
          format=@types.TextureFormat::Rgba8unorm,
          usage=@types.TextureUsages::render_attachment() |
            @types.TextureUsages::copy_src(),
        ),
      )
      let view = tex.create_view()

      // 3. WGSL compute compiled via moonnaga -> GLSL ES 3.1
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

      let in_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_dst(),
        ),
      )
      let out_buf = device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::storage() | @types.BufferUsages::copy_src(),
        ),
      )
      device
      .queue()
      .write_buffer(buffer=in_buf, offset=0, data=u32_bytes([1, 2, 3, 4]))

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
      let pipe_layout = device.create_pipeline_layout(
        descriptor=@types.PipelineLayoutDescriptor::new(bind_group_layouts=[
          layout.id(),
        ]),
      )
      let pipeline = device.create_compute_pipeline(
        descriptor=@types.ComputePipelineDescriptor::new(
          shader=shader.id(),
          entry_point="main",
          layout=pipe_layout.id(),
        ),
      )
      let bg = device.create_bind_group(
        descriptor=@types.BindGroupDescriptor::new(layout=layout.id(), entries=[
          @types.BindGroupEntry::new(
            binding=0,
            resource=@types.BindingResource::Buffer(
              @types.BufferBinding::new(buffer=in_buf.id(), size=16),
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

      let enc = device.create_command_encoder()
      enc.copy_buffer_to_buffer(
        source=src,
        source_offset=0,
        destination=dst,
        destination_offset=0,
        size=4,
      )
      let rp = enc.begin_render_pass(
        descriptor=@types.RenderPassDescriptor::new(color_attachments=[
          @types.ColorAttachment::new(
            view=view.id(),
            load_op=@types.LoadOp::Clear,
            clear_value=@types.Color::new(r=0.0, g=0.0, b=1.0, a=1.0),
          ),
        ]),
      )
      rp.end()
      let cp = enc.begin_compute_pass()
      cp.set_pipeline(pipeline~)
      cp.set_bind_group(index=0, bind_group=bg)
      cp.dispatch_workgroups(arguments=@types.DispatchArguments::new(x=1))
      cp.end()
      device.queue().submit(command_buffers=[enc.finish()])

      let copied = backend.buffer_bytes(dst.id())
      assert_eq(copied[0], b'\x10')
      assert_eq(copied[3], b'\x40')

      let pixels = backend.texture_bytes(tex.id())
      assert_eq(pixels[0], b'\x00')
      assert_eq(pixels[1], b'\x00')
      assert_eq(pixels[2], b'\xff')
      assert_eq(pixels[3], b'\xff')

      let out_bytes = backend.buffer_bytes(out_buf.id())
      assert_eq(read_u32_le(out_bytes, 0), 8)
      assert_eq(read_u32_le(out_bytes, 1), 9)
      assert_eq(read_u32_le(out_bytes, 2), 10)
      assert_eq(read_u32_le(out_bytes, 3), 11)
      backend.close()
    }
  }
}
