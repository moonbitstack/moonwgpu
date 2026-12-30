// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// What happens when a command buffer reaches the queue: everything it names is
// looked up, every rule of the specification that applies to the command is
// checked, and only then does the backend see the batch.

///|
/// The rules one recorded render pass must satisfy.
fn Hub::validate_render_pass(
  self : Hub,
  pass : @types.RenderPassCommand,
) -> Unit raise Refused {
  let colour_count = pass.color_attachments.length()
  require_int(
    colour_count <= self.limits.max_color_attachments,
    @types.LimitExceeded,
    "colorAttachments",
    self.limits.max_color_attachments,
    colour_count,
  )
  if colour_count == 0 && pass.depth_stencil_attachment is None {
    raise invalid(
      @types.InvalidPassDescriptor,
      "colorAttachments",
      "a colour or depth-stencil attachment",
      "none",
    )
  }
  let sample_count = if colour_count > 0 {
    match self.views.get(pass.color_attachments[0].view.raw()) {
      Some(view) =>
        match self.textures.get(view.texture.raw()) {
          Some(texture) => texture.descriptor.sample_count
          None => 1
        }
      None => 1
    }
  } else {
    match pass.depth_stencil_attachment {
      Some(attachment) =>
        match self.views.get(attachment.view.raw()) {
          Some(view) =>
            match self.textures.get(view.texture.raw()) {
              Some(texture) => texture.descriptor.sample_count
              None => 1
            }
          None => 1
        }
      None => 1
    }
  }
  let scope = UsageScope::new()
  let mut bytes_per_sample = 0
  for i, attachment in pass.color_attachments {
    bytes_per_sample = bytes_per_sample +
      self.validate_colour_attachment(
        attachment,
        sample_count,
        "colorAttachments[\{i}]",
      )
    let view = self.views.get(attachment.view.raw()).unwrap()
    scope.use_texture(view.texture, @types.TextureUsages::render_attachment())
    match attachment.resolve_target {
      Some(target) =>
        match self.views.get(target.raw()) {
          Some(resolve) =>
            scope.use_texture(
              resolve.texture,
              @types.TextureUsages::render_attachment(),
            )
          None => ()
        }
      None => ()
    }
  }
  require_int(
    bytes_per_sample <= self.limits.max_color_attachment_bytes_per_sample,
    @types.LimitExceeded,
    "colorAttachments",
    self.limits.max_color_attachment_bytes_per_sample,
    bytes_per_sample,
  )
  match pass.depth_stencil_attachment {
    Some(attachment) => {
      self.validate_depth_stencil_attachment(attachment, sample_count)
      let view = self.views.get(attachment.view.raw()).unwrap()
      scope.use_texture(view.texture, @types.TextureUsages::render_attachment())
    }
    None => ()
  }
  if pass.timestamp_writes is Some(writes) {
    self.query_set(writes.query_set, "timestampWrites.querySet") |> ignore
  }
  self.validate_render_commands(pass.commands, scope, pass=Some(pass))
}

