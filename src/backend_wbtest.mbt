// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// A backend that is missing still explains itself at construction; a backend
// with a device reports that it is available instead.

///|
test "the metal backend reports a device or a reason" {
  let backend = @metal.open()
  assert_eq(backend.name(), "metal")
  let instance = Instance::new(backend~)
  assert_eq(instance.backend_name(), "metal")
  if backend.available() {
    assert_true(backend.reason().is_empty())
    backend.close()
  } else {
    assert_true(backend.reason().contains("metal"))
    let device = instance.request_adapter().request_device()
    try {
      device.create_buffer(
        descriptor=@types.BufferDescriptor::new(
          size=16,
          usage=@types.BufferUsages::copy_dst(),
        ),
      )
      |> ignore
      fail("a backend with no binding created a buffer")
    } catch {
      @core.Refused::Internal(message~) =>
        assert_true(message.contains("metal"))
      _ => fail("the refusal did not carry the backend's reason")
    }
  }
}

///|
test "an unbound backend refuses at the call, not at construction" {
  let backend = @hal.Unbound::new(
    name="unbound",
    reason="unbound: no host binding is present",
  )
  assert_eq(backend.name(), "unbound")
  assert_true(backend.reason().contains("unbound"))
  let device = Instance::new(backend~).request_adapter().request_device()
  try {
    device.create_buffer(
      descriptor=@types.BufferDescriptor::new(
        size=16,
        usage=@types.BufferUsages::copy_dst(),
      ),
    )
    |> ignore
    fail("an unbound backend created a buffer")
  } catch {
    @core.Refused::Internal(message~) =>
      assert_true(message.contains("unbound"))
    _ => fail("the refusal did not carry the backend's reason")
  }
}

///|
test "the browser backend names its own gap" {
  let backend = @web.open()
  assert_eq(backend.name(), "web")
  assert_true(backend.reason().contains("navigator.gpu"))
}

///|
/// Whichever way the machine answers, the backend answers: a device where the
/// loader and a driver are present, and a reason everywhere else.
test "the vulkan backend reports a device or the reason there is none" {
  let backend = @vulkan.open()
  assert_eq(backend.name(), "vulkan")
  if backend.available() {
    assert_true(backend.device_name().length() > 0)
    backend.close()
  } else {
    assert_true(backend.reason().contains("vulkan"))
  }
}
