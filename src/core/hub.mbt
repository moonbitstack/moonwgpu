// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// The device state: every resource it has made, the limits it was created
/// with, and the one place that talks to the backend.
///
/// The specification keeps this in the device object; a MoonBit struct with a
/// trait object in it does the same job, and lets `Instance` and `Device` be
/// thin handles a caller can copy freely.
pub struct Hub {
  priv device_id : UInt64
  backend : &@hal.Hal
  limits : @types.Limits
  features : @types.Features
  buffers : Map[UInt64, BufferState]
  textures : Map[UInt64, TextureState]
  views : Map[UInt64, ViewState]
  samplers : Map[UInt64, SamplerState]
  shader_modules : Map[UInt64, ShaderModuleState]
  bind_group_layouts : Map[UInt64, BindGroupLayoutState]
  bind_groups : Map[UInt64, BindGroupState]
  pipeline_layouts : Map[UInt64, PipelineLayoutState]
  render_pipelines : Map[UInt64, @types.RenderPipelineDescriptor]
  compute_pipelines : Map[UInt64, @types.ComputePipelineDescriptor]
  query_sets : Map[UInt64, @types.QuerySetDescriptor]
  external_textures : Map[UInt64, ExternalTextureState]
  mut lost : Bool
  scopes : Array[ErrorScope]
  uncaptured : Array[Refused]
  mut handler : ((Refused) -> Unit)?
}

///|
/// One `pushErrorScope`: the filter it was pushed with and what it collected.
pub struct ErrorScope {
  filter : @types.ErrorFilter
  errors : Array[Refused]
}

///|
/// Push an error scope. Errors the device generates itself - an allocation the
/// host could not make, or a backend that fails - are collected here; errors
/// about the caller's descriptors are raised instead, because this library runs
/// the device timeline in the caller's thread and a raised error carries the
/// same information at the same point.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-pusherrorscope
pub fn Hub::push_error_scope(self : Hub, filter : @types.ErrorFilter) -> Unit {
  self.scopes.push({ filter, errors: [], })
}

///|
/// Pop the innermost scope, handing back what it collected.
/// https://www.w3.org/TR/webgpu/#dom-gpudevice-poperrorscope
pub fn Hub::pop_error_scope(self : Hub) -> Array[Refused] raise Refused {
  if self.scopes.is_empty() {
    raise invalid(
      @types.InvalidPassState,
      "popErrorScope",
      "a scope that was pushed",
      "an empty stack",
    )
  }
  let scope = self.scopes.pop().unwrap()
  // An inner scope's errors are not seen by an outer one, as in the
  // specification: a scope only sees the errors raised while it was on top.
  scope.errors.copy()
}

///|
/// Record an error in the innermost scope that accepts its filter; an error no
/// scope asked for is the device's own and is kept for `uncapturederror`.
///
/// A caller in MoonBit gets a refusal where it was raised, so this is only
/// called where the specification's error model has to be honoured instead:
/// by the device for an error a host reported, and by a binding that has to
/// turn a raised refusal into one `popErrorScope` can return.
pub fn Hub::report(self : Hub, error : Refused) -> Refused {
  let mut captured = false
  if !self.scopes.is_empty() {
    let scope = self.scopes[self.scopes.length() - 1]
    let matches = match (scope.filter, error) {
      (@types.ErrorFilter::Validation, Validation(..)) => true
      (@types.ErrorFilter::OutOfMemory, OutOfMemory(..)) => true
      (@types.ErrorFilter::Internal, Internal(..)) => true
      _ => false
    }
    if matches {
      scope.errors.push(error)
      captured = true
    }
  }
  if !captured {
    self.uncaptured.push(error)
    match self.handler {
      Some(handler) => handler(error)
      None => ()
    }
  }
  error
}

///|
/// The errors no error scope collected, oldest first.
pub fn Hub::uncaptured_errors(self : Hub) -> Array[Refused] {
  self.uncaptured.copy()
}

///|
/// The handler an uncaptured error is handed to, if one is set.
pub fn Hub::handler(self : Hub) -> ((Refused) -> Unit)? {
  self.handler
}

///|
/// Set, or with `None` clear, the handler an uncaptured error is handed to.
pub fn Hub::set_handler(self : Hub, handler : ((Refused) -> Unit)?) -> Unit {
  self.handler = handler
}

///|
/// Forget the errors kept so far.
pub fn Hub::clear_uncaptured_errors(self : Hub) -> Unit {
  self.uncaptured.clear()
}

///|
// One serial per logical device on the caller's thread. Several hubs may
// share a backend, and unrelated backends can allocate identical resource IDs.
let last_device_id : Ref[UInt64] = Ref(0UL)

///|
/// A hub over one backend, holding the limits and features a device was
/// created with.
pub fn Hub::new(
  backend : &@hal.Hal,
  limits : @types.Limits,
  features : @types.Features,
) -> Hub {
  if last_device_id.val == 0xffff_ffff_ffff_ffffUL {
    abort("device ID overflow")
  }
  last_device_id.val += 1UL
  {
    device_id: last_device_id.val,
    backend,
    limits,
    features,
    buffers: Map([]),
    textures: Map([]),
    views: Map([]),
    samplers: Map([]),
    shader_modules: Map([]),
    bind_group_layouts: Map([]),
    bind_groups: Map([]),
    pipeline_layouts: Map([]),
    render_pipelines: Map([]),
    compute_pipelines: Map([]),
    query_sets: Map([]),
    external_textures: Map([]),
    lost: false,
    scopes: [],
    uncaptured: [],
    handler: None,
  }
}

