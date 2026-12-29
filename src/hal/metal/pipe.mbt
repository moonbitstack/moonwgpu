// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn Backend::shader_error(
  self : Backend,
  id : UInt64,
  message : String,
  line_num~ : Int32 = 1,
  line_pos~ : Int32 = 1,
) -> @types.ShaderModuleId {
  self.shaders[id] = {
    shader: None,
    info: None,
    libraries: Map([]),
    entry_names: Map([]),
    workgroup_sizes: Map([]),
    messages: [
      @types.CompilationMessage::new(
        message~,
        kind=@types.CompilationMessageType::Error,
        line_num~,
        line_pos~,
      ),
    ],
  }
  @types.ShaderModuleId::from_raw(id)
}

///|
fn Backend::compile_or_cache_library(
  self : Backend,
  source : String,
) -> Result[Int64, String] {
  match self.msl_library_cache.get(source) {
    Some(library) if library != 0L => {
      self.library_cache_hits += 1L
      return Ok(library)
    }
    _ => ()
  }
  let source_bytes = @utf8.encode(source)
  let library = mtl_library_create(
    self.device,
    source_bytes,
    source_bytes.length().reinterpret_as_uint().to_uint64(),
  )
  if library == 0L {
    let detail = last_mtl_error()
    return Err(
      if detail.is_empty() {
        "metal: failed to compile the shader library"
      } else {
        detail
      },
    )
  }
  self.msl_library_cache[source] = library
  Ok(library)
}

///|
/// Builtins carried by struct fields are not part of an entry point's
/// argument/result binding, so the compiler's own validation cannot see them.
/// Check them here against the features enabled on the device.
fn shader_binding_feature_error(
  shader : @moonnaga.Module,
  enabled : @types.Features,
) -> String? {
  let mut uses_clip = false
  let mut uses_primitive = false
  for i in 0..<shader.types.len() {
    match shader.type_inner(@moonnaga.Handle::new(i)) {
      @moonnaga.Struct(structure) =>
        for field in structure.members {
          match field.binding {
            Some(@moonnaga.BuiltIn(@moonnaga.ClipDistance)) => uses_clip = true
            Some(@moonnaga.BuiltIn(@moonnaga.PrimitiveIndex)) =>
              uses_primitive = true
            _ => ()
          }
        }
      _ => ()
    }
  }
  for i in 0..<shader.functions.len() {
    let function = shader.functions.get(@moonnaga.Handle::new(i))
    for argument in function.arguments {
      match argument.binding {
        Some(@moonnaga.BuiltIn(@moonnaga.ClipDistance)) => uses_clip = true
        Some(@moonnaga.BuiltIn(@moonnaga.PrimitiveIndex)) =>
          uses_primitive = true
        _ => ()
      }
    }
    match function.result.binding {
      Some(@moonnaga.BuiltIn(@moonnaga.ClipDistance)) => uses_clip = true
      Some(@moonnaga.BuiltIn(@moonnaga.PrimitiveIndex)) => uses_primitive = true
      _ => ()
    }
  }
  if uses_clip && !enabled.contains(@types.FeatureName::ClipDistances) {
    return Some("metal: `clip_distances` requires the clip-distances feature")
  }
  if uses_primitive && !enabled.contains(@types.FeatureName::PrimitiveIndex) {
    return Some("metal: `primitive_index` requires the primitive-index feature")
  }
  None
}

///|
fn Backend::library_for_plan(
  self : Backend,
  record : ShaderRecord,
  plan : MetalBindingPlan,
  overrides : Map[String, Double],
) -> Int64 raise @hal.HalError {
  let (shader, info) = match (record.shader, record.info) {
    (Some(shader), Some(info)) => (shader, info)
    _ =>
      raise @hal.HalError::failed(
        if record.messages.is_empty() {
          "metal: shader module has compilation errors"
        } else {
          record.messages[0].message
        },
      )
  }
  let key = plan_cache_key(shader, plan, overrides)
  match record.libraries.get(key) {
    Some(library) if library != 0L => {
      self.library_cache_hits += 1L
      return library
    }
    _ => ()
  }
  let output = write_msl_with_plan(shader, info, plan, overrides) catch {
    MslError::Unsupported(message) => raise @hal.HalError::unsupported(message)
  }
  let library = match self.compile_or_cache_library(output.source) {
    Ok(lib) => lib
    Err(message) => raise @hal.HalError::failed(message)
  }
  record.libraries[key] = library
  library
}

