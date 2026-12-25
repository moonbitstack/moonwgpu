// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub impl @hal.Hal for Backend with fn create_shader_module(
  self,
  descriptor,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  ignore(features)
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let id = self.allocate()
  match descriptor.code {
    @types.ShaderSource::SpirV(words) => {
      let handle = vk_shader_create(self.device, words, words.length())
      if handle == 0L {
        let message = last_error()
        self.shaders[id] = {
          handle: 0L,
          descriptor,
          messages: [
            @types.CompilationMessage::new(
              message="\{message}",
              kind=@types.CompilationMessageType::Error,
            ),
          ],
        }
      } else {
        self.shaders[id] = { handle, descriptor, messages: [], }
      }
    }
    @types.ShaderSource::Wgsl(source) =>
      match @compile.parse(source) {
        Err(e) =>
          self.shaders[id] = {
            handle: 0L,
            descriptor,
            messages: [
              @types.CompilationMessage::new(
                message=e.message,
                kind=@types.CompilationMessageType::Error,
                line_num=e.line,
                line_pos=e.column,
              ),
            ],
          }
        Ok(shader) =>
          match @valid.validate(shader, capabilities=@valid.capabilities_all) {
            Err(e) =>
              self.shaders[id] = {
                handle: 0L,
                descriptor,
                messages: [
                  @types.CompilationMessage::new(
                    message=e.message,
                    kind=@types.CompilationMessageType::Error,
                  ),
                ],
              }
            Ok(info) => {
              let spv_result : Result[Array[Byte], @spv.SpvError] = Ok(
                @compile.write_spirv(shader, info),
              ) catch {
                e => Err(e)
              }
              match spv_result {
                Err(@spv.Unsupported(u)) =>
                  self.shaders[id] = {
                    handle: 0L,
                    descriptor,
                    messages: [
                      @types.CompilationMessage::new(
                        message="spirv: unsupported " + u.feature,
                        kind=@types.CompilationMessageType::Error,
                      ),
                    ],
                  }
                Ok(spv_arr) => {
                  let words = Bytes::from_array(spv_arr)
                  let handle = vk_shader_create(
                    self.device,
                    words,
                    words.length(),
                  )
                  if handle == 0L {
                    let message = last_error()
                    self.shaders[id] = {
                      handle: 0L,
                      descriptor,
                      messages: [
                        @types.CompilationMessage::new(
                          message="\{message}",
                          kind=@types.CompilationMessageType::Error,
                        ),
                      ],
                    }
                  } else {
                    self.shaders[id] = { handle, descriptor, messages: [], }
                  }
                }
              }
            }
          }
      }
  }
  @types.ShaderModuleId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn compilation_info(self, id) -> Array[
  @types.CompilationMessage,
] {
  match self.shaders.get(id.raw()) {
    Some(record) => record.messages
    None => []
  }
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(self, descriptor) -> @types.BindGroupLayoutId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let entries = FixedArray::make(descriptor.entries.length() * 12, 0)
  let mut at = 0
  for entry in descriptor.entries {
    entries[at] = entry.binding
    entries[at + 1] = stage_code(entry.visibility)
    entries[at + 2] = binding_kind(entry.kind)
    entries[at + 3] = entry.count.unwrap_or(0)
    entries[at + 4] = if is_dynamic(entry.kind) { 1 } else { 0 }
    entries[at + 5] = sample_type_code(entry.kind)
    entries[at + 6] = text_dimension_code(entry.kind)
    entries[at + 7] = multisampled_code(entry.kind)
    entries[at + 8] = storage_access_code(entry.kind)
    at = at + 12
  }
  let handle = vk_set_layout_create(
    self.device,
    entries,
    descriptor.entries.length(),
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.set_layouts[id] = { handle, descriptor, }
  @types.BindGroupLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, descriptor) -> @types.BindGroupId raise @hal.HalError {
  let layout = match self.set_layouts.get(descriptor.layout.raw()) {
    Some(record) => record
    None =>
      raise @hal.HalError::missing(
        "bind group layout \{descriptor.layout.raw()}",
      )
  }
  let handle = vk_set_create(self.device, layout.handle)
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  for entry in descriptor.entries {
    match entry.resource {
      @types.BindingResource::Buffer(binding) => {
        let buffer = self.buffer(binding.buffer)
        let size = binding.size.unwrap_or(0)
        let kind = if self.buffer_binding_kind(layout, entry.binding) == 0 {
          0
        } else {
          1
        }
        if vk_set_buffer(
            handle,
            entry.binding,
            buffer.handle,
            binding.offset,
            size,
            kind,
          ) ==
          0 {
          raise @hal.HalError::failed("vulkan: \{last_error()}")
        }
      }
      @types.BindingResource::Sampler(sampler) => {
        let handle_of = match self.samplers.get(sampler.raw()) {
          Some(handle) => handle
          None => raise @hal.HalError::missing("sampler \{sampler.raw()}")
        }
        if vk_set_sampler(handle, entry.binding, handle_of) == 0 {
          raise @hal.HalError::failed("vulkan: \{last_error()}")
        }
      }
      @types.BindingResource::TextureView(view) => {
        let record = self.view(view)
        let storage = self.buffer_binding_kind(layout, entry.binding) == 8
        if vk_set_texture(
            handle,
            entry.binding,
            record.handle,
            if storage {
              1
            } else {
              0
            },
          ) ==
          0 {
          raise @hal.HalError::failed("vulkan: \{last_error()}")
        }
      }
    }
  }
  let id = self.allocate()
  self.sets[id] = { handle, layout: descriptor.layout.raw(), descriptor, }
  @types.BindGroupId::from_raw(id)
}

///|
/// The kind of one binding, looked up in the layout the group was made from.
fn Backend::buffer_binding_kind(
  self : Backend,
  layout : SetLayoutRecord,
  binding : Int32,
) -> Int32 {
  ignore(self)
  for entry in layout.descriptor.entries {
    if entry.binding == binding {
      return binding_kind(entry.kind)
    }
  }
  0
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let layouts = FixedArray::make(descriptor.bind_group_layouts.length(), 0L)
  for i, id in descriptor.bind_group_layouts {
    let record = match self.set_layouts.get(id.raw()) {
      Some(record) => record
      None => raise @hal.HalError::missing("bind group layout \{id.raw()}")
    }
    layouts[i] = record.handle
  }
  let handle = vk_pipeline_layout_create(
    self.device,
    layouts,
    descriptor.bind_group_layouts.length(),
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.pipeline_layouts[id] = { handle, descriptor, }
  @types.PipelineLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  let vertex = self.shader_handle(descriptor.vertex.shader, "vertex")
  let fragment = match descriptor.fragment {
    Some(fragment) => Some(self.shader_handle(fragment.shader, "fragment"))
    None => None
  }
  let fragment = match fragment {
    Some(handle) => handle
    None =>
      raise @hal.HalError::unsupported(
        "vulkan: a render pipeline needs a fragment stage",
      )
  }
  let (layout, _) = self.pipeline_layout_of(descriptor.layout)
  let stream = render_pipeline_stream(descriptor)
  let handle = vk_render_pipeline_create(
    self.device,
    layout,
    vertex,
    @utf8.encode(descriptor.vertex.entry_point),
    descriptor.vertex.entry_point.length(),
    fragment,
    match descriptor.fragment {
      Some(fragment) => @utf8.encode(fragment.entry_point)
      None => b""
    },
    match descriptor.fragment {
      Some(fragment) => fragment.entry_point.length()
      None => 0
    },
    FixedArray::from_array(stream),
    stream.length(),
    match descriptor.depth_stencil {
      Some(state) => state.bias.constant
      None => 0
    },
    match descriptor.depth_stencil {
      Some(state) => state.bias.slope_scale
      None => 0.0
    },
    match descriptor.depth_stencil {
      Some(state) => state.bias.clamp
      None => 0.0
    },
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.pipelines[id] = { handle, label: descriptor.label, compute: false, }
  @types.RenderPipelineId::from_raw(id)
}

///|
/// The Vulkan module behind a shader, or a refusal that repeats what the
/// compiler said.
fn Backend::shader_handle(
  self : Backend,
  id : @types.ShaderModuleId,
  stage : String,
) -> Int64 raise @hal.HalError {
  let record = match self.shaders.get(id.raw()) {
    Some(record) => record
    None => raise @hal.HalError::missing("shader module \{id.raw()}")
  }
  if record.handle == 0L {
    let message = if record.messages.length() > 0 {
      record.messages[0].message
    } else {
      "vulkan: the shader module has no compiled form"
    }
    raise @hal.HalError::unsupported(
      "vulkan: the \{stage} stage cannot be built: \{message}",
    )
  }
  record.handle
}

///|
/// A pipeline layout, or the one this backend makes for a pipeline that names
/// none: no bind groups, no immediates.
fn Backend::pipeline_layout_of(
  self : Backend,
  id : @types.PipelineLayoutId?,
) -> (Int64, Int32) raise @hal.HalError {
  match id {
    Some(id) =>
      match self.pipeline_layouts.get(id.raw()) {
        Some(record) => (record.handle, 1)
        None => raise @hal.HalError::missing("pipeline layout \{id.raw()}")
      }
    None => {
      let handle = vk_pipeline_layout_create(
        self.device,
        FixedArray::make(0, 0L),
        0,
      )
      if handle == 0L {
        raise @hal.HalError::failed("vulkan: \{last_error()}")
      }
      let id = self.allocate()
      self.pipeline_layouts[id] = {
        handle,
        descriptor: @types.PipelineLayoutDescriptor::new(bind_group_layouts=[]),
      }
      (handle, 0)
    }
  }
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  let shader = self.shader_handle(descriptor.shader, "compute")
  let (layout, _) = self.pipeline_layout_of(descriptor.layout)
  let handle = vk_compute_pipeline_create(
    self.device,
    layout,
    shader,
    @utf8.encode(descriptor.entry_point),
    descriptor.entry_point.length(),
  )
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.pipelines[id] = { handle, label: descriptor.label, compute: true, }
  @types.ComputePipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_query_set(self, descriptor) -> @types.QuerySetId raise @hal.HalError {
  if !self.available() {
    raise @hal.HalError::unsupported(self.reason())
  }
  let kind = match descriptor.kind {
    @types.QueryType::Occlusion => 0
    @types.QueryType::Timestamp => 1
  }
  let handle = vk_queries_create(self.device, kind, descriptor.count)
  if handle == 0L {
    raise @hal.HalError::failed("vulkan: \{last_error()}")
  }
  let id = self.allocate()
  self.queries[id] = { handle, descriptor, }
  @types.QuerySetId::from_raw(id)
}