///|
/// Require a handle of this logical device before using its backend-local ID.
pub fn Hub::check_device(
  self : Hub,
  owner : Hub,
  at : String,
) -> Unit raise Refused {
  require(
    self.device_id == owner.device_id,
    @types.InvalidResource,
    at,
    "a resource of this device",
    "a resource of another device",
  )
}

///|
/// Refuse everything once the device is gone, the way a lost device does.
pub fn Hub::ensure_alive(self : Hub) -> Unit raise Refused {
  if self.lost {
    raise DeviceLost(reason=@types.DeviceLostReason::Destroyed)
  }
}

///|
/// Mark the device as gone: every later call is refused.
pub fn Hub::lose(self : Hub) -> Unit {
  self.lost = true
}

///|
pub fn Hub::limits(self : Hub) -> @types.Limits {
  self.limits
}

///|
pub fn Hub::features(self : Hub) -> @types.Features {
  self.features
}

///|
/// The backend this hub drives, for the odd caller that needs to name it.
pub fn Hub::backend_name(self : Hub) -> String {
  self.backend.name()
}

///|
/// Look up a buffer the caller still holds.
pub fn Hub::buffer(
  self : Hub,
  id : @types.BufferId,
) -> BufferState raise Refused {
  match self.buffers.get(id.raw()) {
    Some(state) =>
      if state.destroyed {
        raise invalid(
          @types.InvalidResource,
          "buffer",
          "a live buffer",
          "a destroyed buffer",
        )
      } else {
        state
      }
    None =>
      raise invalid(
        @types.InvalidResource,
        "buffer",
        "a buffer of this device",
        id.raw().to_string(),
      )
  }
}

///|
// GPU work can only use buffers the CPU has released. Check this at submit,
// since the mapping can change after the encoder has finished.
fn Hub::available_buffer(
  self : Hub,
  id : @types.BufferId,
) -> BufferState raise Refused {
  let state = self.buffer(id)
  require(
    !state.mapped,
    @types.InvalidBufferState,
    "buffer",
    "an unmapped buffer",
    "a mapped buffer",
  )
  state
}

///|
/// Look up a texture the caller still holds.
pub fn Hub::texture(
  self : Hub,
  id : @types.TextureId,
) -> TextureState raise Refused {
  match self.textures.get(id.raw()) {
    Some(state) =>
      if state.destroyed {
        raise invalid(
          @types.InvalidResource,
          "texture",
          "a live texture",
          "a destroyed texture",
        )
      } else {
        state
      }
    None =>
      raise invalid(
        @types.InvalidResource,
        "texture",
        "a texture of this device",
        id.raw().to_string(),
      )
  }
}

///|
pub fn Hub::create_buffer(
  self : Hub,
  descriptor : @types.BufferDescriptor,
) -> @types.BufferId raise Refused {
  self.ensure_alive()
  validate_buffer_descriptor(descriptor, self.limits)
  let id = self.backend.create_buffer(descriptor) catch {
    error => raise self.report(Refused::from_hal(error))
  }
  self.buffers[id.raw()] = {
    descriptor,
    destroyed: false,
    mapped: descriptor.mapped_at_creation,
  }
  id
}

///|
/// Write into a buffer, checking that it has `copy_dst` and that the range
/// fits. This is `queue.writeBuffer`: the write happens before the next submit.
pub fn Hub::write_buffer(
  self : Hub,
  id : @types.BufferId,
  offset : Int32,
  data : Bytes,
) -> Unit raise Refused {
  self.ensure_alive()
  let state = self.available_buffer(id)
  require(
    state.descriptor.usage.contains(@types.BufferUsages::copy_dst()),
    @types.InvalidBufferUsage,
    "buffer.usage",
    "COPY_DST",
    describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
  )
  require_same(0, offset % 4, @types.InvalidAlignment, "bufferOffset")
  require_same(0, data.length() % 4, @types.InvalidAlignment, "data.size")
  require_int(
    offset + data.length() <= state.descriptor.size,
    @types.InvalidCopyRange,
    "bufferOffset + data.size",
    state.descriptor.size,
    offset + data.length(),
  )
  self.backend.write_buffer(id, offset, data) catch {
    error => raise self.report(Refused::from_hal(error))
  }
}

///|
/// Release a CPU mapping before the queue can use the buffer again.
pub fn Hub::unmap_buffer(self : Hub, id : @types.BufferId) -> Unit {
  if self.buffers.get(id.raw()) is Some(state) {
    state.mapped = false
  }
}

///|
/// Write back what a write mapping was given, when the mapping is dropped.
///
/// This is not `write_buffer`: a buffer mapped for writing carries `MAP_WRITE`
/// and may carry nothing else, so asking for `COPY_DST` here would refuse the
/// only write the buffer was ever meant to take. The range was checked when
/// the mapping was taken; this checks it again against the same buffer, since
/// the mapping outlives any amount of caller code.
pub fn Hub::unmap_write(
  self : Hub,
  id : @types.BufferId,
  offset : Int32,
  data : Bytes,
) -> Unit raise Refused {
  self.ensure_alive()
  let state = self.buffer(id)
  require_int(
    offset >= 0 && offset + data.length() <= state.descriptor.size,
    @types.InvalidCopyRange,
    "mapped offset + size",
    state.descriptor.size,
    offset + data.length(),
  )
  self.backend.write_buffer(id, offset, data) catch {
    error => raise self.report(Refused::from_hal(error))
  }
}
