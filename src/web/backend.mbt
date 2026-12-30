// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Injectable browser `navigator.gpu` port.
///
/// Hosts running in a browser supply a JS-backed implementation; unit tests and
/// non-JS targets inject a deterministic in-memory fake without linking
/// unverified browser-only FFI externs.
pub(open) trait WebPort {
  fn available(Self) -> Bool
  fn reason(Self) -> String
  fn adapter_info(Self) -> WebAdapterInfo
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
/// The browser WebGPU backend over an injectable `WebPort`.
pub struct WebBackend {
  port : &WebPort
  async_queue : WebAsyncQueue
}

///|
/// Build a `WebBackend` around an injected `WebPort`.
pub fn WebBackend::new(port~ : &WebPort) -> WebBackend {
  { port, async_queue: WebAsyncQueue::new(), }
}

///|
pub fn WebBackend::available(self : WebBackend) -> Bool {
  self.port.available()
}

///|
pub fn WebBackend::reason(self : WebBackend) -> String {
  self.port.reason()
}

///|
pub fn WebBackend::adapter_info(self : WebBackend) -> WebAdapterInfo {
  self.port.adapter_info()
}

///|
pub fn WebBackend::async_queue(self : WebBackend) -> WebAsyncQueue {
  self.async_queue
}

///|
/// Create a `WebCanvas` surface bound to this backend's `WebPort`.
pub fn WebBackend::create_canvas(
  self : WebBackend,
  target~ : WebCanvasTarget,
  width~ : Int32,
  height~ : Int32,
) -> WebCanvas {
  WebCanvas::new(port=self.port, target~, width~, height~)
}

///|
/// Schedule an async pipeline or mapping operation on the backend's promise queue.
pub fn WebBackend::schedule_op(self : WebBackend, op : WebOp) -> UInt64 {
  self.async_queue.enqueue(op)
}

///|
/// Default unbound handle when no host `WebPort` is injected.
pub fn open() -> @hal.Unbound {
  @hal.Unbound::new(
    name="web",
    reason="web: the navigator.gpu bridge is not written yet; the seam is web",
  )
}

///|
pub impl @hal.Hal for WebBackend with fn name(_self) {
  "web"
}

///|
pub impl @hal.Hal for WebBackend with fn limits(self) {
  self.port.limits()
}

///|
pub impl @hal.Hal for WebBackend with fn features(self) {
  self.port.features()
}

///|
pub impl @hal.Hal for WebBackend with fn create_buffer(self, desc) -> @types.BufferId raise @hal.HalError {
  self.port.create_buffer(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn destroy_buffer(self, id) {
  self.port.destroy_buffer(id)
}

///|
pub impl @hal.Hal for WebBackend with fn write_buffer(self, id, offset, data) -> Unit raise @hal.HalError {
  self.port.write_buffer(id, offset, data)
}

///|
pub impl @hal.Hal for WebBackend with fn read_buffer(self, id, offset, size) -> Bytes raise @hal.HalError {
  self.port.read_buffer(id, offset, size)
}

///|
pub impl @hal.Hal for WebBackend with fn create_texture(self, desc) -> @types.TextureId raise @hal.HalError {
  self.port.create_texture(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn adopt_texture(self, id, desc) -> Unit raise @hal.HalError {
  self.port.adopt_texture(id, desc)
}

///|
pub impl @hal.Hal for WebBackend with fn destroy_texture(self, id) {
  self.port.destroy_texture(id)
}

///|
pub impl @hal.Hal for WebBackend with fn create_texture_view(
  self,
  texture,
  desc,
) -> @types.TextureViewId raise @hal.HalError {
  self.port.create_texture_view(texture, desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_sampler(self, desc) -> @types.SamplerId raise @hal.HalError {
  self.port.create_sampler(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_shader_module(
  self,
  desc,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  self.port.create_shader_module(desc, features?)
}

///|
pub impl @hal.Hal for WebBackend with fn compilation_info(self, id) {
  self.port.compilation_info(id)
}

///|
pub impl @hal.Hal for WebBackend with fn create_bind_group_layout(self, desc) -> @types.BindGroupLayoutId raise @hal.HalError {
  self.port.create_bind_group_layout(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_bind_group(self, desc) -> @types.BindGroupId raise @hal.HalError {
  self.port.create_bind_group(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_pipeline_layout(self, desc) -> @types.PipelineLayoutId raise @hal.HalError {
  self.port.create_pipeline_layout(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_render_pipeline(self, desc) -> @types.RenderPipelineId raise @hal.HalError {
  self.port.create_render_pipeline(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_compute_pipeline(self, desc) -> @types.ComputePipelineId raise @hal.HalError {
  self.port.create_compute_pipeline(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_query_set(self, desc) -> @types.QuerySetId raise @hal.HalError {
  self.port.create_query_set(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn create_external_texture(self, desc) -> @types.ExternalTextureId raise @hal.HalError {
  self.port.create_external_texture(desc)
}

///|
pub impl @hal.Hal for WebBackend with fn destroy_external_texture(self, id) {
  self.port.destroy_external_texture(id)
}

///|
pub impl @hal.Hal for WebBackend with fn submit(self, commands) -> Unit raise @hal.HalError {
  self.port.submit(commands)
}

///|
pub impl @hal.Hal for WebBackend with fn wait(self) -> Unit raise @hal.HalError {
  self.port.wait()
}

///|
pub impl @hal.Hal for WebBackend with fn read_texture(
  self,
  id,
  origin,
  size,
  mip_level,
) -> Bytes raise @hal.HalError {
  self.port.read_texture(id, origin, size, mip_level)
}

///|
pub impl @hal.Hal for WebBackend with fn write_texture(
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
pub extend WebBackend with @hal.Hal::{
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
