// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct FakeDx12Port {
  info : Dx12AdapterInfo
  is_available : Bool
  mut next_id : UInt64
  buffers : Map[UInt64, Bytes]
}

///|
fn FakeDx12Port::new(
  kind~ : Dx12AdapterKind = Dx12AdapterKind::Warp,
  available~ : Bool = true,
) -> FakeDx12Port {
  {
    info: Dx12AdapterInfo::new(kind~),
    is_available: available,
    next_id: 1UL,
    buffers: Map([]),
  }
}

///|
impl Dx12Port for FakeDx12Port with fn available(self) {
  self.is_available
}

///|
impl Dx12Port for FakeDx12Port with fn reason(self) {
  if self.is_available {
    ""
  } else {
    "dx12: adapter unavailable"
  }
}

///|
impl Dx12Port for FakeDx12Port with fn adapter_info(self) {
  self.info
}

///|
impl Dx12Port for FakeDx12Port with fn limits(_self) {
  @types.Limits::webgpu()
}

///|
impl Dx12Port for FakeDx12Port with fn features(_self) {
  @types.Features::of(@types.FeatureName::ShaderF16) |
  @types.Features::of(@types.FeatureName::Subgroups)
}

///|
impl Dx12Port for FakeDx12Port with fn create_buffer(self, desc) -> @types.BufferId raise @hal.HalError {
  if !self.is_available {
    raise @hal.HalError::unsupported(Dx12Port::reason(self))
  }
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  self.buffers[id] = Bytes::make(desc.size, b'\x00')
  @types.BufferId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn destroy_buffer(self, id) {
  self.buffers.remove(id.raw())
}

///|
impl Dx12Port for FakeDx12Port with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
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
impl Dx12Port for FakeDx12Port with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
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
impl Dx12Port for FakeDx12Port with fn create_texture(self, _desc) -> @types.TextureId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.TextureId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn adopt_texture(_self, _id, _desc) -> Unit raise @hal.HalError {
  ()
}

///|
impl Dx12Port for FakeDx12Port with fn destroy_texture(_self, _id) {
  ()
}

///|
impl Dx12Port for FakeDx12Port with fn create_texture_view(self, _tex, _desc) -> @types.TextureViewId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.TextureViewId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_sampler(self, _desc) -> @types.SamplerId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.SamplerId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_shader_module(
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
impl Dx12Port for FakeDx12Port with fn compilation_info(_self, _id) {
  []
}

///|
impl Dx12Port for FakeDx12Port with fn create_bind_group_layout(self, _desc) -> @types.BindGroupLayoutId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.BindGroupLayoutId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_bind_group(self, _desc) -> @types.BindGroupId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.BindGroupId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_pipeline_layout(self, _desc) -> @types.PipelineLayoutId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.PipelineLayoutId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_render_pipeline(self, _desc) -> @types.RenderPipelineId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.RenderPipelineId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_compute_pipeline(self, _desc) -> @types.ComputePipelineId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.ComputePipelineId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_query_set(self, _desc) -> @types.QuerySetId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.QuerySetId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn create_external_texture(self, _desc) -> @types.ExternalTextureId raise @hal.HalError {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  @types.ExternalTextureId::from_raw(id)
}

///|
impl Dx12Port for FakeDx12Port with fn destroy_external_texture(_self, _id) {
  ()
}

///|
impl Dx12Port for FakeDx12Port with fn submit(_self, _commands) -> Unit raise @hal.HalError {
  ()
}

///|
impl Dx12Port for FakeDx12Port with fn wait(_self) -> Unit raise @hal.HalError {
  ()
}

///|
impl Dx12Port for FakeDx12Port with fn read_texture(
  _self,
  _id,
  _origin,
  _size,
  _mip,
) -> Bytes raise @hal.HalError {
  b""
}

///|
impl Dx12Port for FakeDx12Port with fn write_texture(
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
test "dx12 backend delegates to injected WARP and hardware ports" {
  let warp = Dx12Backend::new(
    port=FakeDx12Port::new(kind=Dx12AdapterKind::Warp),
  )
  assert_true(warp.is_warp())
  assert_eq(warp.name(), "dx12")
  let id = warp.create_buffer(
    @types.BufferDescriptor::new(
      size=4,
      usage=@types.BufferUsages::copy_dst() | @types.BufferUsages::map_read(),
    ),
  )
  warp.write_buffer(id, 0, b"\x0A\x0B\x0C\x0D")
  assert_eq(warp.read_buffer(id, 0, 4), b"\x0A\x0B\x0C\x0D")
  warp.destroy_buffer(id)
  let hw = Dx12Backend::new(
    port=FakeDx12Port::new(kind=Dx12AdapterKind::Hardware),
  )
  assert_false(hw.is_warp())
}

///|
test "dx12 format, heap, and barrier conversions" {
  assert_eq(to_dxgi_format(@types.TextureFormat::Bgra8unorm), 87)
  assert_eq(to_dxgi_format(@types.TextureFormat::Rgba16float), 10)
  assert_eq(
    to_heap_type(@types.BufferUsages::map_read()),
    Dx12HeapType::Readback,
  )
  assert_eq(
    to_heap_type(@types.BufferUsages::map_write()),
    Dx12HeapType::Upload,
  )
  assert_eq(to_heap_type(@types.BufferUsages::vertex()), Dx12HeapType::Default)
  let flags = to_resource_flags(
    @types.TextureUsages::render_attachment() |
    @types.TextureUsages::storage_binding(),
  )
  assert_eq(flags, 0x5U)
  let list = Dx12BarrierList::new()
  assert_false(
    list.transition(
      resource=1UL,
      before=Dx12State::Common,
      after=Dx12State::Common,
    ),
  )
  assert_true(
    list.transition(
      resource=1UL,
      before=Dx12State::Common,
      after=Dx12State::RenderTarget,
    ),
  )
  list.uav(resource=2UL)
  assert_eq(list.length(), 2)
}

///|
test "dx12 flip-model surface configures, resizes, acquires, and presents" {
  let backend = Dx12Backend::new(port=FakeDx12Port::new())
  let surface = backend.create_surface(
    label="hwnd-1",
    hwnd=0x1234UL,
    width=1280,
    height=720,
    buffer_count=3,
    allow_tearing=true,
  )
  assert_eq(surface.buffer_count(), 3)
  assert_true(surface.allow_tearing())
  surface.configure(
    @types.SurfaceConfiguration::new(format=@types.TextureFormat::Bgra8unorm),
  )
  let f1 = surface.acquire()
  assert_false(f1.suboptimal)
  surface.resize(width=1920, height=1080)
  let f2 = surface.acquire()
  assert_true(f2.suboptimal)
  surface.present(f1.texture)
  surface.unconfigure()
}
