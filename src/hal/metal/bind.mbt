// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn render_pipeline_stream(
  descriptor : @types.RenderPipelineDescriptor,
) -> Array[Int32] raise @hal.HalError {
  let stream : Array[Int32] = []
  stream.push(mtl_primitive_topology(descriptor.primitive.topology))
  stream.push(mtl_front_face(descriptor.primitive.front_face))
  stream.push(mtl_cull_mode(descriptor.primitive.cull_mode))
  stream.push(if descriptor.primitive.unclipped_depth { 1 } else { 0 })
  stream.push(descriptor.vertex.buffers.length())
  for buffer in descriptor.vertex.buffers {
    stream.push(buffer.array_stride)
    stream.push(
      match buffer.step_mode {
        @types.VertexStepMode::Vertex => 0
        @types.VertexStepMode::Instance => 1
      },
    )
    stream.push(buffer.attributes.length())
    for attribute in buffer.attributes {
      stream.push(attribute.shader_location)
      stream.push(mtl_vertex_format(attribute.format).to_int())
      stream.push(attribute.offset)
    }
  }
  let targets = match descriptor.fragment {
    Some(fragment) => fragment.targets
    None => []
  }
  stream.push(targets.length())
  for target in targets {
    let pixel_format = match mtl_pixel_format(target.format) {
      Some(format) => format.to_int()
      None =>
        raise @hal.HalError::unsupported(
          "metal: colour target format \{target.format.name()} is not implemented",
        )
    }
    stream.push(pixel_format)
    match target.blend {
      Some(blend) => {
        stream.push(1)
        stream.push(mtl_blend_factor(blend.color.src_factor))
        stream.push(mtl_blend_factor(blend.color.dst_factor))
        stream.push(mtl_blend_operation(blend.color.operation))
        stream.push(mtl_blend_factor(blend.alpha.src_factor))
        stream.push(mtl_blend_factor(blend.alpha.dst_factor))
        stream.push(mtl_blend_operation(blend.alpha.operation))
      }
      None => {
        stream.push(0)
        stream.push(1)
        stream.push(0)
        stream.push(0)
        stream.push(1)
        stream.push(0)
        stream.push(0)
      }
    }
    stream.push(mtl_write_mask(target.write_mask))
  }
  match descriptor.depth_stencil {
    Some(state) => {
      let format = match mtl_pixel_format(state.format) {
        Some(format) => format.to_int()
        None =>
          raise @hal.HalError::unsupported(
            "metal: depth-stencil format \{state.format.name()} is not implemented",
          )
      }
      let info = state.format.info()
      let has_depth = info.aspect == @types.FormatAspect::DepthOnly ||
        info.aspect == @types.FormatAspect::DepthStencil
      let has_stencil = info.aspect == @types.FormatAspect::StencilOnly ||
        info.aspect == @types.FormatAspect::DepthStencil
      stream.push(1)
      stream.push(if has_depth { format } else { 0 })
      stream.push(if has_stencil { format } else { 0 })
      stream.push(if state.depth_write_enabled { 1 } else { 0 })
      stream.push(mtl_compare_function(state.depth_compare))
      stream.push(mtl_compare_function(state.stencil.front.compare))
      stream.push(mtl_stencil_operation(state.stencil.front.fail_op))
      stream.push(mtl_stencil_operation(state.stencil.front.depth_fail_op))
      stream.push(mtl_stencil_operation(state.stencil.front.pass_op))
      stream.push(mtl_compare_function(state.stencil.back.compare))
      stream.push(mtl_stencil_operation(state.stencil.back.fail_op))
      stream.push(mtl_stencil_operation(state.stencil.back.depth_fail_op))
      stream.push(mtl_stencil_operation(state.stencil.back.pass_op))
      stream.push(state.stencil.read_mask)
      stream.push(state.stencil.write_mask)
    }
    None => {
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(7)
      stream.push(7)
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(7)
      stream.push(0)
      stream.push(0)
      stream.push(0)
      stream.push(0xff)
      stream.push(0xff)
    }
  }
  stream.push(descriptor.multisample.count)
  stream.push(
    if descriptor.multisample.alpha_to_coverage_enabled {
      1
    } else {
      0
    },
  )
  stream
}

