// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// A device: the object that makes resources and records work.
///
/// The state lives in a `@core.Hub`, so copying a `Device` copies a handle and
/// not a device. That is the same arrangement the specification has, where
/// every object carries a reference to its device.
pub struct Device {
  hub : @core.Hub
  label : String
  default_queue_label : String
}

///|
/// The device's label.
pub fn Device::label(self : Device) -> String {
  self.label
}

///|
/// The limits the device was created with.
pub fn Device::limits(self : Device) -> @types.Limits {
  self.hub.limits()
}

///|
/// The features the device was created with.
pub fn Device::features(self : Device) -> @types.Features {
  self.hub.features()
}

///|
/// The queue work is submitted to. One device has one queue.
pub fn Device::queue(self : Device) -> Queue {
  { device: self, label: self.default_queue_label, }
}

///|
/// The backend's name, for diagnostics.
pub fn Device::backend_name(self : Device) -> String {
  self.hub.backend_name()
}

///|
/// Lose the device: every later call is refused, as after a real device loss.
pub fn Device::destroy(self : Device) -> Unit {
  self.hub.lose()
}

///|
/// Whether the device has been lost.
pub fn Device::lost(self : Device) -> Bool {
  self.hub.lost
}

///|
/// `GPUDevice.lost`: why the device is gone, or `None` while it is alive.
///
/// The specification resolves a promise with this object; a device whose
/// timeline runs in the caller's thread can answer it at once.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-lost
pub fn Device::lost_info(self : Device) -> @types.DeviceLostInfo? {
  if self.hub.lost {
    Some(
      @types.DeviceLostInfo::new(
        reason=@types.DeviceLostReason::Destroyed,
        message="the device was destroyed",
      ),
    )
  } else {
    None
  }
}

///|
/// Whether the device has been destroyed, `GPUBufferMapState`'s neighbour in
/// the specification's device object. A destroyed device is a lost one.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-destroyed
pub fn Device::destroyed(self : Device) -> Bool {
  self.hub.lost
}

///|
/// The errors no error scope collected, oldest first. The specification delivers
/// these to `onuncapturederror`; this library keeps them and hands them over.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-onuncapturederror
pub fn Device::uncaptured_errors(self : Device) -> Array[@core.Refused] {
  self.hub.uncaptured_errors()
}

///|
/// Set, or with `None` clear, the handler an uncaptured error is handed to.
/// It stands where the specification's `onuncapturederror` event listener does,
/// and runs on the thread that caused the error.
pub fn Device::set_uncapturederror_handler(
  self : Device,
  handler : ((@core.Refused) -> Unit)?,
) -> Unit {
  self.hub.set_handler(handler)
}

///|
/// The handler set by `set_uncapturederror_handler`, if any.
pub fn Device::uncapturederror_handler(
  self : Device,
) -> ((@core.Refused) -> Unit)? {
  self.hub.handler()
}

///|
/// Forget the uncaptured errors kept so far.
pub fn Device::clear_uncaptured_errors(self : Device) -> Unit {
  self.hub.clear_uncaptured_errors()
}

///|
/// Hand a refusal to the device's error scopes.
///
/// The two error models this library serves are not the same one. A MoonBit
/// caller gets its refusals raised, at the call that made them, and never has
/// to ask. A caller written against the specification never sees a raise: the
/// failing call returns an invalid object and the error arrives later, from
/// `pop_error_scope`. This is the bridge - it records an error in the innermost
/// scope whose filter accepts it, or among the device's uncaptured errors when
/// no scope is open - and hands the error back so that a host can both record
/// it and report it.
pub fn Device::report_error(
  self : Device,
  error : @core.Refused,
) -> @core.Refused {
  self.hub.report(error)
}

///|
/// Push an error scope: the errors the device itself generates while it is on
/// top are collected for `pop_error_scope` instead of being lost.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-pusherrorscope
pub fn Device::push_error_scope(
  self : Device,
  filter~ : @types.ErrorFilter = @types.ErrorFilter::Validation,
) -> Unit {
  self.hub.push_error_scope(filter)
}

