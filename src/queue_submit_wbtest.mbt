// Copyright 2026 onenewcode
// SPDX-License-Identifier: Apache-2.0

// A submission consumes every command buffer, including on failure.

///|
fn expect_invalid_submit(
  queue : Queue,
  buffers : Array[CommandBuffer],
  index~ : Int32 = 0,
) -> Unit raise {
  try {
    queue.submit(command_buffers=buffers)
    fail("expected Queue.submit to reject this batch")
  } catch {
    @core.Refused::Validation(kind~, at~, ..) => {
      assert_eq(kind, @types.InvalidResource)
      assert_eq(at, "commandBuffers[\{index}]")
    }
    error => raise error
  }
}

///|
test "an empty submission reaches the memory queue" {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  device.queue().submit(command_buffers=[])
  assert_eq(backend.submitted().length(), 1)
  assert_eq(backend.submitted()[0].length(), 0)
}

///|
test "a second finish cannot produce another submission from the same encoder" {
  let device = device()
  let encoder = device.create_command_encoder()
  let same_encoder = encoder
  let first = encoder.finish()
  assert_eq(
    refusal_kind(fn() raise @core.Refused { same_encoder.finish() |> ignore }),
    Some(@types.EncoderFinished),
  )
  device.queue().submit(command_buffers=[first])
  expect_invalid_submit(device.queue(), [first])
}

///|
test "a failed finish also ends the encoder" {
  let device = device()
  let encoder = device.create_command_encoder()
  let pass = encoder.begin_compute_pass()
  assert_eq(
    refusal_kind(fn() raise @core.Refused { encoder.finish() |> ignore }),
    Some(@types.PassNotEnded),
  )
  pass.end()
  assert_eq(
    refusal_kind(fn() raise @core.Refused { encoder.finish() |> ignore }),
    Some(@types.EncoderFinished),
  )
}

///|
test "finish rejects unbalanced debug groups even after an unmatched pop" {
  let device = device()
  let encoder = device.create_command_encoder()
  encoder.pop_debug_group()
  encoder.push_debug_group(group_label="late")
  assert_eq(
    refusal_kind(fn() raise @core.Refused { encoder.finish() |> ignore }),
    Some(@types.InvalidPassState),
  )
  let open = device.create_command_encoder()
  open.push_debug_group(group_label="open")
  assert_eq(
    refusal_kind(fn() raise @core.Refused { open.finish() |> ignore }),
    Some(@types.InvalidPassState),
  )
  let balanced = device.create_command_encoder()
  balanced.push_debug_group(group_label="paired")
  balanced.pop_debug_group()
  device.queue().submit(command_buffers=[balanced.finish()])
}

///|
test "distinct empty command buffers with identical labels are valid together" {
  let device = device()
  let a = device.create_command_encoder(label="same").finish()
  let b = device.create_command_encoder(label="same").finish()
  let before = @debug.to_string(a)
  device.queue().submit(command_buffers=[a, b])
  assert_eq(@debug.to_string(a), before)
  assert_eq(before, "{ label: \"same\", commands: [] }")
}

///|
test "a duplicate command buffer invalidates the entire submission" {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  let buffer = device.create_command_encoder().finish()
  device.push_error_scope(filter=@types.ErrorFilter::Validation)
  expect_invalid_submit(device.queue(), [buffer, buffer], index=1)
  assert_eq(device.pop_error_scope().length(), 0)
  assert_eq(device.uncaptured_errors().length(), 0)
  expect_invalid_submit(device.queue(), [buffer])
  assert_eq(backend.submitted().length(), 0)
}

