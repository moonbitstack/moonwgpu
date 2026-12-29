// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Why this backend could not translate a WGSL shader to MSL.
priv suberror MslError {
  Unsupported(String)
}

///|
/// A flat Metal binding slot assignment for one pipeline. Buffer, texture, and
/// sampler tables are allocated independently starting from 0, keeping vertex
/// buffers at 20..27 and immediates (push constants) at 29.
priv struct MetalBindingPlan {
  buffer_slots : Map[Int32, Int32]
  texture_slots : Map[Int32, Int32]
  sampler_slots : Map[Int32, Int32]
  visibilities : Map[Int32, @types.ShaderStages]
  dynamic_bindings : Map[Int32, Array[Int32]]
}

///|
fn binding_key(group : Int32, binding : Int32) -> Int32 {
  group * 1024 + binding
}

///|
/// Immediate (push constant) buffer slot in Metal's buffer table.
let mtl_immediates_slot : Int32 = 29

///|
fn empty_binding_plan() -> MetalBindingPlan {
  {
    buffer_slots: Map([]),
    texture_slots: Map([]),
    sampler_slots: Map([]),
    visibilities: Map([]),
    dynamic_bindings: Map([]),
  }
}

///|
fn build_binding_plan(
  layout : @types.PipelineLayoutDescriptor,
  bind_group_layouts : Map[UInt64, @types.BindGroupLayoutDescriptor],
) -> MetalBindingPlan raise @hal.HalError {
  let plan = empty_binding_plan()
  let mut next_buffer = 0
  let mut next_texture = 0
  let mut next_sampler = 0
  for group_index, layout_id in layout.bind_group_layouts {
    let bgl = match bind_group_layouts.get(layout_id.raw()) {
      Some(bgl) => bgl
      None =>
        raise @hal.HalError::missing(
          "metal bind group layout \{layout_id.raw()}",
        )
    }
    let sorted = bgl.entries.copy()
    sorted.sort_by(fn(a, b) { a.binding.compare(b.binding) })
    let dynamics : Array[Int32] = []
    for entry in sorted {
      let key = binding_key(group_index, entry.binding)
      plan.visibilities[key] = entry.visibility
      match entry.kind {
        @types.BindingLayout::Buffer(buf_layout) => {
          if next_buffer >= 20 {
            raise @hal.HalError::unsupported(
              "metal: pipeline uses more than 20 buffer bindings",
            )
          }
          plan.buffer_slots[key] = next_buffer
          next_buffer = next_buffer + 1
          if buf_layout.has_dynamic_offset {
            dynamics.push(entry.binding)
          }
        }
        @types.BindingLayout::Texture(_)
        | @types.BindingLayout::StorageTexture(_) => {
          if next_texture >= 31 {
            raise @hal.HalError::unsupported(
              "metal: pipeline uses more than 31 texture bindings",
            )
          }
          plan.texture_slots[key] = next_texture
          next_texture = next_texture + 1
        }
        @types.BindingLayout::Sampler(_) => {
          if next_sampler >= 16 {
            raise @hal.HalError::unsupported(
              "metal: pipeline uses more than 16 sampler bindings",
            )
          }
          plan.sampler_slots[key] = next_sampler
          next_sampler = next_sampler + 1
        }
      }
    }
    if !dynamics.is_empty() {
      plan.dynamic_bindings[group_index] = dynamics
    }
  }
  plan
}