///|
pub impl @hal.Hal for Backend with fn create_shader_module(
  self,
  descriptor,
  features? : @types.Features,
) -> @types.ShaderModuleId raise @hal.HalError {
  self.require_available()
  let enabled = features.unwrap_or(self.features())
  let id = self.allocate()
  match descriptor.code {
    @types.ShaderSource::SpirV(_) =>
      return self.shader_error(
        id, "metal: SPIR-V input is not supported; pass WGSL",
      )
    @types.ShaderSource::Wgsl(source) =>
      match @compile.parse(source) {
        Err(e) =>
          return self.shader_error(
            id,
            e.message,
            line_num=e.line,
            line_pos=e.column,
          )
        Ok(shader) => {
          match shader_binding_feature_error(shader, enabled) {
            Some(message) => return self.shader_error(id, message)
            None => ()
          }
          let shader_caps : @valid.Capabilities = {
            f16: enabled.contains(@types.FeatureName::ShaderF16),
            f64: false,
            int64: false,
            push_constant: true,
            clip_distances: enabled.contains(@types.FeatureName::ClipDistances),
            dual_source_blending: false,
            subgroups: enabled.contains(@types.FeatureName::Subgroups),
          }
          match @valid.validate(shader, capabilities=shader_caps) {
            Err(e) =>
              return self.shader_error(id, e.message + " (" + e.subject + ")")
            Ok(info) => {
              let default_plan = default_binding_plan([shader])
              let empty_overrides : Map[String, Double] = Map([])
              let generated : Result[MslOutput, String] = Ok(
                write_msl_with_plan(shader, info, default_plan, empty_overrides),
              ) catch {
                MslError::Unsupported(message) => Err(message)
              }
              let output = match generated {
                Ok(output) => output
                Err(message) => return self.shader_error(id, message)
              }
              let library = match self.compile_or_cache_library(output.source) {
                Ok(lib) => lib
                Err(message) => return self.shader_error(id, message)
              }
              let libraries : Map[String, Int64] = Map([])
              libraries[plan_cache_key(shader, default_plan, empty_overrides)] = library
              self.shaders[id] = {
                shader: Some(shader),
                info: Some(info),
                libraries,
                entry_names: output.entry_names,
                workgroup_sizes: output.workgroup_sizes,
                messages: [],
              }
            }
          }
        }
      }
  }
  @types.ShaderModuleId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn compilation_info(self, id) {
  match self.shaders.get(id.raw()) {
    Some(shader) => shader.messages
    None => []
  }
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group_layout(self, descriptor) -> @types.BindGroupLayoutId raise @hal.HalError {
  self.require_available()
  let id = self.allocate()
  self.bind_group_layouts[id] = descriptor
  @types.BindGroupLayoutId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_bind_group(self, descriptor) -> @types.BindGroupId raise @hal.HalError {
  self.require_available()
  if !self.bind_group_layouts.contains(descriptor.layout.raw()) {
    raise @hal.HalError::missing(
      "metal bind group layout \{descriptor.layout.raw()}",
    )
  }
  for entry in descriptor.entries {
    match entry.resource {
      @types.BindingResource::Buffer(binding) =>
        self.buffer(binding.buffer) |> ignore
      @types.BindingResource::Sampler(sampler) =>
        self.sampler(sampler) |> ignore
      @types.BindingResource::TextureView(view) => {
        self.view(view) |> ignore
        self.texture_for_view(view) |> ignore
      }
    }
  }
  let id = self.allocate()
  self.bind_groups[id] = descriptor
  @types.BindGroupId::from_raw(id)
}

///|
pub impl @hal.Hal for Backend with fn create_pipeline_layout(self, descriptor) -> @types.PipelineLayoutId raise @hal.HalError {
  self.require_available()
  for layout in descriptor.bind_group_layouts {
    if !self.bind_group_layouts.contains(layout.raw()) {
      raise @hal.HalError::missing("metal bind group layout \{layout.raw()}")
    }
  }
  let id = self.allocate()
  self.pipeline_layouts[id] = descriptor
  @types.PipelineLayoutId::from_raw(id)
}

///|