///|
test "nonadjacent duplicates consume the buffers before and after the error" {
  let device = device()
  let target = readback_buffer(device, 4)
  let sentinel = b"data"
  device.queue().write_buffer(buffer=target, offset=0, data=sentinel)
  let encoder = device.create_command_encoder()
  encoder.clear_buffer(buffer=target)
  let a = encoder.finish()
  let b = device.create_command_encoder().finish()
  let c = device.create_command_encoder().finish()
  expect_invalid_submit(device.queue(), [a, b, a, c], index=2)
  target.map_read()
  assert_eq(target.get_mapped_range(), sentinel)
  target.unmap()
  expect_invalid_submit(device.queue(), [b])
  expect_invalid_submit(device.queue(), [c])
}

///|
test "an alias cannot resubmit a command buffer through a fresh queue handle" {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  let buffer = device.create_command_encoder().finish()
  let batch = [buffer]
  let copied_batch = batch.copy()
  device.queue().submit(command_buffers=batch)
  expect_invalid_submit(device.queue(), copied_batch)
  assert_eq(backend.submitted().length(), 1)
}

///|
fn check_submit_owner(foreign_first : Bool) -> Unit raise {
  let backend = @memory.Backend::new()
  let instance = Instance::new(backend~)
  let first = instance.request_adapter().request_device()
  let second = instance.request_adapter().request_device()
  let own = first.create_command_encoder().finish()
  let other = second.create_command_encoder().finish()
  let batch = if foreign_first { [other, own] } else { [own, other] }
  expect_invalid_submit(
    first.queue(),
    batch,
    index=if foreign_first { 0 } else { 1 },
  )
  expect_invalid_submit(first.queue(), [own])
  expect_invalid_submit(second.queue(), [other])
  assert_eq(backend.submitted().length(), 0)
}

///|
test "a foreign command buffer in the first slot invalidates both buffers" {
  check_submit_owner(true)
}

///|
test "a foreign command buffer in the last slot invalidates both buffers" {
  check_submit_owner(false)
}

///|
test "a used command buffer invalidates fresh siblings in either order" {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  for used_first in [true, false] {
    let used = device.create_command_encoder().finish()
    let fresh = device.create_command_encoder().finish()
    device.queue().submit(command_buffers=[used])
    let batch = if used_first { [used, fresh] } else { [fresh, used] }
    expect_invalid_submit(
      device.queue(),
      batch,
      index=if used_first { 0 } else { 1 },
    )
    expect_invalid_submit(device.queue(), [fresh])
  }
  assert_eq(backend.submitted().length(), 2)
}

///|
fn check_failed_batch(invalid_first : Bool) -> Unit raise {
  let backend = @memory.Backend::new()
  let device = Instance::new(backend~).request_adapter().request_device()
  let target = readback_buffer(device, 4)
  let sentinel = b"\x11\x22\x33\x44"
  device.queue().write_buffer(buffer=target, offset=0, data=sentinel)
  let good_encoder = device.create_command_encoder()
  good_encoder.clear_buffer(buffer=target)
  let good = good_encoder.finish()
  let doomed = copy_buffer(device, 4)
  let bad_encoder = device.create_command_encoder()
  bad_encoder.clear_buffer(buffer=doomed)
  let bad = bad_encoder.finish()
  doomed.destroy()
  let batch = if invalid_first { [bad, good] } else { [good, bad] }
  try {
    device.queue().submit(command_buffers=batch)
    fail("the destroyed buffer must cause a validation error")
  } catch {
    @core.Refused::Validation(kind~, at~, ..) => {
      assert_eq(kind, @types.InvalidResource)
      assert_eq(at, "buffer")
    }
    error => raise error
  }
  assert_eq(backend.submitted().length(), 0)
  target.map_read()
  assert_eq(target.get_mapped_range(), sentinel)
  target.unmap()
  expect_invalid_submit(device.queue(), [good])
  // A retry must fail on the command buffer itself, before resource lookup.
  expect_invalid_submit(device.queue(), [bad])
  assert_eq(backend.submitted().length(), 0)
}

///|
test "a resource error at the start consumes later buffers without executing them" {
  check_failed_batch(true)
}

///|
test "a resource error at the end consumes earlier buffers without executing them" {
  check_failed_batch(false)
}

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
