// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Injectable Direct3D 12 / DXGI adapter port.
///
/// Windows hosts supply a native `d3d12.dll`/`dxgi.dll` implementation (hardware
/// or `WARP`); Linux, macOS, and non-native CI targets inject a deterministic
/// fake without linking Win32-only C stubs.
pub(open) trait Dx12Port {
  fn available(Self) -> Bool
  fn reason(Self) -> String
  fn adapter_info(Self) -> Dx12AdapterInfo
  fn limits(Self) -> @types.Limits
  fn features(Self) -> @types.Features
  fn create_buffer(Self, @types.BufferDescriptor) -> @types.BufferId raise @hal.HalError
  fn destroy_buffer(Self, @types.BufferId) -> Unit
  fn write_buffer(Self, @types.BufferId, Int32, Bytes) -> Unit raise @hal.HalError
  fn read_buffer(Self, @types.BufferId, Int32, Int32) -> Bytes raise @hal.HalError
  fn create_texture(Self, @types.TextureDescriptor) -> @types.TextureId raise @hal.HalError
  fn adopt_texture(Self, @types.TextureId, @types.TextureDescriptor) -> Unit raise @hal.HalError
  fn destroy_texture(Self, @types.TextureId) -> Unit
  fn create_texture_view(Self, @types.TextureId, @types.TextureViewDescriptor) -> @types.TextureViewId raise @hal.HalError
  fn create_sampler(Self, @types.SamplerDescriptor) -> @types.SamplerId raise @hal.HalError
  fn create_shader_module(
    Self,
    @types.ShaderModuleDescriptor,
    features? : @types.Features,
  ) -> @types.ShaderModuleId raise @hal.HalError
  fn compilation_info(Self, @types.ShaderModuleId) -> Array[
    @types.CompilationMessage,
  ]
  fn create_bind_group_layout(Self, @types.BindGroupLayoutDescriptor) -> @types.BindGroupLayoutId raise @hal.HalError
  fn create_bind_group(Self, @types.BindGroupDescriptor) -> @types.BindGroupId raise @hal.HalError
  fn create_pipeline_layout(Self, @types.PipelineLayoutDescriptor) -> @types.PipelineLayoutId raise @hal.HalError
  fn create_render_pipeline(Self, @types.RenderPipelineDescriptor) -> @types.RenderPipelineId raise @hal.HalError
  fn create_compute_pipeline(Self, @types.ComputePipelineDescriptor) -> @types.ComputePipelineId raise @hal.HalError
  fn create_query_set(Self, @types.QuerySetDescriptor) -> @types.QuerySetId raise @hal.HalError
  fn create_external_texture(Self, @types.ExternalTextureDescriptor) -> @types.ExternalTextureId raise @hal.HalError
  fn destroy_external_texture(Self, @types.ExternalTextureId) -> Unit
  fn submit(Self, Array[@types.Command]) -> Unit raise @hal.HalError
  fn wait(Self) -> Unit raise @hal.HalError
  fn read_texture(
    Self,
    @types.TextureId,
    @types.Origin3d,
    @types.Extent3d,
    Int32,
  ) -> Bytes raise @hal.HalError
  fn write_texture(
    Self,
    @types.TextureId,
    @types.Origin3d,
    @types.Extent3d,
    Int32,
    Bytes,
  ) -> Unit raise @hal.HalError
}

///|
/// The Direct3D 12 backend over an injectable `Dx12Port`.
pub struct Dx12Backend {
  port : &Dx12Port
  barriers : Dx12BarrierList
}

///|
pub fn Dx12Backend::new(port~ : &Dx12Port) -> Dx12Backend {
  { port, barriers: Dx12BarrierList::new(), }
}

///|
pub fn Dx12Backend::available(self : Dx12Backend) -> Bool {
  self.port.available()
}

///|
pub fn Dx12Backend::reason(self : Dx12Backend) -> String {
  self.port.reason()
}

///|
pub fn Dx12Backend::adapter_info(self : Dx12Backend) -> Dx12AdapterInfo {
  self.port.adapter_info()
}

///|
pub fn Dx12Backend::adapter_kind(self : Dx12Backend) -> Dx12AdapterKind {
  self.port.adapter_info().kind
}

///|
pub fn Dx12Backend::is_warp(self : Dx12Backend) -> Bool {
  self.port.adapter_info().kind == Dx12AdapterKind::Warp
}

///|
pub fn Dx12Backend::barriers(self : Dx12Backend) -> Dx12BarrierList {
  self.barriers
}