///|
// Each bundle has its own pipeline state and shares the pass's usage scope.
fn Hub::validate_render_commands(
  self : Hub,
  commands : Array[@types.RenderCommand],
  scope : UsageScope,
  pass~ : @types.RenderPassCommand?,
) -> Unit raise Refused {
  let mut pipeline_set = false
  for command in commands {
    match command {
      SetPipeline(id) => {
        require(
          self.render_pipelines.get(id.raw()) is Some(_),
          @types.InvalidResource,
          "setPipeline",
          "a render pipeline of this device",
          id.raw().to_string(),
        )
        pipeline_set = true
      }
      SetBindGroup(binding) => {
        require_int(
          binding.index >= 0 && binding.index < self.limits.max_bind_groups,
          @types.LimitExceeded,
          "setBindGroup.index",
          self.limits.max_bind_groups - 1,
          binding.index,
        )
        self.touch_bind_group(scope, binding.group)
      }
      SetImmediates(run) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "setImmediates",
          "a pipeline set before the immediates",
          "no pipeline",
        )
        require_int(
          run.data.length() > 0,
          @types.InvalidCopyRange,
          "setImmediates.data",
          4,
          run.data.length(),
        )
      }
      SetVertexBuffer(buffer) => {
        let state = self.available_buffer(buffer.buffer)
        require(
          state.descriptor.usage.contains(@types.BufferUsages::vertex()),
          @types.InvalidBufferUsage,
          "setVertexBuffer.buffer",
          "VERTEX",
          describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
        )
        require_same(
          0,
          buffer.offset % 4,
          @types.InvalidAlignment,
          "setVertexBuffer.offset",
        )
        match buffer.size {
          Some(size) =>
            require_int(
              buffer.offset + size <= state.descriptor.size,
              @types.InvalidCopyRange,
              "setVertexBuffer.offset + size",
              state.descriptor.size,
              buffer.offset + size,
            )
          None => ()
        }
        scope.use_buffer(buffer.buffer, @types.BufferUsages::vertex())
      }
      SetIndexBuffer(buffer) => {
        let state = self.available_buffer(buffer.buffer)
        require(
          state.descriptor.usage.contains(@types.BufferUsages::index()),
          @types.InvalidBufferUsage,
          "setIndexBuffer.buffer",
          "INDEX",
          describe_usages(state.descriptor.usage.bits(), buffer_usage_names()),
        )
        require_same(
          0,
          buffer.offset % 4,
          @types.InvalidAlignment,
          "setIndexBuffer.offset",
        )
        scope.use_buffer(buffer.buffer, @types.BufferUsages::index())
      }
      Draw(arguments) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "draw",
          "a pipeline set before drawing",
          "no pipeline",
        )
        require_int(
          arguments.vertex_count >= 0,
          @types.InvalidDraw,
          "draw.vertexCount",
          0,
          arguments.vertex_count,
        )
        require_int(
          arguments.instance_count > 0,
          @types.InvalidDraw,
          "draw.instanceCount",
          1,
          arguments.instance_count,
        )
        require(
          arguments.first_instance == 0 ||
          self.features.contains(@types.IndirectFirstInstance),
          @types.MissingFeature,
          "draw.firstInstance",
          "indirect-first-instance",
          "feature disabled",
        )
      }
      DrawIndexed(arguments) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "drawIndexed",
          "a pipeline set before drawing",
          "no pipeline",
        )
        require_int(
          arguments.index_count >= 0,
          @types.InvalidDraw,
          "drawIndexed.indexCount",
          0,
          arguments.index_count,
        )
        require_int(
          arguments.instance_count > 0,
          @types.InvalidDraw,
          "drawIndexed.instanceCount",
          1,
          arguments.instance_count,
        )
        require(
          arguments.first_instance == 0 ||
          self.features.contains(@types.IndirectFirstInstance),
          @types.MissingFeature,
          "drawIndexed.firstInstance",
          "indirect-first-instance",
          "feature disabled",
        )
      }
      SetViewport(viewport) => {
        require_int(
          viewport.width >= 0,
          @types.InvalidPassState,
          "setViewport.width",
          0,
          viewport.width.to_int(),
        )
        require_int(
          viewport.height >= 0,
          @types.InvalidPassState,
          "setViewport.height",
          0,
          viewport.height.to_int(),
        )
      }
      SetScissorRect(rect) =>
        require_int(
          rect.width >= 0 && rect.height >= 0,
          @types.InvalidPassState,
          "setScissorRect",
          0,
          rect.width,
        )
      DrawIndirect(indirect) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "drawIndirect",
          "a pipeline set before drawing",
          "no pipeline",
        )
        self.validate_indirect(
          indirect.buffer,
          indirect.offset,
          16,
          "drawIndirect",
        )
        scope.use_buffer(indirect.buffer, @types.BufferUsages::indirect())
      }
      DrawIndexedIndirect(indirect) => {
        require(
          pipeline_set,
          @types.InvalidPassState,
          "drawIndexedIndirect",
          "a pipeline set before drawing",
          "no pipeline",
        )
        self.validate_indirect(
          indirect.buffer,
          indirect.offset,
          20,
          "drawIndexedIndirect",
        )
        scope.use_buffer(indirect.buffer, @types.BufferUsages::indirect())
      }
      ExecuteBundles(bundles) => {
        require(
          pass is Some(_),
          @types.InvalidPassState,
          "executeBundles",
          "a render pass",
          "a nested render bundle",
        )
        for bundle in bundles {
          self.validate_render_commands(bundle.commands, scope, pass=None)
        }
        pipeline_set = false
      }
      InsertDebugMarker(_) | PushDebugGroup(_) | PopDebugGroup => ()
      SetBlendConstant(_) | SetStencilReference(_) => ()
      BeginOcclusionQuery(_) => {
        guard pass is Some({ occlusion_query_set: Some(id), .. }) else {
          raise invalid(
            @types.InvalidResource,
            "beginOcclusionQuery",
            "an occlusion query set for this pass",
            "none",
          )
        }
        self.query_set(id, "occlusionQuerySet") |> ignore
      }
      EndOcclusionQuery => ()
      WriteTimestamp(write) =>
        self.query_set(write.query_set, "writeTimestamp") |> ignore
    }
  }
}