///|
fn default_binding_plan(shaders : Array[@moonnaga.Module]) -> MetalBindingPlan {
  let plan = empty_binding_plan()
  let buffer_keys : Array[(Int32, Int32)] = []
  let texture_keys : Array[(Int32, Int32)] = []
  let sampler_keys : Array[(Int32, Int32)] = []
  let seen_buf : Map[Int32, Bool] = Map([])
  let seen_tex : Map[Int32, Bool] = Map([])
  let seen_smp : Map[Int32, Bool] = Map([])
  let all_stages = @types.ShaderStages::vertex() |
    @types.ShaderStages::fragment() |
    @types.ShaderStages::compute()
  for shader in shaders {
    for i in 0..<shader.global_variables.len() {
      let global = shader.global_variables.get(@moonnaga.Handle::new(i))
      match global.binding {
        Some(rb) => {
          let key = binding_key(rb.group, rb.binding)
          plan.visibilities[key] = all_stages
          match global.space {
            @moonnaga.Uniform | @moonnaga.Storage(_) =>
              if !seen_buf.contains(key) {
                seen_buf[key] = true
                buffer_keys.push((rb.group, rb.binding))
              }
            @moonnaga.Handle =>
              match shader.type_inner(global.ty) {
                @moonnaga.Image(_) =>
                  if !seen_tex.contains(key) {
                    seen_tex[key] = true
                    texture_keys.push((rb.group, rb.binding))
                  }
                @moonnaga.Sampler(_) =>
                  if !seen_smp.contains(key) {
                    seen_smp[key] = true
                    sampler_keys.push((rb.group, rb.binding))
                  }
                _ => ()
              }
            _ => ()
          }
        }
        None => ()
      }
    }
  }
  fn cmp_pair(a : (Int32, Int32), b : (Int32, Int32)) -> Int32 {
    let g = a.0.compare(b.0)
    if g != 0 {
      g
    } else {
      a.1.compare(b.1)
    }
  }
  buffer_keys.sort_by(cmp_pair)
  texture_keys.sort_by(cmp_pair)
  sampler_keys.sort_by(cmp_pair)
  for idx, pair in buffer_keys {
    plan.buffer_slots[binding_key(pair.0, pair.1)] = idx
  }
  for idx, pair in texture_keys {
    plan.texture_slots[binding_key(pair.0, pair.1)] = idx
  }
  for idx, pair in sampler_keys {
    plan.sampler_slots[binding_key(pair.0, pair.1)] = idx
  }
  plan
}

///|
fn plan_cache_key(
  shader : @moonnaga.Module,
  plan : MetalBindingPlan,
  overrides : Map[String, Double],
) -> String {
  let parts : Array[String] = []
  for i in 0..<shader.global_variables.len() {
    let global = shader.global_variables.get(@moonnaga.Handle::new(i))
    match global.binding {
      Some(rb) => {
        let key = binding_key(rb.group, rb.binding)
        match global.space {
          @moonnaga.Uniform | @moonnaga.Storage(_) => {
            let slot = plan.buffer_slots.get(key).unwrap_or(-1)
            parts.push("b\{rb.group}_\{rb.binding}=\{slot}")
          }
          @moonnaga.Handle =>
            match shader.type_inner(global.ty) {
              @moonnaga.Image(_) => {
                let slot = plan.texture_slots.get(key).unwrap_or(-1)
                parts.push("t\{rb.group}_\{rb.binding}=\{slot}")
              }
              @moonnaga.Sampler(_) => {
                let slot = plan.sampler_slots.get(key).unwrap_or(-1)
                parts.push("s\{rb.group}_\{rb.binding}=\{slot}")
              }
              _ => ()
            }
          _ => ()
        }
      }
      None => ()
    }
  }
  if !overrides.is_empty() {
    let keys : Array[String] = []
    for k, _ in overrides {
      keys.push(k)
    }
    keys.sort_by(fn(a, b) { a.compare(b) })
    for k in keys {
      parts.push("o:\{k}=\{overrides.get(k).unwrap()}")
    }
  }
  parts.join(",")
}

///|
/// The MSL source generated for one shader module. Entry points are renamed to
/// `mwg_entry_<index>` so a shader with several stages never collides with
/// Metal's own entry-point naming rules.
priv struct MslOutput {
  source : String
  entry_names : Map[String, String]
  workgroup_sizes : Map[String, Array[Int32]]
}

///|
fn msl_handle_id(handle : @moonnaga.Handle) -> Int32 {
  handle.to_int()
}