///|
/// Create a DXGI Flip-Model swapchain surface bound to this backend's `Dx12Port`.
pub fn Dx12Backend::create_surface(
  self : Dx12Backend,
  label~ : String = "dx12-surface",
  hwnd~ : UInt64 = 0UL,
  width~ : Int32,
  height~ : Int32,
  buffer_count~ : Int32 = 2,
  allow_tearing~ : Bool = false,
) -> Dx12Surface {
  Dx12Surface::new(
    port=self.port,
    label~,
    hwnd~,
    width~,
    height~,
    buffer_count~,
    allow_tearing~,
  )
}

///|
/// Default unbound handle when no native D3D12 stub or `Dx12Port` is injected.
pub fn open() -> @hal.Unbound {
  @hal.Unbound::new(
    name="dx12",
    reason="dx12: the D3D12 stub is not bound yet; the seam is hal/dx12",
  )
}

///|
pub impl @hal.Hal for Dx12Backend with fn name(_self) {
  "dx12"
}

///|
pub impl @hal.Hal for Dx12Backend with fn limits(self) {
  self.port.limits()
}

///|
pub impl @hal.Hal for Dx12Backend with fn features(self) {
  self.port.features()
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_buffer(self, desc) -> @types.BufferId raise @hal.HalError {
  self.port.create_buffer(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn destroy_buffer(self, id) {
  self.port.destroy_buffer(id)
}

///|
pub impl @hal.Hal for Dx12Backend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  self.port.write_buffer(id, offset, data)
}

///|
pub impl @hal.Hal for Dx12Backend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  self.port.read_buffer(id, offset, size)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_texture(self, desc) -> @types.TextureId raise @hal.HalError {
  self.port.create_texture(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn adopt_texture(self, id, desc) -> Unit raise @hal.HalError {
  self.port.adopt_texture(id, desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn destroy_texture(self, id) {
  self.port.destroy_texture(id)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_texture_view(
  self,
  texture,
  desc,
) -> @types.TextureViewId raise @hal.HalError {
  self.port.create_texture_view(texture, desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_sampler(self, desc) -> @types.SamplerId raise @hal.HalError {
  self.port.create_sampler(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_shader_module(
  self,
  desc,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  self.port.create_shader_module(desc, features?)
}

///|
pub impl @hal.Hal for Dx12Backend with fn compilation_info(self, id) {
  self.port.compilation_info(id)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_bind_group_layout(self, desc) -> @types.BindGroupLayoutId raise @hal.HalError {
  self.port.create_bind_group_layout(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_bind_group(self, desc) -> @types.BindGroupId raise @hal.HalError {
  self.port.create_bind_group(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_pipeline_layout(self, desc) -> @types.PipelineLayoutId raise @hal.HalError {
  self.port.create_pipeline_layout(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_render_pipeline(self, desc) -> @types.RenderPipelineId raise @hal.HalError {
  self.port.create_render_pipeline(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_compute_pipeline(self, desc) -> @types.ComputePipelineId raise @hal.HalError {
  self.port.create_compute_pipeline(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_query_set(self, desc) -> @types.QuerySetId raise @hal.HalError {
  self.port.create_query_set(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn create_external_texture(self, desc) -> @types.ExternalTextureId raise @hal.HalError {
  self.port.create_external_texture(desc)
}

///|
pub impl @hal.Hal for Dx12Backend with fn destroy_external_texture(self, id) {
  self.port.destroy_external_texture(id)
}

///|
pub impl @hal.Hal for Dx12Backend with fn submit(self, commands) -> Unit raise @hal.HalError {
  self.port.submit(commands)
}

///|
pub impl @hal.Hal for Dx12Backend with fn wait(self) -> Unit raise @hal.HalError {
  self.port.wait()
}

///|
pub impl @hal.Hal for Dx12Backend with fn read_texture(
  self,
  id,
  origin,
  size,
  mip_level,
) -> Bytes raise @hal.HalError {
  self.port.read_texture(id, origin, size, mip_level)
}

///|
pub impl @hal.Hal for Dx12Backend with fn write_texture(
  self,
  id,
  origin,
  size,
  mip_level,
  data,
) -> Unit raise @hal.HalError {
  self.port.write_texture(id, origin, size, mip_level, data)
}

///|
#doc(hidden)
pub extend Dx12Backend with @hal.Hal::{
  name,
  limits,
  features,
  create_buffer,
  destroy_buffer,
  write_buffer,
  read_buffer,
  create_texture,
  adopt_texture,
  destroy_texture,
  create_texture_view,
  create_sampler,
  create_shader_module,
  compilation_info,
  create_bind_group_layout,
  create_bind_group,
  create_pipeline_layout,
  create_render_pipeline,
  create_compute_pipeline,
  create_query_set,
  create_external_texture,
  destroy_external_texture,
  submit,
  wait,
  read_texture,
  write_texture,
}
