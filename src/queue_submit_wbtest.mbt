// Copyright 2026 Leo Cheng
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
