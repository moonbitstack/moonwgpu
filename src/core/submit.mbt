// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// What happens when a command buffer reaches the queue: everything it names is
// looked up, every rule of the specification that applies to the command is
// checked, and only then does the backend see the batch.

///|
/// The rules one attachment of a render pass must satisfy.
fn Hub::validate_colour_attachment(
  self : Hub,
  attachment : @types.ColorAttachment,
  sample_count : Int32,
  at : String,
) -> Int32 raise Refused {
  let view = match self.views.get(attachment.view.raw()) {
    Some(view) => view
    None =>
      raise invalid(
        @types.InvalidResource,
        "\{at}.view",
        "a texture view of this device",
        attachment.view.raw().to_string(),
      )
  }
  let texture = self.texture(view.texture)
  let info = view.format.info()
  let renderable = info.render_attachment ||
    (
      view.format == @types.TextureFormat::Rg11b10ufloat &&
      self.features.contains(@types.Rg11b10ufloatRenderable)
    )
  require(
    renderable,
    @types.InvalidPassDescriptor,
    "\{at}.view",
    "a renderable format",
    view.format.name(),
  )
  require(
    texture.descriptor.usage.contains(@types.TextureUsages::render_attachment()),
    @types.InvalidTextureUsage,
    "\{at}.view",
    "a texture with RENDER_ATTACHMENT",
    describe_usages(texture.descriptor.usage.bits(), texture_usage_names()),
  )
  require_same(
    sample_count,
    texture.descriptor.sample_count,
    @types.InvalidPassDescriptor,
    "\{at}.view",
  )
  match attachment.resolve_target {
    Some(target) => {
      let resolve = match self.views.get(target.raw()) {
        Some(view) => view
        None =>
          raise invalid(
            @types.InvalidResource,
            "\{at}.resolveTarget",
            "a texture view of this device",
            target.raw().to_string(),
          )
      }
      let resolved = self.texture(resolve.texture)
      require_same(
        1,
        resolved.descriptor.sample_count,
        @types.InvalidPassDescriptor,
        "\{at}.resolveTarget",
      )
      require(
        resolve.format == view.format,
        @types.InvalidPassDescriptor,
        "\{at}.resolveTarget",
        view.format.name(),
        resolve.format.name(),
      )
      require(
        resolved.descriptor.usage.contains(
          @types.TextureUsages::render_attachment(),
        ),
        @types.InvalidTextureUsage,
        "\{at}.resolveTarget",
        "a texture with RENDER_ATTACHMENT",
        describe_usages(resolved.descriptor.usage.bits(), texture_usage_names()),
      )
    }
    None => ()
  }
  info.bytes_per_sample
}

///|
/// The rules a depth-stencil attachment must satisfy.
fn Hub::validate_depth_stencil_attachment(
  self : Hub,
  attachment : @types.DepthStencilAttachment,
  sample_count : Int32,
) -> Unit raise Refused {
  let view = match self.views.get(attachment.view.raw()) {
    Some(view) => view
    None =>
      raise invalid(
        @types.InvalidResource,
        "depthStencilAttachment.view",
        "a texture view of this device",
        attachment.view.raw().to_string(),
      )
  }
  let texture = self.texture(view.texture)
  let info = view.format.info()
  let has_depth = info.aspect == @types.FormatAspect::DepthOnly ||
    info.aspect == @types.FormatAspect::DepthStencil
  let has_stencil = info.aspect == @types.FormatAspect::StencilOnly ||
    info.aspect == @types.FormatAspect::DepthStencil
  require(
    has_depth || has_stencil,
    @types.InvalidPassDescriptor,
    "depthStencilAttachment.view",
    "a depth or stencil format",
    view.format.name(),
  )
  require_same(
    sample_count,
    texture.descriptor.sample_count,
    @types.InvalidPassDescriptor,
    "depthStencilAttachment.view",
  )
  if attachment.depth_read_only {
    require(
      attachment.depth_load_op == @types.LoadOp::Load,
      @types.InvalidPassDescriptor,
      "depthStencilAttachment.depthLoadOp",
      "load on a read-only attachment",
      "clear",
    )
    require(
      attachment.depth_store == @types.StoreOp::Store,
      @types.InvalidPassDescriptor,
      "depthStencilAttachment.depthStoreOp",
      "store on a read-only attachment",
      "discard",
    )
  } else {
    require(
      has_depth,
      @types.InvalidPassDescriptor,
      "depthStencilAttachment.depthReadOnly",
      "a writable depth aspect",
      view.format.name(),
    )
  }
  if attachment.stencil_read_only {
    require(
      attachment.stencil_load_op == @types.LoadOp::Load,
      @types.InvalidPassDescriptor,
      "depthStencilAttachment.stencilLoadOp",
      "load on a read-only attachment",
      "clear",
    )
    require(
      attachment.stencil_store == @types.StoreOp::Store,
      @types.InvalidPassDescriptor,
      "depthStencilAttachment.stencilStoreOp",
      "store on a read-only attachment",
      "discard",
    )
  }
}

///|
/// Mark the resources one bind group touches in the pass's usage scope.
fn Hub::touch_bind_group(
  self : Hub,
  scope : UsageScope,
  id : @types.BindGroupId,
) -> Unit raise Refused {
  let group = match self.bind_groups.get(id.raw()) {
    Some(group) => group
    None =>
      raise invalid(
        @types.InvalidResource,
        "setBindGroup",
        "a bind group of this device",
        id.raw().to_string(),
      )
  }
  let kinds = self.bind_group_layout(group.layout).kinds
  for entry in group.descriptor.entries {
    let kind = match kinds.get(entry.binding) {
      Some(kind) => kind
      None => continue
    }
    match (kind, entry.resource) {
      (Buffer(layout), Buffer(binding)) => {
        self.available_buffer(binding.buffer) |> ignore
        let usage = match layout.kind {
          Uniform => @types.BufferUsages::uniform()
          Storage | ReadOnlyStorage => @types.BufferUsages::storage()
        }
        scope.use_buffer(binding.buffer, usage)
      }
      (Texture(_), TextureView(view_id))
      | (StorageTexture(_), TextureView(view_id)) => {
        guard self.views.get(view_id.raw()) is Some(view) else {
          raise invalid(
            @types.InvalidResource,
            "setBindGroup",
            "a texture view of this device",
            view_id.raw().to_string(),
          )
        }
        self.texture(view.texture) |> ignore
        let usage = if kind is Texture(_) {
          @types.TextureUsages::texture_binding()
        } else {
          @types.TextureUsages::storage_binding()
        }
        scope.use_texture(view.texture, usage)
      }
      _ => ()
    }
  }
}

///|
// A pass can refer to a query set after its owner has destroyed it.
fn Hub::query_set(
  self : Hub,
  id : @types.QuerySetId,
  at : String,
) -> @types.QuerySetDescriptor raise Refused {
  guard self.query_sets.get(id.raw()) is Some(set) else {
    raise invalid(
      @types.InvalidResource,
      at,
      "a live query set of this device",
      id.raw().to_string(),
    )
  }
  set
}