///|
fn msl_struct_name(handle : @moonnaga.Handle) -> String {
  "mwg_s_" + msl_handle_id(handle).to_string()
}

///|
fn msl_func_name(handle : @moonnaga.Handle) -> String {
  "mwg_fn_" + msl_handle_id(handle).to_string()
}

///|
fn msl_global_name(handle : @moonnaga.Handle) -> String {
  "mwg_g_" + msl_handle_id(handle).to_string()
}

///|
fn msl_const_name(handle : @moonnaga.Handle) -> String {
  "mwg_c_" + msl_handle_id(handle).to_string()
}

///|
fn msl_local_name(handle : @moonnaga.Handle) -> String {
  "mwg_l_" + msl_handle_id(handle).to_string()
}

///|
fn msl_arg_name(index : Int32) -> String {
  "mwg_a_" + index.to_string()
}

///|
fn msl_scalar_name(scalar : @moonnaga.Scalar) -> String {
  match scalar.kind {
    @moonnaga.Float =>
      if scalar.width == 2 {
        "half"
      } else if scalar.width == 8 {
        "double"
      } else {
        "float"
      }
    @moonnaga.Sint => if scalar.width == 8 { "long" } else { "int" }
    @moonnaga.Uint => if scalar.width == 8 { "ulong" } else { "uint" }
    @moonnaga.Bool => "bool"
    @moonnaga.AbstractInt => "int"
    @moonnaga.AbstractFloat => "float"
  }
}

///|
fn msl_address_space(space : @moonnaga.AddressSpace) -> String {
  match space {
    @moonnaga.Function => "thread"
    @moonnaga.Private => "thread"
    @moonnaga.WorkGroup => "threadgroup"
    @moonnaga.Uniform => "constant"
    @moonnaga.Storage(_) => "device"
    @moonnaga.PushConstant => "constant"
    @moonnaga.Handle => "thread"
  }
}

///|
fn msl_type(
  shader : @moonnaga.Module,
  handle : @moonnaga.Handle,
) -> String raise MslError {
  match shader.type_inner(handle) {
    @moonnaga.Scalar(scalar) => msl_scalar_name(scalar)
    @moonnaga.Vector(vector) =>
      msl_scalar_name(vector.scalar) + vector.size.to_int().to_string()
    @moonnaga.Matrix(matrix) =>
      msl_scalar_name(matrix.scalar) +
      matrix.columns.to_int().to_string() +
      "x" +
      matrix.rows.to_int().to_string()
    @moonnaga.Array(array) =>
      match array.size {
        @moonnaga.Fixed(count) =>
          "array<" +
          msl_type(shader, array.base) +
          ", " +
          count.to_string() +
          ">"
        @moonnaga.Override | @moonnaga.Dynamic =>
          raise Unsupported(
            "metal: a runtime-sized array can only be a storage buffer or a tail",
          )
      }
    @moonnaga.Struct(_) => msl_struct_name(handle)
    @moonnaga.Pointer(pointer) =>
      msl_address_space(pointer.space) +
      " " +
      msl_type(shader, pointer.base) +
      "*"
    @moonnaga.ValuePointer(pointer) =>
      msl_address_space(pointer.space) +
      " " +
      msl_scalar_name(pointer.scalar) +
      (match pointer.size {
        Some(size) => size.to_int().to_string()
        None => ""
      }) +
      "*"
    @moonnaga.Atomic(scalar) =>
      match scalar.kind {
        @moonnaga.Sint => "atomic_int"
        _ => "atomic_uint"
      }
    @moonnaga.Image(_) | @moonnaga.Sampler(_) | @moonnaga.BindingArray(_) =>
      raise Unsupported("metal: an image or sampler has no value type")
    @moonnaga.AccelerationStructure(_) | @moonnaga.RayQuery(_) =>
      raise Unsupported("metal: ray tracing types are not supported")
    @moonnaga.CoopMatrix(_) =>
      raise Unsupported("metal: cooperative matrices are not supported")
  }
}