///|
/// Pop the innermost error scope and hand back what it collected.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-poperrorscope
pub fn Device::pop_error_scope(
  self : Device,
) -> Array[@core.Refused] raise @core.Refused {
  self.hub.pop_error_scope()
}

///|
/// A `GPUBufferDescriptor` to a buffer.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-createbuffer
#callsite(autofill(loc))
pub fn Device::create_buffer(
  self : Device,
  descriptor~ : @types.BufferDescriptor,
  loc~ : SourceLoc,
) -> Buffer raise @core.Refused {
  ignore(loc)
  let id = self.hub.create_buffer(descriptor)
  {
    device: self,
    id,
    size: descriptor.size,
    usage: descriptor.usage,
    mapped: if descriptor.mapped_at_creation {
      Some(Bytes::make(descriptor.size, b'\x00'))
    } else {
      None
    },
    mapped_offset: 0,
    mapped_size: if descriptor.mapped_at_creation {
      descriptor.size
    } else {
      0
    },
    mapped_for_write: descriptor.mapped_at_creation,
    destroyed: false,
  }
}

///|
/// A `GPUTextureDescriptor` to a texture.
pub fn Device::create_texture(
  self : Device,
  descriptor~ : @types.TextureDescriptor,
) -> Texture raise @core.Refused {
  let id = self.hub.create_texture(descriptor)
  { device: self, id, descriptor, destroyed: false, }
}

///|
/// Request a device from `self`, run `f`, and destroy the device via `defer`
/// even if `f` raises.
#callsite(autofill(loc))
pub fn[R] Adapter::with_device(
  self : Adapter,
  f : (Device) -> R raise,
  descriptor~ : DeviceDescriptor = DeviceDescriptor::new(),
  loc~ : SourceLoc,
) -> R raise {
  let device = self.request_device(descriptor~, loc~)
  defer device.destroy()
  f(device)
}

///|
/// Create a `Buffer`, run `f`, and destroy the buffer via `defer` even if `f` raises.
#callsite(autofill(loc))
pub fn[R] Device::with_buffer(
  self : Device,
  descriptor~ : @types.BufferDescriptor,
  f : (Buffer) -> R raise,
  loc~ : SourceLoc,
) -> R raise {
  let buf = self.create_buffer(descriptor~, loc~)
  defer buf.destroy()
  f(buf)
}

///|
/// Create a `Texture`, run `f`, and destroy the texture via `defer` even if `f` raises.
#callsite(autofill(loc))
pub fn[R] Device::with_texture(
  self : Device,
  descriptor~ : @types.TextureDescriptor,
  f : (Texture) -> R raise,
  loc~ : SourceLoc,
) -> R raise {
  ignore(loc)
  let tex = self.create_texture(descriptor~)
  defer tex.destroy()
  f(tex)
}

///|
/// Create a `QuerySet`, run `f`, and destroy the query set via `defer` even if `f` raises.
#callsite(autofill(loc))
pub fn[R] Device::with_query_set(
  self : Device,
  descriptor~ : @types.QuerySetDescriptor,
  f : (QuerySet) -> R raise,
  loc~ : SourceLoc,
) -> R raise {
  ignore(loc)
  let qs = self.create_query_set(descriptor~)
  defer qs.destroy()
  f(qs)
}

///|
/// A `GPUSamplerDescriptor` to a sampler.
pub fn Device::create_sampler(
  self : Device,
  descriptor~ : @types.SamplerDescriptor = @types.SamplerDescriptor::new(),
) -> Sampler raise @core.Refused {
  let id = self.hub.create_sampler(descriptor)
  { device: self, id, descriptor, }
}

///|
/// A `GPUShaderModuleDescriptor` to a shader module.
pub fn Device::create_shader_module(
  self : Device,
  descriptor~ : @types.ShaderModuleDescriptor,
) -> ShaderModule raise @core.Refused {
  let id = self.hub.create_shader_module(descriptor)
  { device: self, id, label: descriptor.label, }
}