///|
pub impl @hal.Hal for Backend with fn create_render_pipeline(self, descriptor) -> @types.RenderPipelineId raise @hal.HalError {
  self.require_available()
  let vertex = match self.shaders.get(descriptor.vertex.shader.raw()) {
    Some(shader) if shader.shader is Some(_) => shader
    Some(shader) =>
      raise @hal.HalError::failed(
        if shader.messages.is_empty() {
          "metal: vertex shader module has errors"
        } else {
          shader.messages[0].message
        },
      )
    None =>
      raise @hal.HalError::missing(
        "metal vertex shader \{descriptor.vertex.shader.raw()}",
      )
  }
  let vertex_entry = match
    vertex.entry_names.get(descriptor.vertex.entry_point) {
    Some(name) => name
    None =>
      raise @hal.HalError::missing(
        "metal vertex entry point \{descriptor.vertex.entry_point}",
      )
  }
  let mut fragment_record : ShaderRecord? = None
  let mut fragment_entry = ""
  match descriptor.fragment {
    Some(fragment) => {
      let shader = match self.shaders.get(fragment.shader.raw()) {
        Some(shader) if shader.shader is Some(_) => shader
        Some(shader) =>
          raise @hal.HalError::failed(
            if shader.messages.is_empty() {
              "metal: fragment shader module has errors"
            } else {
              shader.messages[0].message
            },
          )
        None =>
          raise @hal.HalError::missing(
            "metal fragment shader \{fragment.shader.raw()}",
          )
      }
      fragment_entry = match shader.entry_names.get(fragment.entry_point) {
        Some(name) => name
        None =>
          raise @hal.HalError::missing(
            "metal fragment entry point \{fragment.entry_point}",
          )
      }
      fragment_record = Some(shader)
    }
    None => ()
  }
  let plan = match descriptor.layout {
    Some(layout_id) =>
      match self.pipeline_layouts.get(layout_id.raw()) {
        Some(layout) => build_binding_plan(layout, self.bind_group_layouts)
        None =>
          raise @hal.HalError::missing(
            "metal pipeline layout \{layout_id.raw()}",
          )
      }
    None => {
      let modules : Array[@moonnaga.Module] = [vertex.shader.unwrap()]
      match fragment_record {
        Some(frag) => modules.push(frag.shader.unwrap())
        None => ()
      }
      default_binding_plan(modules)
    }
  }
  let empty_overrides : Map[String, Double] = Map([])
  let vertex_library = self.library_for_plan(vertex, plan, empty_overrides)
  let fragment_library = match fragment_record {
    Some(frag) => self.library_for_plan(frag, plan, empty_overrides)
    None => 0L
  }
  let stream = render_pipeline_stream(descriptor)
  let key_buf = StringBuilder()
  key_buf.write_string(
    "\{vertex_library}:\{vertex_entry}:\{fragment_library}:\{fragment_entry}:",
  )
  for v in stream {
    key_buf.write_string("\{v},")
  }
  let cache_key = key_buf.to_string()
  let handle = match self.render_pipeline_cache.get(cache_key) {
    Some(cached) if cached != 0L => {
      self.pipeline_cache_hits += 1L
      cached
    }
    _ => {
      let vertex_bytes = @utf8.encode(vertex_entry)
      let fragment_bytes = @utf8.encode(fragment_entry)
      let created = mtl_render_pipeline_create(
        self.device,
        vertex_library,
        vertex_bytes,
        vertex_bytes.length().reinterpret_as_uint().to_uint64(),
        fragment_library,
        fragment_bytes,
        if fragment_library == 0L {
          0UL
        } else {
          fragment_bytes.length().reinterpret_as_uint().to_uint64()
        },
        FixedArray::from_array(stream),
        stream.length(),
      )
      if created == 0L {
        let detail = last_mtl_error()
        raise @hal.HalError::failed(
          if detail.is_empty() {
            "metal: failed to create the render pipeline"
          } else {
            detail
          },
        )
      }
      self.render_pipeline_cache[cache_key] = created
      created
    }
  }
  let id = self.allocate()
  let bias = match descriptor.depth_stencil {
    Some(state) => state.bias
    None => @types.DepthBiasState::new()
  }
  self.render_pipelines[id] = {
    handle,
    bias_constant: bias.constant,
    bias_slope: bias.slope_scale,
    bias_clamp: bias.clamp,
    plan,
  }
  @types.RenderPipelineId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_compute_pipeline(self, descriptor) -> @types.ComputePipelineId raise @hal.HalError {
  self.require_available()
  let shader = match self.shaders.get(descriptor.shader.raw()) {
    Some(shader) if shader.shader is Some(_) => shader
    Some(shader) =>
      raise @hal.HalError::failed(
        if shader.messages.is_empty() {
          "metal: shader module has compilation errors"
        } else {
          shader.messages[0].message
        },
      )
    None =>
      raise @hal.HalError::missing(
        "metal shader module \{descriptor.shader.raw()}",
      )
  }
  let plan = match descriptor.layout {
    Some(layout_id) =>
      match self.pipeline_layouts.get(layout_id.raw()) {
        Some(layout) => build_binding_plan(layout, self.bind_group_layouts)
        None =>
          raise @hal.HalError::missing(
            "metal pipeline layout \{layout_id.raw()}",
          )
      }
    None => default_binding_plan([shader.shader.unwrap()])
  }
  let overrides : Map[String, Double] = Map([])
  for entry in descriptor.constants {
    overrides[entry.0] = entry.1
  }
  let library = self.library_for_plan(shader, plan, overrides)
  let entry_name = match shader.entry_names.get(descriptor.entry_point) {
    Some(name) => name
    None =>
      raise @hal.HalError::missing(
        "metal compute entry point \{descriptor.entry_point}",
      )
  }
  let cache_key = "\{library}:\{entry_name}"
  let handle = match self.compute_pipeline_cache.get(cache_key) {
    Some(cached) if cached != 0L => {
      self.pipeline_cache_hits += 1L
      cached
    }
    _ => {
      let entry_bytes = @utf8.encode(entry_name)
      let created = mtl_compute_pipeline_create(
        self.device,
        library,
        entry_bytes,
        entry_bytes.length().reinterpret_as_uint().to_uint64(),
      )
      if created == 0L {
        let detail = last_mtl_error()
        raise @hal.HalError::failed(
          if detail.is_empty() {
            "metal: failed to create the compute pipeline"
          } else {
            detail
          },
        )
      }
      self.compute_pipeline_cache[cache_key] = created
      created
    }
  }
  let id = self.allocate()
  let workgroup_size = match
    shader.workgroup_sizes.get(descriptor.entry_point) {
    Some(size) if size.length() == 3 => size
    _ =>
      raise @hal.HalError::failed(
        "metal: compute entry point has no workgroup size",
      )
  }
  self.compute_pipelines[id] = { handle, workgroup_size, plan, }
  @types.ComputePipelineId::from_raw(id)
}
