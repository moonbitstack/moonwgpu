// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct FakeWebPort {
  is_available : Bool
  mut next_id : UInt64
  buffers : Map[UInt64, Bytes]
  mut submitted : Int32
}

///|
fn FakeWebPort::new(available~ : Bool = true) -> FakeWebPort {
  { is_available: available, next_id: 1UL, buffers: Map([]), submitted: 0, }
}

///|
impl WebPort for FakeWebPort with fn available(self) {
  self.is_available
}

///|
impl WebPort for FakeWebPort with fn reason(self) {
  if self.is_available {
    ""
  } else {
    "web: navigator.gpu unavailable"
  }
}

///|
impl WebPort for FakeWebPort with fn adapter_info(_self) {
  WebAdapterInfo::new(
    vendor="test",
    device="fake-webgpu",
    description="injected WebPort",
    is_fallback=true,
  )
}

///|
impl WebPort for FakeWebPort with fn limits(_self) {
  @types.Limits::webgpu()
}

///|
impl WebPort for FakeWebPort with fn features(_self) {
  @types.Features::of(@types.FeatureName::ShaderF16)
}

///|
impl WebPort for FakeWebPort with fn create_buffer(self, desc) -> @types.BufferId raise @hal.HalError {
  if !self.is_available {
    raise @hal.HalError::unsupported(WebPort::reason(self))
  }
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  self.buffers[id] = Bytes::make(desc.size, b'\x00')
  @types.BufferId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn destroy_buffer(self, id) {
  self.buffers.remove(id.raw())
}

///|
impl WebPort for FakeWebPort with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  match self.buffers.get(id.raw()) {
    Some(existing) => {
      let arr = existing.to_array()
      for i in 0..<data.length() {
        arr[offset + i] = data[i]
      }
      self.buffers[id.raw()] = Bytes::from_array(arr)
    }
    None => raise @hal.HalError::missing("buffer")
  }
}

///|
impl WebPort for FakeWebPort with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  match self.buffers.get(id.raw()) {
    Some(existing) => {
      let out = Array::make(size, b'\x00')
      for i in 0..<size {
        out[i] = existing[offset + i]
      }
      Bytes::from_array(out)
    }
    None => raise @hal.HalError::missing("buffer")
  }
}

///|
impl WebPort for FakeWebPort with fn create_texture(self, _desc) -> @types.TextureId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.TextureId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn adopt_texture(_self, _id, _desc) -> Unit raise @hal.HalError {
  ()
}

///|
impl WebPort for FakeWebPort with fn destroy_texture(_self, _id) {
  ()
}

///|
impl WebPort for FakeWebPort with fn create_texture_view(self, _tex, _desc) -> @types.TextureViewId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.TextureViewId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_sampler(self, _desc) -> @types.SamplerId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.SamplerId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_shader_module(
  self,
  _desc,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  ignore(features)
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.ShaderModuleId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn compilation_info(_self, _id) {
  []
}

///|
impl WebPort for FakeWebPort with fn create_bind_group_layout(self, _desc) -> @types.BindGroupLayoutId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.BindGroupLayoutId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_bind_group(self, _desc) -> @types.BindGroupId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.BindGroupId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_pipeline_layout(self, _desc) -> @types.PipelineLayoutId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.PipelineLayoutId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_render_pipeline(self, _desc) -> @types.RenderPipelineId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.RenderPipelineId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_compute_pipeline(self, _desc) -> @types.ComputePipelineId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.ComputePipelineId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_query_set(self, _desc) -> @types.QuerySetId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.QuerySetId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn create_external_texture(self, _desc) -> @types.ExternalTextureId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.ExternalTextureId::from_raw(id)
}

///|
impl WebPort for FakeWebPort with fn destroy_external_texture(_self, _id) {
  ()
}

///|
impl WebPort for FakeWebPort with fn submit(self, commands) -> Unit raise @hal.HalError {
  self.submitted += commands.length()
}

///|
impl WebPort for FakeWebPort with fn wait(_self) -> Unit raise @hal.HalError {
  ()
}

///|
impl WebPort for FakeWebPort with fn read_texture(
  _self,
  _id,
  _origin,
  _size,
  _mip,
) -> Bytes raise @hal.HalError {
  b""
}

///|
impl WebPort for FakeWebPort with fn write_texture(
  _self,
  _id,
  _origin,
  _size,
  _mip,
  _data,
) -> Unit raise @hal.HalError {
  ()
}

///|
test "web backend delegates Hal operations to injected WebPort" {
  let port = FakeWebPort::new()
  let backend = WebBackend::new(port~)
  assert_true(backend.available())
  assert_eq(backend.adapter_info().device, "fake-webgpu")
  let id = backend.create_buffer(
    @types.BufferDescriptor::new(
      size=4,
      usage=@types.BufferUsages::copy_dst() | @types.BufferUsages::map_read(),
    ),
  )
  backend.write_buffer(id, 0, b"\x01\x02\x03\x04")
  assert_eq(backend.read_buffer(id, 0, 4), b"\x01\x02\x03\x04")
  backend.submit([])
  assert_eq(port.submitted, 0)
  backend.destroy_buffer(id)
}

///|
test "web async queue tracks pending, resolved, and rejected jobs" {
  let backend = WebBackend::new(port=FakeWebPort::new())
  let q = backend.async_queue()
  let j1 = backend.schedule_op(WebOp::MapAsync)
  let j2 = backend.schedule_op(WebOp::CreateRenderPipelineAsync)
  assert_eq(q.pending_count(), 2)
  assert_true(q.resolve(j1))
  assert_true(q.reject(j2, "compile error"))
  assert_eq(q.state(j1), Some(WebAsyncState::Resolved))
  assert_eq(q.state(j2), Some(WebAsyncState::Rejected("compile error")))
  assert_eq(q.pending_count(), 0)
  assert_eq(q.drain_completed().length(), 2)
}

///|
test "web canvas configures, resizes, acquires, and presents" {
  let backend = WebBackend::new(port=FakeWebPort::new())
  let canvas = backend.create_canvas(
    target=WebCanvasTarget::HtmlCanvasElement(selector="#gpu"),
    width=640,
    height=480,
  )
  canvas.configure(
    @types.SurfaceConfiguration::new(format=@types.TextureFormat::Bgra8unorm),
  )
  let f1 = canvas.acquire()
  assert_false(f1.suboptimal)
  canvas.mark_resized(width=800, height=600)
  let f2 = canvas.acquire()
  assert_eq(f2.texture, f1.texture)
  assert_true(f2.suboptimal)
  canvas.present(f1.texture)
  canvas.unconfigure()
}