///|
/// `importExternalTexture`: take a frame a host decoded and hold it as a
/// texture a bind group can name.
///
/// The frame is copied when it is imported, so the host may reuse its buffer as
/// soon as this returns.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-importexternaltexture
pub fn Device::import_external_texture(
  self : Device,
  descriptor~ : @types.ExternalTextureDescriptor,
) -> ExternalTexture raise @core.Refused {
  let id = self.hub.import_external_texture(descriptor)
  { device: self, id, label: descriptor.label, descriptor, expired: false, }
}

///|
/// A `GPUBindGroupLayoutDescriptor` to a bind group layout.
pub fn Device::create_bind_group_layout(
  self : Device,
  descriptor~ : @types.BindGroupLayoutDescriptor,
) -> BindGroupLayout raise @core.Refused {
  let id = self.hub.create_bind_group_layout(descriptor)
  { device: self, id, descriptor, }
}

///|
/// A `GPUPipelineLayoutDescriptor` to a pipeline layout.
pub fn Device::create_pipeline_layout(
  self : Device,
  descriptor~ : @types.PipelineLayoutDescriptor,
) -> PipelineLayout raise @core.Refused {
  let id = self.hub.create_pipeline_layout(descriptor)
  { device: self, id, descriptor, }
}

///|
/// A `GPUBindGroupDescriptor` to a bind group.
pub fn Device::create_bind_group(
  self : Device,
  descriptor~ : @types.BindGroupDescriptor,
) -> BindGroup raise @core.Refused {
  let id = self.hub.create_bind_group(descriptor)
  { device: self, id, layout: descriptor.layout, }
}

///|
/// A `GPURenderPipelineDescriptor` to a render pipeline.
pub fn Device::create_render_pipeline(
  self : Device,
  descriptor~ : @types.RenderPipelineDescriptor,
) -> RenderPipeline raise @core.Refused {
  let id = self.hub.create_render_pipeline(descriptor)
  { device: self, id, label: descriptor.label, }
}

///|
/// A `GPUComputePipelineDescriptor` to a compute pipeline.
pub fn Device::create_compute_pipeline(
  self : Device,
  descriptor~ : @types.ComputePipelineDescriptor,
) -> ComputePipeline raise @core.Refused {
  let id = self.hub.create_compute_pipeline(descriptor)
  { device: self, id, label: descriptor.label, }
}

///|
/// `createRenderPipelineAsync`.
///
/// The specification's asynchronous form lets a compiler work off the device
/// timeline. Nothing here compiles on another thread - the device timeline runs
/// in the caller's - so this is the same call, kept so that a caller written
/// against the specification compiles unchanged.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-createrenderpipelineasync
pub fn Device::create_render_pipeline_async(
  self : Device,
  descriptor~ : @types.RenderPipelineDescriptor,
) -> RenderPipeline raise @core.Refused {
  self.create_render_pipeline(descriptor~)
}

///|
/// `createComputePipelineAsync`, for the same reason as the render form.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-createcomputepipelineasync
pub fn Device::create_compute_pipeline_async(
  self : Device,
  descriptor~ : @types.ComputePipelineDescriptor,
) -> ComputePipeline raise @core.Refused {
  self.create_compute_pipeline(descriptor~)
}

///|
/// A `GPUQuerySetDescriptor` to a query set.
pub fn Device::create_query_set(
  self : Device,
  descriptor~ : @types.QuerySetDescriptor,
) -> QuerySet raise @core.Refused {
  let id = self.hub.create_query_set(descriptor)
  { device: self, id, descriptor, }
}

///|
/// An encoder with nothing recorded.
pub fn Device::create_command_encoder(
  self : Device,
  label~ : String = "",
) -> CommandEncoder {
  { device: self, frame: @core.Frame::new(hub=self.hub), label, }
}
