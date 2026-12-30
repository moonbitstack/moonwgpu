// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// Ownership, mapping, bundle and query-set validation at submission time.

///|
test "a foreign clear cannot modify a buffer on the receiving device" {
  let first = device()
  let second = device()
  let target = readback_buffer(first, 4)
  let source = readback_buffer(second, 4)
  let sentinel = b"\x11\x22\x33\x44"
  first.queue().write_buffer(buffer=target, offset=0, data=sentinel)
  let encoder = second.create_command_encoder()
  encoder.clear_buffer(buffer=source)
  let buffer = encoder.finish()
  expect_invalid_submit(first.queue(), [buffer])
  target.map_read()
  assert_eq(target.get_mapped_range(), sentinel)
  target.unmap()
  expect_invalid_submit(second.queue(), [buffer])
}

///|
test "a foreign buffer cannot alias a local buffer with the same backend ID" {
  let first = device()
  let second = device()
  let own = readback_buffer(first, 4)
  let foreign = readback_buffer(second, 4)
  assert_eq(own.id().raw(), foreign.id().raw())
  let encoder = first.create_command_encoder()
  assert_eq(
    refusal_kind(fn() raise @core.Refused {
      encoder.clear_buffer(buffer=foreign)
    }),
    Some(@types.InvalidResource),
  )
  assert_eq(
    refusal_kind(fn() raise @core.Refused {
      first.queue().write_buffer(buffer=foreign, offset=0, data=b"data")
    }),
    Some(@types.InvalidResource),
  )
}

///|
test "a pass rejects another device's pipeline before recording its ID" {
  let first = device()
  let second = device()
  let pipeline = second.create_compute_pipeline(
    descriptor=@types.ComputePipelineDescriptor::new(
      shader=compute_module(second).id(),
      entry_point="main",
    ),
  )
  let pass = first.create_command_encoder().begin_compute_pass()
  assert_eq(
    refusal_kind(fn() raise @core.Refused { pass.set_pipeline(pipeline~) }),
    Some(@types.InvalidResource),
  )
  pass.end()
}

///|
test "submit checks mapping at submission and consumes the whole failed batch" {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  let target = readback_buffer(device, 4)
  let source = copy_buffer(device, 4)
  let encoder = device.create_command_encoder()
  encoder.copy_buffer_to_buffer(
    source~,
    source_offset=0,
    destination=target,
    destination_offset=0,
    size=4,
  )
  let copy = encoder.finish()
  let sibling = device.create_command_encoder().finish()
  target.map_read()
  assert_eq(
    refusal_kind(fn() raise @core.Refused {
      device.queue().submit(command_buffers=[sibling, copy])
    }),
    Some(@types.InvalidBufferState),
  )
  assert_eq(backend.submitted().length(), 0)
  let retry = device.create_command_encoder()
  retry.clear_buffer(buffer=target)
  target.unmap()
  expect_invalid_submit(device.queue(), [copy])
  expect_invalid_submit(device.queue(), [sibling])
  device.queue().submit(command_buffers=[retry.finish()])
  assert_eq(backend.submitted().length(), 1)
}

///|
test "a buffer mapped at creation becomes available to the queue on unmap" {
  let device = device()
  let buffer = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=4,
      usage=@types.BufferUsages::copy_dst() | @types.BufferUsages::map_read(),
      mapped_at_creation=true,
    ),
  )
  assert_true(buffer.is_mapped())
  assert_eq(
    refusal_kind(fn() raise @core.Refused {
      device.queue().write_buffer(buffer~, offset=0, data=b"deny")
    }),
    Some(@types.InvalidBufferState),
  )
  buffer.map_write(data=b"init")
  buffer.unmap()
  buffer.map_read()
  assert_eq(buffer.get_mapped_range(), b"init")
  buffer.unmap()
}

///|
test "submit checks a destroyed vertex buffer inside a render bundle" {
  let device = device()
  let (pipeline, view) = triangle_pipeline(device)
  let vertices = device.create_buffer(
    descriptor=@types.BufferDescriptor::new(
      size=36,
      usage=@types.BufferUsages::vertex(),
    ),
  )
  let recorder = device.create_render_bundle_encoder(
    descriptor=RenderBundleEncoderDescriptor::new(color_formats=[
      @types.TextureFormat::Bgra8unorm,
    ]),
  )
  recorder.set_pipeline(pipeline~)
  recorder.set_vertex_buffer(slot=0, buffer=vertices)
  recorder.draw(arguments=@types.DrawArguments::new(vertex_count=3))
  let bundle = recorder.finish()
  let encoder = device.create_command_encoder()
  let pass = encoder.begin_render_pass(
    descriptor=@types.RenderPassDescriptor::new(color_attachments=[
      @types.ColorAttachment::new(view=view.id()),
    ]),
  )
  pass.execute_bundles(bundles=[bundle])
  pass.end()
  let commands = encoder.finish()
  vertices.destroy()
  assert_eq(
    refusal_kind(fn() raise @core.Refused {
      device.queue().submit(command_buffers=[commands])
    }),
    Some(@types.InvalidResource),
  )
  expect_invalid_submit(device.queue(), [commands])
}

///|
test "a destroyed occlusion query set matters only if the pass used it" {
  let device = device()
  let set = device.create_query_set(
    descriptor=@types.QuerySetDescriptor::new(
      kind=@types.QueryType::Occlusion,
      count=1,
    ),
  )
  let descriptor = @types.RenderPassDescriptor::new(
    color_attachments=[
      @types.ColorAttachment::new(view=colour_view(device).id()),
    ],
    occlusion_query_set=set.id(),
  )
  let unused = device.create_command_encoder()
  unused.begin_render_pass(descriptor~).end()
  let used = device.create_command_encoder()
  let pass = used.begin_render_pass(descriptor~)
  pass.begin_occlusion_query(query_index=0)
  pass.end_occlusion_query()
  pass.end()
  let a = unused.finish()
  let b = used.finish()
  set.destroy()
  device.queue().submit(command_buffers=[a])
  assert_eq(
    refusal_kind(fn() raise @core.Refused {
      device.queue().submit(command_buffers=[b])
    }),
    Some(@types.InvalidResource),
  )
}

///|
test "valid command buffers execute in order in one batch and remain inspectable" {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  let src = copy_buffer(device, 4)
  let mid = copy_buffer(device, 4)
  let dst = readback_buffer(device, 4)
  let data = b"\x11\x22\x33\x44"
  device.queue().write_buffer(buffer=src, offset=0, data~)
  let a = device.create_command_encoder(label="first")
  a.copy_buffer_to_buffer(
    source=src,
    source_offset=0,
    destination=mid,
    destination_offset=0,
    size=4,
  )
  let b = device.create_command_encoder()
  b.copy_buffer_to_buffer(
    source=mid,
    source_offset=0,
    destination=dst,
    destination_offset=0,
    size=4,
  )
  let first = a.finish()
  let second = b.finish()
  device.queue().submit(command_buffers=[first, second])
  assert_eq(backend.submitted().length(), 1)
  assert_eq(backend.submitted()[0].length(), 2)
  assert_eq(first.label, "first")
  assert_eq(first.commands.length(), 1)
  dst.map_read()
  assert_eq(dst.get_mapped_range(), data)
  dst.unmap()
}

///|
test "device loss takes priority over a repeated submit" {
  let other = device()
  let foreign = other.create_command_encoder().finish()
  let device = device()
  let buffer = device.create_command_encoder().finish()
  device.queue().submit(command_buffers=[buffer])
  device.destroy()
  try {
    device.queue().submit(command_buffers=[buffer, foreign])
    fail("a lost device must refuse work")
  } catch {
    @core.Refused::DeviceLost(..) => ()
    error => raise error
  }
  expect_invalid_submit(other.queue(), [foreign])
}
