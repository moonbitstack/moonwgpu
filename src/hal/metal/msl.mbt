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
  }
}

///|
fn msl_image_type(image : @moonnaga.ImageType) -> String raise MslError {
  let sampled = "float"
  match image.class {
    @moonnaga.Sampling =>
      match (image.dim, image.arrayed) {
        (@moonnaga.D1, false) => "texture1d<" + sampled + ">"
        (@moonnaga.D1, true) => "texture1d_array<" + sampled + ">"
        (@moonnaga.D2, false) => "texture2d<" + sampled + ">"
        (@moonnaga.D2, true) => "texture2d_array<" + sampled + ">"
        (@moonnaga.D3, false) => "texture3d<" + sampled + ">"
        (@moonnaga.D3, true) =>
          raise Unsupported("metal: a 3D array texture is not expressible")
        (@moonnaga.Cube, false) => "texturecube<" + sampled + ">"
        (@moonnaga.Cube, true) => "texturecube_array<" + sampled + ">"
      }
    @moonnaga.Depth =>
      match (image.dim, image.arrayed) {
        (@moonnaga.D2, false) => "depth2d<" + sampled + ">"
        (@moonnaga.D2, true) => "depth2d_array<" + sampled + ">"
        (@moonnaga.Cube, false) => "depthcube<" + sampled + ">"
        (@moonnaga.Cube, true) => "depthcube_array<" + sampled + ">"
        _ => raise Unsupported("metal: only 2D and cube depth textures exist")
      }
    @moonnaga.Storage(access, format) => {
      let access_name = match access {
        @moonnaga.Read => "access::read"
        @moonnaga.Write => "access::write"
        @moonnaga.ReadWrite => "access::read_write"
      }
      let elem = if format.has_suffix("uint") {
        "uint"
      } else if format.has_suffix("sint") {
        "int"
      } else {
        "float"
      }
      let base = match (image.dim, image.arrayed) {
        (@moonnaga.D1, false) => "texture1d"
        (@moonnaga.D1, true) => "texture1d_array"
        (@moonnaga.D2, false) => "texture2d"
        (@moonnaga.D2, true) => "texture2d_array"
        (@moonnaga.D3, false) => "texture3d"
        _ => raise Unsupported("metal: unsupported storage texture dimension")
      }
      base + "<" + elem + ", " + access_name + ">"
    }
  }
}

///|
/// The vertex-buffer slot the backend uses. Vertex buffers begin at 20 so they
/// never collide with bind-group buffers below that point.
fn mtl_vertex_buffer_slot(slot : Int32) -> Int32 {
  20 + slot
}

///|
fn global_pointee_type(
  shader : @moonnaga.Module,
  ty : @moonnaga.Handle,
) -> @moonnaga.Handle {
  match shader.type_inner(ty) {
    @moonnaga.Array(array) => array.base
    _ => ty
  }
}

///|
fn msl_global_param(
  shader : @moonnaga.Module,
  index : Int32,
  global : @moonnaga.GlobalVariable,
  plan : MetalBindingPlan,
  is_helper~ : Bool = false,
) -> String? raise MslError {
  let handle = @moonnaga.Handle::new(index)
  let name = msl_global_name(handle)
  match global.binding {
    Some(binding) => {
      let key = binding_key(binding.group, binding.binding)
      match global.space {
        @moonnaga.Uniform => {
          let slot = match plan.buffer_slots.get(key) {
            Some(slot) => slot
            None =>
              raise Unsupported(
                "metal: uniform binding (\{binding.group}, \{binding.binding}) is not in the pipeline layout",
              )
          }
          let pointee = global_pointee_type(shader, global.ty)
          let attr = if is_helper { "" } else { " [[buffer(\{slot})]]" }
          Some("constant " + msl_type(shader, pointee) + "* " + name + attr)
        }
        @moonnaga.Storage(access) => {
          let slot = match plan.buffer_slots.get(key) {
            Some(slot) => slot
            None =>
              raise Unsupported(
                "metal: storage binding (\{binding.group}, \{binding.binding}) is not in the pipeline layout",
              )
          }
          let pointee = global_pointee_type(shader, global.ty)
          let qualifier = match access {
            @moonnaga.Read => "const device "
            _ => "device "
          }
          let attr = if is_helper { "" } else { " [[buffer(\{slot})]]" }
          Some(qualifier + msl_type(shader, pointee) + "* " + name + attr)
        }
        @moonnaga.Handle =>
          match shader.type_inner(global.ty) {
            @moonnaga.Image(image) => {
              let slot = match plan.texture_slots.get(key) {
                Some(slot) => slot
                None =>
                  raise Unsupported(
                    "metal: texture binding (\{binding.group}, \{binding.binding}) is not in the pipeline layout",
                  )
              }
              let attr = if is_helper { "" } else { " [[texture(\{slot})]]" }
              Some(msl_image_type(image) + " " + name + attr)
            }
            @moonnaga.Sampler(_) => {
              let slot = match plan.sampler_slots.get(key) {
                Some(slot) => slot
                None =>
                  raise Unsupported(
                    "metal: sampler binding (\{binding.group}, \{binding.binding}) is not in the pipeline layout",
                  )
              }
              let attr = if is_helper { "" } else { " [[sampler(\{slot})]]" }
              Some("sampler " + name + attr)
            }
            _ =>
              raise Unsupported(
                "metal: a handle-space global must be a texture or sampler",
              )
          }
        _ =>
          raise Unsupported(
            "metal: only uniform, storage, texture and sampler resources are supported",
          )
      }
    }
    None =>
      match global.space {
        @moonnaga.PushConstant => {
          let pointee = global_pointee_type(shader, global.ty)
          let attr = if is_helper {
            ""
          } else {
            " [[buffer(\{mtl_immediates_slot})]]"
          }
          Some("constant " + msl_type(shader, pointee) + "* " + name + attr)
        }
        @moonnaga.WorkGroup =>
          if is_helper {
            let pointee = global_pointee_type(shader, global.ty)
            Some("threadgroup " + msl_type(shader, pointee) + "* " + name)
          } else {
            None
          }
        @moonnaga.Private =>
          if is_helper {
            let pointee = global_pointee_type(shader, global.ty)
            Some("thread " + msl_type(shader, pointee) + "* " + name)
          } else {
            None
          }
        _ => None
      }
  }
}

///|
fn msl_global_params(
  shader : @moonnaga.Module,
  plan : MetalBindingPlan,
  is_helper~ : Bool = false,
) -> Array[String] raise MslError {
  let params : Array[String] = []
  for i in 0..<shader.global_variables.len() {
    let global = shader.global_variables.get(@moonnaga.Handle::new(i))
    match msl_global_param(shader, i, global, plan, is_helper~) {
      Some(param) => params.push(param)
      None => ()
    }
  }
  params
}

///|
fn msl_global_names(shader : @moonnaga.Module) -> Array[String] {
  let names : Array[String] = []
  for i in 0..<shader.global_variables.len() {
    let global = shader.global_variables.get(@moonnaga.Handle::new(i))
    let include_global = match global.binding {
      Some(_) => true
      None =>
        match global.space {
          @moonnaga.PushConstant | @moonnaga.WorkGroup | @moonnaga.Private =>
            true
          _ => false
        }
    }
    if include_global {
      names.push(msl_global_name(@moonnaga.Handle::new(i)))
    }
  }
  names
}

///|
fn msl_emit_entry_local_globals(
  shader : @moonnaga.Module,
  is_compute : Bool,
  out : Array[String],
  indent : String,
) -> Unit raise MslError {
  for i in 0..<shader.global_variables.len() {
    let handle = @moonnaga.Handle::new(i)
    let global = shader.global_variables.get(handle)
    if global.binding is Some(_) {
      continue
    }
    let name = msl_global_name(handle)
    match global.space {
      @moonnaga.WorkGroup =>
        if is_compute {
          match shader.type_inner(global.ty) {
            @moonnaga.Array(array) =>
              match array.size {
                @moonnaga.Fixed(count) =>
                  out.push(
                    indent +
                    "threadgroup " +
                    msl_type(shader, array.base) +
                    " " +
                    name +
                    "[" +
                    count.to_string() +
                    "];",
                  )
                _ =>
                  raise Unsupported(
                    "metal: workgroup array must have a fixed size",
                  )
              }
            _ => {
              let storage = "mwg_wg_" + i.to_string()
              out.push(
                indent +
                "threadgroup " +
                msl_type(shader, global.ty) +
                " " +
                storage +
                ";",
              )
              out.push(
                indent +
                "threadgroup " +
                msl_type(shader, global.ty) +
                "* " +
                name +
                " = &" +
                storage +
                ";",
              )
            }
          }
        }
      @moonnaga.Private =>
        match shader.type_inner(global.ty) {
          @moonnaga.Array(array) =>
            match array.size {
              @moonnaga.Fixed(count) =>
                out.push(
                  indent +
                  msl_type(shader, array.base) +
                  " " +
                  name +
                  "[" +
                  count.to_string() +
                  "] = {};",
                )
              _ =>
                raise Unsupported("metal: private array must have a fixed size")
            }
          _ => {
            let storage = "mwg_pv_" + i.to_string()
            let init = match global.init {
              Some(expr) => msl_const_expr(shader, expr)
              None => "{}"
            }
            out.push(
              indent +
              msl_type(shader, global.ty) +
              " " +
              storage +
              " = " +
              init +
              ";",
            )
            out.push(
              indent +
              "thread " +
              msl_type(shader, global.ty) +
              "* " +
              name +
              " = &" +
              storage +
              ";",
            )
          }
        }
      _ => ()
    }
  }
}

///|
priv struct MslContext {
  shader : @moonnaga.Module
  func : @moonnaga.Function
  aliases : Array[String]
  globals : Array[String]
  overrides : Map[String, Double]
  named : Map[Int32, String]
  call_results : Map[Int32, String]
  mut next_temp : Int32
  wrap_return_struct : String?
}

///|
fn MslContext::expr_type(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> @moonnaga.Handle {
  self.func.expr_types[handle.to_int()]
}

///|
fn MslContext::temp(self : MslContext, prefix : String) -> String {
  let index = self.next_temp
  self.next_temp = index + 1
  "mwg_" + prefix + "_" + index.to_string()
}

///|
fn MslContext::arg_expr(self : MslContext, index : Int32) -> String {
  if index.to_int() < self.aliases.length() {
    self.aliases[index.to_int()]
  } else {
    msl_arg_name(index)
  }
}

///|
fn MslContext::global_is_buffer_pointer(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> Bool {
  match self.func.expressions.get(handle) {
    @moonnaga.GlobalVariable(global) =>
      match self.shader.global_variables.get(global).space {
        @moonnaga.Uniform
        | @moonnaga.Storage(_)
        | @moonnaga.PushConstant
        | @moonnaga.WorkGroup
        | @moonnaga.Private => true
        _ => false
      }
    _ => false
  }
}

///|
fn MslContext::global_is_array(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> Bool {
  match self.func.expressions.get(handle) {
    @moonnaga.GlobalVariable(global) =>
      match
        self.shader.type_inner(self.shader.global_variables.get(global).ty) {
        @moonnaga.Array(_) => true
        _ => false
      }
    _ => false
  }
}

///|
fn MslContext::arg_is_pointer(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> Bool {
  match self.func.expressions.get(handle) {
    @moonnaga.FunctionArgument(index) =>
      match self.shader.type_inner(self.func.arguments[index.to_int()].ty) {
        @moonnaga.Pointer(_) => true
        _ => false
      }
    _ => false
  }
}

///|
fn MslContext::needs_deref(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> Bool {
  match self.func.expressions.get(handle) {
    @moonnaga.GlobalVariable(_) =>
      self.global_is_buffer_pointer(handle) && !self.global_is_array(handle)
    @moonnaga.FunctionArgument(_) => self.arg_is_pointer(handle)
    _ => false
  }
}

///|
fn msl_literal(lit : @moonnaga.Literal) -> String {
  match lit {
    @moonnaga.F64(value) => value.to_string()
    @moonnaga.F32(value) => {
      let s = value.to_string()
      if s.contains(".") || s.contains("e") || s.contains("E") {
        s + "f"
      } else {
        s + ".0f"
      }
    }
    @moonnaga.F16(value) => "half(" + value.to_f32().to_string() + ")"
    @moonnaga.U32(value) => value.to_string() + "u"
    @moonnaga.I32(value) => value.to_string()
    @moonnaga.U64(value) => value.to_string() + "ul"
    @moonnaga.I64(value) => value.to_string() + "l"
    @moonnaga.Bool(value) => if value { "true" } else { "false" }
    @moonnaga.AbstractInt(value) => value.to_string()
    @moonnaga.AbstractFloat(value) => value.to_string()
  }
}

///|
fn msl_binary_op(op : @moonnaga.BinaryOperator) -> String? {
  match op {
    @moonnaga.Add => Some("+")
    @moonnaga.Subtract => Some("-")
    @moonnaga.Multiply => Some("*")
    @moonnaga.Divide => Some("/")
    @moonnaga.Modulo => Some("%")
    @moonnaga.Equal => Some("==")
    @moonnaga.NotEqual => Some("!=")
    @moonnaga.Less => Some("<")
    @moonnaga.LessEqual => Some("<=")
    @moonnaga.Greater => Some(">")
    @moonnaga.GreaterEqual => Some(">=")
    @moonnaga.And => Some("&")
    @moonnaga.ExclusiveOr => Some("^")
    @moonnaga.InclusiveOr => Some("|")
    @moonnaga.LogicalAnd => Some("&&")
    @moonnaga.LogicalOr => Some("||")
    @moonnaga.ShiftLeft => Some("<<")
    @moonnaga.ShiftRight => Some(">>")
  }
}

///|
fn msl_math_name(fun : @moonnaga.MathFunction) -> String? {
  match fun {
    @moonnaga.Abs => Some("abs")
    @moonnaga.Min => Some("min")
    @moonnaga.Max => Some("max")
    @moonnaga.Clamp => Some("clamp")
    @moonnaga.Saturate => Some("saturate")
    @moonnaga.Cos => Some("cos")
    @moonnaga.Cosh => Some("cosh")
    @moonnaga.Sin => Some("sin")
    @moonnaga.Sinh => Some("sinh")
    @moonnaga.Tan => Some("tan")
    @moonnaga.Tanh => Some("tanh")
    @moonnaga.Acos => Some("acos")
    @moonnaga.Asin => Some("asin")
    @moonnaga.Atan => Some("atan")
    @moonnaga.Atan2 => Some("atan2")
    @moonnaga.Asinh => Some("asinh")
    @moonnaga.Acosh => Some("acosh")
    @moonnaga.Atanh => Some("atanh")
    @moonnaga.Radians => Some("radians")
    @moonnaga.Degrees => Some("degrees")
    @moonnaga.Ceil => Some("ceil")
    @moonnaga.Floor => Some("floor")
    @moonnaga.Round => Some("round")
    @moonnaga.Fract => Some("fract")
    @moonnaga.Trunc => Some("trunc")
    @moonnaga.Ldexp => Some("ldexp")
    @moonnaga.Exp => Some("exp")
    @moonnaga.Exp2 => Some("exp2")
    @moonnaga.Log => Some("log")
    @moonnaga.Log2 => Some("log2")
    @moonnaga.Pow => Some("pow")
    @moonnaga.Dot => Some("dot")
    @moonnaga.Dot4I8Packed => Some("dot4i8_packed")
    @moonnaga.Dot4U8Packed => Some("dot4u8_packed")
    @moonnaga.Outer => Some("outer_product")
    @moonnaga.Cross => Some("cross")
    @moonnaga.Distance => Some("distance")
    @moonnaga.Length => Some("length")
    @moonnaga.Normalize => Some("normalize")
    @moonnaga.FaceForward => Some("faceforward")
    @moonnaga.Reflect => Some("reflect")
    @moonnaga.Refract => Some("refract")
    @moonnaga.Sign => Some("sign")
    @moonnaga.Fma => Some("fma")
    @moonnaga.Mix => Some("mix")
    @moonnaga.Step => Some("step")
    @moonnaga.SmoothStep => Some("smoothstep")
    @moonnaga.Sqrt => Some("sqrt")
    @moonnaga.InverseSqrt => Some("rsqrt")
    @moonnaga.Inverse => Some("inverse")
    @moonnaga.Transpose => Some("transpose")
    @moonnaga.Determinant => Some("determinant")
    @moonnaga.QuantizeToF16 => Some("quantize_to_f16")
    @moonnaga.CountTrailingZeros => Some("ctz")
    @moonnaga.CountLeadingZeros => Some("clz")
    @moonnaga.CountOneBits => Some("popcount")
    @moonnaga.ReverseBits => Some("reverse_bits")
    @moonnaga.ExtractBits => Some("extract_bits")
    @moonnaga.InsertBits => Some("insert_bits")
    @moonnaga.FirstTrailingBit => Some("ffs")
    @moonnaga.FirstLeadingBit => Some("clz")
    _ => None
  }
}

///|
fn msl_swizzle(pattern : Array[@moonnaga.SwizzleComponent]) -> String {
  let out = StringBuilder()
  for component in pattern {
    match component {
      @moonnaga.X => out.write_char('x')
      @moonnaga.Y => out.write_char('y')
      @moonnaga.Z => out.write_char('z')
      @moonnaga.W => out.write_char('w')
    }
  }
  out.to_string()
}

///|
fn msl_access_index(
  ctx : MslContext,
  base : @moonnaga.Handle,
  index : Int32,
) -> String raise MslError {
  let base_type = ctx.expr_type(base)
  let base_expr = msl_expr(ctx, base)
  let deref = ctx.needs_deref(base)
  match ctx.shader.type_inner(base_type) {
    @moonnaga.Struct(_) => {
      let target = if deref { "(*" + base_expr + ")" } else { base_expr }
      target + ".m_" + index.to_string()
    }
    @moonnaga.Vector(_) => {
      let target = if deref { "(*" + base_expr + ")" } else { base_expr }
      target + "[" + index.to_string() + "]"
    }
    @moonnaga.Matrix(_) =>
      if deref {
        "(*" + base_expr + ")[" + index.to_string() + "]"
      } else {
        base_expr + "[" + index.to_string() + "]"
      }
    @moonnaga.Array(_) => base_expr + "[" + index.to_string() + "]"
    _ => base_expr + "[" + index.to_string() + "]"
  }
}

///|
fn MslContext::image_type_of(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> @moonnaga.ImageType? {
  match self.shader.type_inner(self.expr_type(handle)) {
    @moonnaga.Image(image) => Some(image)
    _ =>
      match self.func.expressions.get(handle) {
        @moonnaga.GlobalVariable(global) =>
          match
            self.shader.type_inner(self.shader.global_variables.get(global).ty) {
            @moonnaga.Image(image) => Some(image)
            _ => None
          }
        _ => None
      }
  }
}

///|
fn MslContext::is_atomic_pointer(
  self : MslContext,
  handle : @moonnaga.Handle,
) -> Bool {
  match self.shader.type_inner(self.expr_type(handle)) {
    @moonnaga.Atomic(_) => true
    @moonnaga.Pointer(ptr) =>
      match self.shader.type_inner(ptr.base) {
        @moonnaga.Atomic(_) => true
        _ => false
      }
    _ => false
  }
}

///|
fn msl_coord_cast(dim : @moonnaga.ImageDimension, coord : String) -> String {
  match dim {
    @moonnaga.D1 => "uint(" + coord + ")"
    @moonnaga.D2 | @moonnaga.Cube => "uint2(" + coord + ")"
    @moonnaga.D3 => "uint3(" + coord + ")"
  }
}

///|
fn msl_load(
  ctx : MslContext,
  inner : @moonnaga.Handle,
) -> String raise MslError {
  let target = match ctx.func.expressions.get(inner) {
    @moonnaga.GlobalVariable(_) =>
      if ctx.global_is_array(inner) {
        msl_expr(ctx, inner)
      } else if ctx.needs_deref(inner) {
        "(*" + msl_expr(ctx, inner) + ")"
      } else {
        msl_expr(ctx, inner)
      }
    @moonnaga.FunctionArgument(_) =>
      if ctx.arg_is_pointer(inner) {
        "(*" + msl_expr(ctx, inner) + ")"
      } else {
        msl_expr(ctx, inner)
      }
    @moonnaga.LocalVariable(_) => msl_expr(ctx, inner)
    @moonnaga.Load(_)
    | @moonnaga.Access(_)
    | @moonnaga.AccessIndex(_)
    | @moonnaga.Swizzle(_) => msl_expr(ctx, inner)
    _ =>
      if ctx.needs_deref(inner) {
        "(*" + msl_expr(ctx, inner) + ")"
      } else {
        msl_expr(ctx, inner)
      }
  }
  if ctx.is_atomic_pointer(inner) {
    "atomic_load_explicit(&(" + target + "), memory_order_relaxed)"
  } else {
    target
  }
}

///|
fn msl_store_pointer(
  ctx : MslContext,
  pointer : @moonnaga.Handle,
) -> String raise MslError {
  match ctx.func.expressions.get(pointer) {
    @moonnaga.GlobalVariable(_) | @moonnaga.FunctionArgument(_) =>
      if ctx.needs_deref(pointer) {
        "(*" + msl_expr(ctx, pointer) + ")"
      } else {
        msl_expr(ctx, pointer)
      }
    _ => msl_expr(ctx, pointer)
  }
}

///|
fn msl_image_sample(
  ctx : MslContext,
  sample : @moonnaga.ImageSampleExpr,
) -> String raise MslError {
  if sample.gather is Some(_) {
    raise Unsupported("metal: textureGather is not supported yet")
  }
  if sample.offset is Some(_) {
    raise Unsupported("metal: a textureSample offset is not supported yet")
  }
  let image = msl_expr(ctx, sample.image)
  let sampler = msl_expr(ctx, sample.sampler)
  let coordinate = msl_expr(ctx, sample.coordinate)
  let args : Array[String] = [sampler, coordinate]
  match sample.array_index {
    Some(index) => args.push("uint(" + msl_expr(ctx, index) + ")")
    None => ()
  }
  match sample.depth_ref {
    Some(reference) => {
      args.push(msl_expr(ctx, reference))
      match sample.level {
        @moonnaga.Auto => ()
        @moonnaga.Zero => args.push("level(0.0f)")
        @moonnaga.Exact(handle) =>
          args.push("level(" + msl_expr(ctx, handle) + ")")
        @moonnaga.Bias(handle) =>
          args.push("bias(" + msl_expr(ctx, handle) + ")")
        @moonnaga.Gradient(_, _) =>
          raise Unsupported("metal: gradient level on a comparison sample")
      }
      image + ".sample_compare(" + args.join(", ") + ")"
    }
    None => {
      match sample.level {
        @moonnaga.Auto => ()
        @moonnaga.Zero => args.push("level(0.0f)")
        @moonnaga.Exact(handle) =>
          args.push("level(" + msl_expr(ctx, handle) + ")")
        @moonnaga.Bias(handle) =>
          args.push("bias(" + msl_expr(ctx, handle) + ")")
        @moonnaga.Gradient(dx, dy) =>
          args.push(
            "gradient2d(" + msl_expr(ctx, dx) + ", " + msl_expr(ctx, dy) + ")",
          )
      }
      image + ".sample(" + args.join(", ") + ")"
    }
  }
}

///|
fn msl_const_expr(
  shader : @moonnaga.Module,
  handle : @moonnaga.Handle,
) -> String raise MslError {
  match shader.const_expressions.get(handle) {
    @moonnaga.Literal(lit) => msl_literal(lit)
    @moonnaga.Constant(constant) => msl_const_name(constant)
    @moonnaga.Compose(compose) => {
      let parts : Array[String] = []
      for component in compose.components {
        parts.push(msl_const_expr(shader, component))
      }
      match shader.type_inner(compose.ty) {
        @moonnaga.Struct(_) =>
          msl_struct_name(compose.ty) + "{" + parts.join(", ") + "}"
        _ => msl_type(shader, compose.ty) + "(" + parts.join(", ") + ")"
      }
    }
    @moonnaga.Splat(splat) => msl_const_expr(shader, splat.value)
    @moonnaga.Binary(binary) => {
      let op = match msl_binary_op(binary.op) {
        Some(op) => op
        None => raise Unsupported("metal: unsupported constant operator")
      }
      "(" +
      msl_const_expr(shader, binary.left) +
      " " +
      op +
      " " +
      msl_const_expr(shader, binary.right) +
      ")"
    }
    @moonnaga.Unary(unary) => {
      let op = match unary.op {
        @moonnaga.Negate => "-"
        @moonnaga.LogicalNot => "!"
        @moonnaga.BitwiseNot => "~"
      }
      op + msl_const_expr(shader, unary.expr)
    }
    @moonnaga.As(as_expr) => "(" + msl_const_expr(shader, as_expr.expr) + ")"
    @moonnaga.Math(math) => {
      let name = match msl_math_name(math.fun) {
        Some(name) => name
        None => raise Unsupported("metal: unsupported constant math function")
      }
      let args = [msl_const_expr(shader, math.arg)]
      match math.arg1 {
        Some(arg) => args.push(msl_const_expr(shader, arg))
        None => ()
      }
      match math.arg2 {
        Some(arg) => args.push(msl_const_expr(shader, arg))
        None => ()
      }
      name + "(" + args.join(", ") + ")"
    }
    @moonnaga.ZeroValue(_) => "{}"
    _ => raise Unsupported("metal: unsupported constant initializer")
  }
}

///|
fn msl_expr(
  ctx : MslContext,
  handle : @moonnaga.Handle,
) -> String raise MslError {
  match ctx.named.get(handle.to_int()) {
    Some(name) => return name
    None => ()
  }
  match ctx.func.expressions.get(handle) {
    @moonnaga.Literal(lit) => msl_literal(lit)
    @moonnaga.Constant(constant) => msl_const_name(constant)
    @moonnaga.Override(over) => {
      let value = ctx.shader.overrides.get(over)
      match ctx.overrides.get(value.name) {
        Some(override_val) =>
          match ctx.shader.type_inner(value.ty) {
            @moonnaga.Scalar(s) =>
              match s.kind {
                @moonnaga.Bool =>
                  if override_val != 0.0 {
                    "true"
                  } else {
                    "false"
                  }
                @moonnaga.Sint => override_val.to_int().to_string()
                @moonnaga.Uint => override_val.to_int().to_string() + "u"
                @moonnaga.Float =>
                  if s.width == 2 {
                    "half(" + override_val.to_string() + ")"
                  } else {
                    "float(" + override_val.to_string() + ")"
                  }
                _ => override_val.to_string()
              }
            _ => override_val.to_string()
          }
        None =>
          match value.init {
            Some(init) => msl_const_expr(ctx.shader, init)
            None =>
              raise Unsupported("metal: override '\{value.name}' has no value")
          }
      }
    }
    @moonnaga.ZeroValue(ty) => msl_type(ctx.shader, ty) + "{}"
    @moonnaga.Compose(compose) => {
      let parts : Array[String] = []
      for component in compose.components {
        parts.push(msl_expr(ctx, component))
      }
      match ctx.shader.type_inner(compose.ty) {
        @moonnaga.Struct(_) =>
          msl_struct_name(compose.ty) + "{" + parts.join(", ") + "}"
        @moonnaga.Vector(_) =>
          msl_type(ctx.shader, compose.ty) + "(" + parts.join(", ") + ")"
        @moonnaga.Matrix(_) =>
          msl_type(ctx.shader, compose.ty) + "(" + parts.join(", ") + ")"
        @moonnaga.Array(_) =>
          msl_type(ctx.shader, compose.ty) + "{" + parts.join(", ") + "}"
        _ => parts.join(", ")
      }
    }
    @moonnaga.Access(access) => {
      let base_type = ctx.expr_type(access.base)
      let base = msl_expr(ctx, access.base)
      match ctx.shader.type_inner(base_type) {
        @moonnaga.Vector(_) | @moonnaga.Matrix(_) =>
          if ctx.needs_deref(access.base) {
            "(*" + base + ")[" + msl_expr(ctx, access.index) + "]"
          } else {
            base + "[" + msl_expr(ctx, access.index) + "]"
          }
        @moonnaga.Array(_) => base + "[" + msl_expr(ctx, access.index) + "]"
        _ => base + "[" + msl_expr(ctx, access.index) + "]"
      }
    }
    @moonnaga.AccessIndex(access) =>
      msl_access_index(ctx, access.base, access.index)
    @moonnaga.Splat(splat) => {
      let ty = ctx.expr_type(handle)
      msl_type(ctx.shader, ty) + "(" + msl_expr(ctx, splat.value) + ")"
    }
    @moonnaga.Swizzle(swizzle) =>
      msl_expr(ctx, swizzle.vector) + "." + msl_swizzle(swizzle.pattern)
    @moonnaga.FunctionArgument(index) => ctx.arg_expr(index)
    @moonnaga.GlobalVariable(global) => msl_global_name(global)
    @moonnaga.LocalVariable(variable) => msl_local_name(variable)
    @moonnaga.Load(inner) => msl_load(ctx, inner)
    @moonnaga.ImageSample(sample) => msl_image_sample(ctx, sample)
    @moonnaga.ImageLoad(load) => {
      let image = msl_expr(ctx, load.image)
      let coordinate = msl_expr(ctx, load.coordinate)
      let (dim, is_storage) = match ctx.image_type_of(load.image) {
        Some(info) =>
          (
            info.dim,
            match info.class {
              @moonnaga.Storage(_, _) => true
              _ => false
            },
          )
        None => (@moonnaga.D2, false)
      }
      let args : Array[String] = [msl_coord_cast(dim, coordinate)]
      match load.array_index {
        Some(index) => args.push("uint(" + msl_expr(ctx, index) + ")")
        None => ()
      }
      if !is_storage {
        match load.level {
          Some(level) => args.push("uint(" + msl_expr(ctx, level) + ")")
          None => ()
        }
      }
      image + ".read(" + args.join(", ") + ")"
    }
    @moonnaga.ImageQuery(query) => {
      let image = msl_expr(ctx, query.image)
      let ty = ctx.expr_type(handle)
      match query.query {
        @moonnaga.Size =>
          match ctx.shader.type_inner(ty) {
            @moonnaga.Vector(v) =>
              if v.size == @moonnaga.Tri {
                msl_type(ctx.shader, ty) +
                "(uint(" +
                image +
                ".get_width()), uint(" +
                image +
                ".get_height()), uint(" +
                image +
                ".get_depth()))"
              } else {
                msl_type(ctx.shader, ty) +
                "(uint(" +
                image +
                ".get_width()), uint(" +
                image +
                ".get_height()))"
              }
            _ => "uint(" + image + ".get_width())"
          }
        @moonnaga.NumLevels => "uint(" + image + ".get_num_mip_levels())"
        @moonnaga.NumLayers => "uint(" + image + ".get_array_size())"
        @moonnaga.NumSamples => "uint(" + image + ".get_sample_count())"
      }
    }
    @moonnaga.Unary(unary) => {
      let op = match unary.op {
        @moonnaga.Negate => "-"
        @moonnaga.LogicalNot => "!"
        @moonnaga.BitwiseNot => "~"
      }
      "(" + op + msl_expr(ctx, unary.expr) + ")"
    }
    @moonnaga.Binary(binary) => {
      let op = match msl_binary_op(binary.op) {
        Some(op) => op
        None => raise Unsupported("metal: unsupported binary operator")
      }
      "(" +
      msl_expr(ctx, binary.left) +
      " " +
      op +
      " " +
      msl_expr(ctx, binary.right) +
      ")"
    }
    @moonnaga.Select(select) => {
      let condition_type = ctx.expr_type(select.condition)
      match ctx.shader.type_inner(condition_type) {
        @moonnaga.Vector(_) =>
          "select(" +
          msl_expr(ctx, select.reject) +
          ", " +
          msl_expr(ctx, select.accept) +
          ", " +
          msl_expr(ctx, select.condition) +
          ")"
        _ =>
          "(" +
          msl_expr(ctx, select.condition) +
          " ? " +
          msl_expr(ctx, select.accept) +
          " : " +
          msl_expr(ctx, select.reject) +
          ")"
      }
    }
    @moonnaga.Derivative(derivative) => {
      let name = match derivative.axis {
        @moonnaga.X => "dfdx"
        @moonnaga.Y => "dfdy"
        @moonnaga.Width => "fwidth"
      }
      name + "(" + msl_expr(ctx, derivative.expr) + ")"
    }
    @moonnaga.Relational(relational) => {
      let name = match relational.fun {
        @moonnaga.All => "all"
        @moonnaga.Any => "any"
        @moonnaga.IsNan => "isnan"
        @moonnaga.IsInf => "isinf"
      }
      name + "(" + msl_expr(ctx, relational.argument) + ")"
    }
    @moonnaga.Math(math) => {
      let name = match msl_math_name(math.fun) {
        Some(name) => name
        None =>
          raise Unsupported("metal: this math function is not supported yet")
      }
      let args : Array[String] = [msl_expr(ctx, math.arg)]
      match math.arg1 {
        Some(arg) => args.push(msl_expr(ctx, arg))
        None => ()
      }
      match math.arg2 {
        Some(arg) => args.push(msl_expr(ctx, arg))
        None => ()
      }
      match math.arg3 {
        Some(arg) => args.push(msl_expr(ctx, arg))
        None => ()
      }
      name + "(" + args.join(", ") + ")"
    }
    @moonnaga.As(as_expr) => {
      let target = ctx.expr_type(handle)
      let target_name = msl_type(ctx.shader, target)
      if as_expr.convert is None {
        "as_type<" + target_name + ">(" + msl_expr(ctx, as_expr.expr) + ")"
      } else {
        "static_cast<" + target_name + ">(" + msl_expr(ctx, as_expr.expr) + ")"
      }
    }
    @moonnaga.CallResult(_) =>
      match ctx.call_results.get(handle.to_int()) {
        Some(name) => name
        None => raise Unsupported("metal: a call result is not available")
      }
    @moonnaga.WorkGroupUniformLoadResult(_) =>
      match ctx.call_results.get(handle.to_int()) {
        Some(name) => name
        None =>
          raise Unsupported("metal: a workgroup uniform load result is missing")
      }
    @moonnaga.ArrayLength(_) =>
      raise Unsupported("metal: arrayLength is not supported yet")
    @moonnaga.Subgroup(subgroup) => {
      let a = match subgroup.arg {
        Some(arg) => msl_expr(ctx, arg)
        None => ""
      }
      let b = match subgroup.arg2 {
        Some(arg) => msl_expr(ctx, arg)
        None => ""
      }
      match subgroup.op {
        @moonnaga.Add => "simd_sum(" + a + ")"
        @moonnaga.Mul => "simd_product(" + a + ")"
        @moonnaga.Min => "simd_min(" + a + ")"
        @moonnaga.Max => "simd_max(" + a + ")"
        @moonnaga.And => "simd_and(" + a + ")"
        @moonnaga.Or => "simd_or(" + a + ")"
        @moonnaga.Xor => "simd_xor(" + a + ")"
        @moonnaga.ExclusiveAdd => "simd_prefix_exclusive_sum(" + a + ")"
        @moonnaga.ExclusiveMul => "simd_prefix_exclusive_product(" + a + ")"
        @moonnaga.InclusiveAdd => "simd_prefix_inclusive_sum(" + a + ")"
        @moonnaga.InclusiveMul => "simd_prefix_inclusive_product(" + a + ")"
        @moonnaga.Broadcast => "simd_broadcast(" + a + ", " + b + ")"
        @moonnaga.BroadcastFirst => "simd_broadcast_first(" + a + ")"
        @moonnaga.Shuffle => "simd_shuffle(" + a + ", " + b + ")"
        @moonnaga.ShuffleXor => "simd_shuffle_xor(" + a + ", " + b + ")"
        @moonnaga.ShuffleUp => "simd_shuffle_up(" + a + ", " + b + ")"
        @moonnaga.ShuffleDown => "simd_shuffle_down(" + a + ", " + b + ")"
        @moonnaga.Ballot =>
          "uint4(uint(as_type<uint2>(simd_ballot(" +
          a +
          ")).x), uint(as_type<uint2>(simd_ballot(" +
          a +
          ")).y), 0u, 0u)"
        @moonnaga.SubgroupAll => "simd_all(" + a + ")"
        @moonnaga.SubgroupAny => "simd_any(" + a + ")"
      }
    }
    @moonnaga.AtomicResult(_) =>
      match ctx.call_results.get(handle.to_int()) {
        Some(name) => name
        None => raise Unsupported("metal: an atomic result is not available")
      }
  }
}

///|
fn msl_emit_statements(
  ctx : MslContext,
  statements : Array[@moonnaga.Statement],
  indent : String,
  out : Array[String],
) -> Unit raise MslError {
  for statement in statements {
    match statement {
      @moonnaga.Emit(handle) => {
        if ctx.named.contains(handle.to_int()) {
          continue
        }
        let named = ctx.func.named_expressions.contains(handle.to_int())
        match ctx.call_results.get(handle.to_int()) {
          Some(temp) => if named { ctx.named[handle.to_int()] = temp }
          None =>
            if named {
              let name = ctx.temp("n")
              let value = msl_expr(ctx, handle)
              out.push(indent + "auto " + name + " = " + value + ";")
              ctx.named[handle.to_int()] = name
            }
        }
      }
      @moonnaga.Block(statements) => {
        out.push(indent + "{")
        msl_emit_statements(ctx, statements, indent + "  ", out)
        out.push(indent + "}")
      }
      @moonnaga.If(iff) => {
        let condition = msl_expr(ctx, iff.condition)
        out.push(indent + "if (" + condition + ") {")
        msl_emit_statements(ctx, iff.accept, indent + "  ", out)
        if !iff.reject.is_empty() {
          out.push(indent + "} else {")
          msl_emit_statements(ctx, iff.reject, indent + "  ", out)
        }
        out.push(indent + "}")
      }
      @moonnaga.Switch(switch_stmt) => {
        out.push(
          indent + "switch (" + msl_expr(ctx, switch_stmt.selector) + ") {",
        )
        for arm in switch_stmt.cases {
          let label = match arm.value {
            @moonnaga.I32(value) => "case " + value.to_string() + ":"
            @moonnaga.U32(value) => "case " + value.to_string() + "u:"
            @moonnaga.I64(value) => "case " + value.to_string() + "l:"
            @moonnaga.U64(value) => "case " + value.to_string() + "ul:"
            @moonnaga.Default => "default:"
          }
          out.push(indent + label)
          msl_emit_statements(ctx, arm.body, indent + "  ", out)
          if !arm.fall_through &&
            (
              arm.body.is_empty() ||
              !is_terminating_statement(arm.body[arm.body.length() - 1])
            ) {
            out.push(indent + "  break;")
          }
        }
        out.push(indent + "}")
      }
      @moonnaga.Loop(loop_stmt) => {
        out.push(indent + "while (true) {")
        msl_emit_statements(ctx, loop_stmt.body, indent + "  ", out)
        if !loop_stmt.continuing.is_empty() {
          msl_emit_statements(ctx, loop_stmt.continuing, indent + "  ", out)
        }
        match loop_stmt.break_if {
          Some(condition) =>
            out.push(indent + "  if (" + msl_expr(ctx, condition) + ") break;")
          None => ()
        }
        out.push(indent + "}")
      }
      @moonnaga.Break => out.push(indent + "break;")
      @moonnaga.Continue => out.push(indent + "continue;")
      @moonnaga.Return(value) =>
        match (value, ctx.wrap_return_struct) {
          (Some(value), Some(wrapper)) =>
            out.push(
              indent + "return " + wrapper + "{" + msl_expr(ctx, value) + "};",
            )
          (Some(value), None) =>
            out.push(indent + "return " + msl_expr(ctx, value) + ";")
          (None, _) => out.push(indent + "return;")
        }
      @moonnaga.Kill => out.push(indent + "discard_fragment();")
      @moonnaga.ControlBarrier(kind) =>
        if kind == @moonnaga.Subgroup {
          out.push(indent + "simdgroup_barrier(mem_flags::mem_threadgroup);")
        } else {
          out.push(indent + "threadgroup_barrier(mem_flags::mem_threadgroup);")
        }
      @moonnaga.MemoryBarrier(_) =>
        out.push(indent + "threadgroup_barrier(mem_flags::mem_device);")
      @moonnaga.Store(store) => {
        let pointer = msl_store_pointer(ctx, store.pointer)
        let value = msl_expr(ctx, store.value)
        if ctx.is_atomic_pointer(store.pointer) {
          out.push(
            indent +
            "atomic_store_explicit(&(" +
            pointer +
            "), " +
            value +
            ", memory_order_relaxed);",
          )
        } else {
          out.push(indent + pointer + " = " + value + ";")
        }
      }
      @moonnaga.ImageStore(store) => {
        let image = msl_expr(ctx, store.image)
        let coordinate = msl_expr(ctx, store.coordinate)
        let value = msl_expr(ctx, store.value)
        let dim = match ctx.image_type_of(store.image) {
          Some(info) => info.dim
          None => @moonnaga.D2
        }
        let args : Array[String] = [value, msl_coord_cast(dim, coordinate)]
        match store.array_index {
          Some(index) => args.push("uint(" + msl_expr(ctx, index) + ")")
          None => ()
        }
        out.push(indent + image + ".write(" + args.join(", ") + ");")
      }
      @moonnaga.Atomic(atom) => {
        let pointer = msl_store_pointer(ctx, atom.pointer)
        let value = msl_expr(ctx, atom.value)
        let op = match atom.fun {
          @moonnaga.AtomicAdd => "atomic_fetch_add_explicit"
          @moonnaga.AtomicSubtract => "atomic_fetch_sub_explicit"
          @moonnaga.AtomicAnd => "atomic_fetch_and_explicit"
          @moonnaga.AtomicExclusiveOr => "atomic_fetch_xor_explicit"
          @moonnaga.AtomicInclusiveOr => "atomic_fetch_or_explicit"
          @moonnaga.AtomicMin => "atomic_fetch_min_explicit"
          @moonnaga.AtomicMax => "atomic_fetch_max_explicit"
          @moonnaga.AtomicExchange => "atomic_exchange_explicit"
          @moonnaga.AtomicCompareExchangeWeak =>
            raise Unsupported(
              "metal: atomicCompareExchangeWeak is not supported yet",
            )
        }
        let name = ctx.temp("atom")
        ctx.call_results[atom.result.to_int()] = name
        out.push(
          indent +
          "auto " +
          name +
          " = " +
          op +
          "(&(" +
          pointer +
          "), " +
          value +
          ", memory_order_relaxed);",
        )
      }
      @moonnaga.WorkGroupUniformLoad(load) => {
        let name = ctx.temp("wgu")
        ctx.call_results[load.result.to_int()] = name
        out.push(
          indent +
          "auto " +
          name +
          " = " +
          msl_store_pointer(ctx, load.pointer) +
          ";",
        )
      }
      @moonnaga.Call(call) => {
        let name = msl_func_name(call.function)
        let args : Array[String] = []
        for global in ctx.globals {
          args.push(global)
        }
        for arg in call.arguments {
          args.push(msl_expr(ctx, arg))
        }
        match call.result {
          Some(result) => {
            let temp = ctx.temp("call")
            ctx.call_results[result.to_int()] = temp
            out.push(
              indent +
              "auto " +
              temp +
              " = " +
              name +
              "(" +
              args.join(", ") +
              ");",
            )
          }
          None => out.push(indent + name + "(" + args.join(", ") + ");")
        }
      }
    }
  }
}

///|
fn is_terminating_statement(statement : @moonnaga.Statement) -> Bool {
  match statement {
    @moonnaga.Break
    | @moonnaga.Continue
    | @moonnaga.Return(_)
    | @moonnaga.Kill => true
    _ => false
  }
}

///|
fn msl_function_params(
  shader : @moonnaga.Module,
  func : @moonnaga.Function,
  globals : Array[String],
) -> Array[String] raise MslError {
  let params = globals.copy()
  for i, arg in func.arguments {
    params.push(msl_type(shader, arg.ty) + " " + msl_arg_name(i))
  }
  params
}

///|
fn msl_function_return(
  shader : @moonnaga.Module,
  func : @moonnaga.Function,
) -> String raise MslError {
  match func.result.ty {
    Some(ty) => msl_type(shader, ty)
    None => "void"
  }
}

///|
fn msl_emit_function_body(
  ctx : MslContext,
  out : Array[String],
  indent : String,
) -> Unit raise MslError {
  for i in 0..<ctx.func.local_variables.len() {
    let variable = ctx.func.local_variables.get(@moonnaga.Handle::new(i))
    out.push(
      indent +
      msl_type(ctx.shader, variable.ty) +
      " " +
      msl_local_name(@moonnaga.Handle::new(i)) +
      ";",
    )
    match variable.init {
      Some(init) =>
        out.push(
          indent +
          msl_local_name(@moonnaga.Handle::new(i)) +
          " = " +
          msl_expr(ctx, init) +
          ";",
        )
      None => ()
    }
  }
  msl_emit_statements(ctx, ctx.func.body, indent, out)
}

///|
fn msl_builtin_attribute(builtin : @moonnaga.BuiltIn) -> String? {
  match builtin {
    @moonnaga.Position(_) => Some("[[position]]")
    @moonnaga.ViewIndex => Some("[[view_index]]")
    @moonnaga.BaseInstance => Some("[[base_instance]]")
    @moonnaga.BaseVertex => Some("[[base_vertex]]")
    @moonnaga.ClipDistance => Some("[[clip_distance]]")
    @moonnaga.PointSize => Some("[[point_size]]")
    @moonnaga.InstanceIndex => Some("[[instance_id]]")
    @moonnaga.VertexIndex => Some("[[vertex_id]]")
    @moonnaga.DrawId => Some("[[draw_id]]")
    @moonnaga.FragDepth => Some("[[depth(any)]]")
    @moonnaga.PointCoord => Some("[[point_coord]]")
    @moonnaga.FrontFacing => Some("[[front_facing]]")
    @moonnaga.PrimitiveIndex => Some("[[primitive_id]]")
    @moonnaga.SampleIndex => Some("[[sample_id]]")
    @moonnaga.SampleMask => Some("[[sample_mask]]")
    @moonnaga.GlobalInvocationId => Some("[[thread_position_in_grid]]")
    @moonnaga.LocalInvocationId => Some("[[thread_position_in_threadgroup]]")
    @moonnaga.LocalInvocationIndex => Some("[[thread_index_in_threadgroup]]")
    @moonnaga.WorkgroupId => Some("[[threadgroup_position_in_grid]]")
    @moonnaga.WorkgroupSize => Some("[[threads_per_threadgroup]]")
    @moonnaga.NumWorkgroups => Some("[[threadgroups_per_grid]]")
    @moonnaga.NumSubgroups => Some("[[simdgroups_per_threadgroup]]")
    @moonnaga.SubgroupId => Some("[[simdgroup_index_in_threadgroup]]")
    @moonnaga.SubgroupInvocationId => Some("[[thread_index_in_simdgroup]]")
    @moonnaga.SubgroupSize => Some("[[simdgroup_size]]")
    _ => None
  }
}

///|
fn msl_interpolate_attribute(
  interpolate : @moonnaga.InterpolationBinding?,
) -> String {
  match interpolate {
    None => ""
    Some(binding) =>
      match (binding.interpolation, binding.sampling) {
        (@moonnaga.Flat, _) => " [[flat]]"
        (@moonnaga.Linear, Some(@moonnaga.Centroid)) =>
          " [[centroid_no_perspective]]"
        (@moonnaga.Linear, Some(@moonnaga.Sample)) =>
          " [[sample_no_perspective]]"
        (@moonnaga.Linear, _) => " [[center_no_perspective]]"
        (@moonnaga.Perspective, Some(@moonnaga.Centroid)) =>
          " [[centroid_perspective]]"
        (@moonnaga.Perspective, Some(@moonnaga.Sample)) =>
          " [[sample_perspective]]"
        (@moonnaga.Perspective, _) => ""
      }
  }
}

///|
fn collect_struct_io_modes(
  shader : @moonnaga.Module,
) -> Map[Int32, Int32] raise MslError {
  let modes : Map[Int32, Int32] = Map([])
  for entry in shader.entry_points {
    let func = shader.functions.get(entry.function)
    match func.result.ty {
      Some(ty) =>
        match shader.type_inner(ty) {
          @moonnaga.Struct(_) => {
            let mode = match entry.stage {
              @moonnaga.Vertex => 1
              @moonnaga.Fragment => 2
              _ => 0
            }
            if mode != 0 {
              match modes.get(ty.to_int()) {
                Some(previous) =>
                  if previous != mode {
                    raise Unsupported(
                      "metal: one struct cannot be both a vertex output and a fragment output",
                    )
                  }
                None => modes[ty.to_int()] = mode
              }
            }
          }
          _ => ()
        }
      None => ()
    }
  }
  modes
}

///|
fn msl_struct_declarations(
  shader : @moonnaga.Module,
  modes : Map[Int32, Int32],
) -> Array[String] raise MslError {
  let out : Array[String] = []
  for i in 0..<shader.types.len() {
    let handle = @moonnaga.Handle::new(i)
    let ty = shader.types.get(handle)
    match ty.inner {
      @moonnaga.Struct(structure) => {
        let mode = modes.get(i).unwrap_or(0)
        out.push("struct " + msl_struct_name(handle) + " {")
        for j, field in structure.members {
          let mut attr = ""
          let mut array_suffix = ""
          let mut field_type = msl_type(shader, field.ty)
          match field.binding {
            Some(@moonnaga.Location(location)) =>
              if mode == 1 {
                attr = " [[user(locn" +
                  location.to_string() +
                  ")]]" +
                  msl_interpolate_attribute(field.interpolate)
              } else if mode == 2 {
                attr = " [[color(" + location.to_string() + ")]]"
              }
            Some(@moonnaga.BuiltIn(builtin)) =>
              match msl_builtin_attribute(builtin) {
                Some(text) =>
                  if builtin == @moonnaga.ClipDistance {
                    match shader.type_inner(field.ty) {
                      @moonnaga.Array(array) =>
                        match array.size {
                          @moonnaga.Fixed(count) => {
                            field_type = msl_type(shader, array.base)
                            array_suffix = " [" + count.to_string() + "]"
                            attr = " " + text
                          }
                          _ =>
                            raise Unsupported(
                              "metal: clip_distance must be a fixed-size array",
                            )
                        }
                      _ =>
                        raise Unsupported(
                          "metal: clip_distance must be a fixed-size array",
                        )
                    }
                  } else {
                    attr = " " + text
                  }
                None => ()
              }
            None => ()
          }
          out.push(
            "  " +
            field_type +
            " m_" +
            j.to_string() +
            attr +
            array_suffix +
            ";",
          )
        }
        out.push("};")
      }
      _ => ()
    }
  }
  out
}

///|
fn msl_const_declarations(
  shader : @moonnaga.Module,
) -> Array[String] raise MslError {
  let out : Array[String] = []
  for i in 0..<shader.constants.len() {
    let handle = @moonnaga.Handle::new(i)
    let constant = shader.constants.get(handle)
    let init = msl_const_expr(shader, constant.init)
    out.push(
      "constant " +
      msl_type(shader, constant.ty) +
      " " +
      msl_const_name(handle) +
      " = " +
      init +
      ";",
    )
  }
  out
}

///|
fn entry_param_builtin(
  shader : @moonnaga.Module,
  builtin : @moonnaga.BuiltIn,
  ty : @moonnaga.Handle,
  name : String,
) -> String raise MslError {
  match msl_builtin_attribute(builtin) {
    Some(attr) => msl_type(shader, ty) + " " + name + " " + attr
    None =>
      raise Unsupported("metal: this builtin is not supported in this stage")
  }
}

///|
fn msl_emit_helper(
  shader : @moonnaga.Module,
  function_handle : @moonnaga.Handle,
  resources : Array[String],
  globals : Array[String],
  overrides : Map[String, Double],
  out : Array[String],
) -> Unit raise MslError {
  let func = shader.functions.get(function_handle)
  let params = msl_function_params(shader, func, resources)
  let return_type = msl_function_return(shader, func)
  let aliases : Array[String] = []
  for i in 0..<func.arguments.length() {
    aliases.push(msl_arg_name(i))
  }
  let ctx : MslContext = {
    shader,
    func,
    aliases,
    globals,
    overrides,
    named: Map([]),
    call_results: Map([]),
    next_temp: 0,
    wrap_return_struct: None,
  }
  out.push(
    return_type +
    " " +
    msl_func_name(function_handle) +
    "(" +
    params.join(", ") +
    ") {",
  )
  msl_emit_function_body(ctx, out, "  ")
  out.push("}")
  out.push("")
}

///|
fn msl_emit_vertex_entry(
  shader : @moonnaga.Module,
  entry : @moonnaga.EntryPoint,
  entry_index : Int32,
  resources : Array[String],
  globals : Array[String],
  overrides : Map[String, Double],
  out : Array[String],
) -> Unit raise MslError {
  let func = shader.functions.get(entry.function)
  let in_fields : Array[String] = []
  let extra_params : Array[String] = []
  let setup : Array[String] = []
  let aliases : Array[String] = []
  let struct_arg_values : Map[Int32, Array[String]] = Map([])
  for i, arg in func.arguments {
    match arg.binding {
      Some(@moonnaga.Location(location)) => {
        let field = "m_a_" + i.to_string()
        in_fields.push(
          msl_type(shader, arg.ty) +
          " " +
          field +
          " [[attribute(" +
          location.to_string() +
          ")]];",
        )
        aliases.push("mwg_in." + field)
      }
      Some(@moonnaga.BuiltIn(builtin)) => {
        let name = "m_b_" + i.to_string()
        extra_params.push(entry_param_builtin(shader, builtin, arg.ty, name))
        aliases.push(name)
      }
      None =>
        match shader.type_inner(arg.ty) {
          @moonnaga.Struct(structure) => {
            let values : Array[String] = []
            for j, mbr in structure.members {
              match mbr.binding {
                Some(@moonnaga.Location(location)) => {
                  let field_name = "m_a_" + i.to_string() + "_" + j.to_string()
                  in_fields.push(
                    msl_type(shader, mbr.ty) +
                    " " +
                    field_name +
                    " [[attribute(" +
                    location.to_string() +
                    ")]];",
                  )
                  values.push("mwg_in." + field_name)
                }
                Some(@moonnaga.BuiltIn(builtin)) => {
                  let name = "m_b_" + i.to_string() + "_" + j.to_string()
                  extra_params.push(
                    entry_param_builtin(shader, builtin, mbr.ty, name),
                  )
                  values.push(name)
                }
                None => values.push(msl_type(shader, mbr.ty) + "{}")
              }
            }
            struct_arg_values[i] = values
            aliases.push(msl_arg_name(i))
          }
          _ =>
            raise Unsupported(
              "metal: a vertex input must be a location, a builtin or a struct of them",
            )
        }
    }
  }
  let in_struct = "mwg_io_in_" + entry_index.to_string()
  if !in_fields.is_empty() {
    out.push("struct " + in_struct + " {")
    for field in in_fields {
      out.push("  " + field)
    }
    out.push("};")
  }
  for i, arg in func.arguments {
    match arg.binding {
      None =>
        match shader.type_inner(arg.ty) {
          @moonnaga.Struct(_) => {
            let values = struct_arg_values.get(i).unwrap()
            setup.push(
              msl_type(shader, arg.ty) +
              " " +
              msl_arg_name(i) +
              "{" +
              values.join(", ") +
              "};",
            )
          }
          _ => ()
        }
      _ => ()
    }
  }
  let (return_type, wrap_return_struct) = match func.result.ty {
    Some(ty) =>
      match func.result.binding {
        Some(@moonnaga.BuiltIn(@moonnaga.Position(_))) => {
          let wrapper = "mwg_vout_" + entry_index.to_string()
          out.push("struct " + wrapper + " {")
          out.push("  " + msl_type(shader, ty) + " m_0 [[position]];")
          out.push("};")
          (wrapper, Some(wrapper))
        }
        Some(_) =>
          raise Unsupported(
            "metal: a vertex return must be a position or a struct",
          )
        None => (msl_type(shader, ty), None)
      }
    None => raise Unsupported("metal: a vertex stage needs a return value")
  }
  let params = resources.copy()
  if !in_fields.is_empty() {
    params.push(in_struct + " mwg_in [[stage_in]]")
  }
  for param in extra_params {
    params.push(param)
  }
  out.push(
    "vertex " +
    return_type +
    " mwg_entry_" +
    entry_index.to_string() +
    "(" +
    params.join(", ") +
    ") {",
  )
  msl_emit_entry_local_globals(shader, false, out, "  ")
  let ctx : MslContext = {
    shader,
    func,
    aliases,
    globals,
    overrides,
    named: Map([]),
    call_results: Map([]),
    next_temp: 0,
    wrap_return_struct,
  }
  for line in setup {
    out.push("  " + line)
  }
  msl_emit_function_body(ctx, out, "  ")
  out.push("}")
  out.push("")
}

///|
fn msl_emit_fragment_entry(
  shader : @moonnaga.Module,
  entry : @moonnaga.EntryPoint,
  entry_index : Int32,
  resources : Array[String],
  globals : Array[String],
  overrides : Map[String, Double],
  out : Array[String],
) -> Unit raise MslError {
  let func = shader.functions.get(entry.function)
  let in_fields : Array[String] = []
  let extra_params : Array[String] = []
  let setup : Array[String] = []
  let aliases : Array[String] = []
  for i, arg in func.arguments {
    match arg.binding {
      Some(@moonnaga.Location(location)) => {
        let field = "m_a_" + i.to_string()
        in_fields.push(
          msl_type(shader, arg.ty) +
          " " +
          field +
          " [[user(locn" +
          location.to_string() +
          ")]]" +
          msl_interpolate_attribute(arg.interpolate) +
          ";",
        )
        aliases.push("mwg_in." + field)
      }
      Some(@moonnaga.BuiltIn(builtin)) => {
        let name = "m_b_" + i.to_string()
        match builtin {
          @moonnaga.Position(_) => {
            in_fields.push(
              msl_type(shader, arg.ty) + " " + name + " [[position]];",
            )
            aliases.push("mwg_in." + name)
          }
          _ => {
            extra_params.push(
              entry_param_builtin(shader, builtin, arg.ty, name),
            )
            aliases.push(name)
          }
        }
      }
      None =>
        match shader.type_inner(arg.ty) {
          @moonnaga.Struct(structure) => {
            let values : Array[String] = []
            for j, mbr in structure.members {
              let field_name = "m_a_" + i.to_string() + "_" + j.to_string()
              match mbr.binding {
                Some(@moonnaga.Location(location)) => {
                  in_fields.push(
                    msl_type(shader, mbr.ty) +
                    " " +
                    field_name +
                    " [[user(locn" +
                    location.to_string() +
                    ")]]" +
                    msl_interpolate_attribute(mbr.interpolate) +
                    ";",
                  )
                  values.push("mwg_in." + field_name)
                }
                Some(@moonnaga.BuiltIn(builtin)) =>
                  match builtin {
                    @moonnaga.Position(_) => {
                      in_fields.push(
                        msl_type(shader, mbr.ty) +
                        " " +
                        field_name +
                        " [[position]];",
                      )
                      values.push("mwg_in." + field_name)
                    }
                    _ => {
                      extra_params.push(
                        entry_param_builtin(shader, builtin, mbr.ty, field_name),
                      )
                      values.push(field_name)
                    }
                  }
                None => values.push(msl_type(shader, mbr.ty) + "{}")
              }
            }
            setup.push(
              msl_type(shader, arg.ty) +
              " " +
              msl_arg_name(i) +
              "{" +
              values.join(", ") +
              "};",
            )
            aliases.push(msl_arg_name(i))
          }
          _ =>
            raise Unsupported(
              "metal: a fragment input must be a location, builtin or struct",
            )
        }
    }
  }
  let in_struct = "mwg_io_in_" + entry_index.to_string()
  if !in_fields.is_empty() {
    out.push("struct " + in_struct + " {")
    for field in in_fields {
      out.push("  " + field)
    }
    out.push("};")
  }
  let (return_type, wrap_return_struct) = match func.result.ty {
    Some(ty) =>
      match func.result.binding {
        Some(@moonnaga.Location(0)) => (msl_type(shader, ty), None)
        Some(@moonnaga.Location(loc)) => {
          let wrapper = "mwg_fout_" + entry_index.to_string()
          out.push("struct " + wrapper + " {")
          out.push(
            "  " +
            msl_type(shader, ty) +
            " m_0 [[color(" +
            loc.to_string() +
            ")]];",
          )
          out.push("};")
          (wrapper, Some(wrapper))
        }
        Some(@moonnaga.BuiltIn(builtin)) => {
          let wrapper = "mwg_fout_" + entry_index.to_string()
          let attr = match msl_builtin_attribute(builtin) {
            Some(attr) => attr
            None =>
              raise Unsupported("metal: unsupported fragment output builtin")
          }
          out.push("struct " + wrapper + " {")
          out.push("  " + msl_type(shader, ty) + " m_0 " + attr + ";")
          out.push("};")
          (wrapper, Some(wrapper))
        }
        None => (msl_type(shader, ty), None)
      }
    None => ("void", None)
  }
  let params = resources.copy()
  if !in_fields.is_empty() {
    params.push(in_struct + " mwg_in [[stage_in]]")
  }
  for param in extra_params {
    params.push(param)
  }
  out.push(
    "fragment " +
    return_type +
    " mwg_entry_" +
    entry_index.to_string() +
    "(" +
    params.join(", ") +
    ") {",
  )
  msl_emit_entry_local_globals(shader, false, out, "  ")
  let ctx : MslContext = {
    shader,
    func,
    aliases,
    globals,
    overrides,
    named: Map([]),
    call_results: Map([]),
    next_temp: 0,
    wrap_return_struct,
  }
  for line in setup {
    out.push("  " + line)
  }
  msl_emit_function_body(ctx, out, "  ")
  out.push("}")
  out.push("")
}

///|
fn msl_emit_compute_entry(
  shader : @moonnaga.Module,
  entry : @moonnaga.EntryPoint,
  entry_index : Int32,
  resources : Array[String],
  globals : Array[String],
  overrides : Map[String, Double],
  out : Array[String],
) -> Unit raise MslError {
  let func = shader.functions.get(entry.function)
  let aliases : Array[String] = []
  let extra_params : Array[String] = []
  for i, arg in func.arguments {
    match arg.binding {
      Some(@moonnaga.BuiltIn(builtin)) => {
        let name = "m_b_" + i.to_string()
        extra_params.push(entry_param_builtin(shader, builtin, arg.ty, name))
        aliases.push(name)
      }
      _ => raise Unsupported("metal: a compute argument must be a builtin")
    }
  }
  let params = resources.copy()
  for param in extra_params {
    params.push(param)
  }
  out.push(
    "kernel void mwg_entry_" +
    entry_index.to_string() +
    "(" +
    params.join(", ") +
    ") {",
  )
  msl_emit_entry_local_globals(shader, true, out, "  ")
  let ctx : MslContext = {
    shader,
    func,
    aliases,
    globals,
    overrides,
    named: Map([]),
    call_results: Map([]),
    next_temp: 0,
    wrap_return_struct: None,
  }
  msl_emit_function_body(ctx, out, "  ")
  out.push("}")
  out.push("")
}

///|
/// Translate a validated WGSL shader into MSL accepted by Metal using the
/// given flat binding plan and pipeline override constants.
fn write_msl_with_plan(
  shader : @moonnaga.Module,
  _info : @valid.ModuleInfo,
  plan : MetalBindingPlan,
  overrides : Map[String, Double],
) -> MslOutput raise MslError {
  let resources = msl_global_params(shader, plan)
  let helper_resources = msl_global_params(shader, plan, is_helper=true)
  let global_names = msl_global_names(shader)
  let modes = collect_struct_io_modes(shader)
  let out : Array[String] = [
    "#include <metal_stdlib>", "using namespace metal;", "",
  ]
  for line in msl_struct_declarations(shader, modes) {
    out.push(line)
  }
  out.push("")
  for line in msl_const_declarations(shader) {
    out.push(line)
  }
  if !shader.constants.is_empty() {
    out.push("")
  }
  let entry_functions : Map[Int32, Bool] = Map([])
  let entry_names : Map[String, String] = Map([])
  let workgroup_sizes : Map[String, Array[Int32]] = Map([])
  for index, entry in shader.entry_points {
    entry_functions[entry.function.to_int()] = true
    entry_names[entry.name] = "mwg_entry_" + index.to_string()
    if entry.stage == @moonnaga.Compute {
      workgroup_sizes[entry.name] = entry.workgroup_size
    }
  }
  for i in 0..<shader.functions.len() {
    let handle = @moonnaga.Handle::new(i)
    if !entry_functions.contains(i) {
      match shader.functions.get(handle).name {
        Some(_) =>
          msl_emit_helper(
            shader, handle, helper_resources, global_names, overrides, out,
          )
        None => ()
      }
    }
  }
  for index, entry in shader.entry_points {
    match entry.stage {
      @moonnaga.Vertex =>
        msl_emit_vertex_entry(
          shader, entry, index, resources, global_names, overrides, out,
        )
      @moonnaga.Fragment =>
        msl_emit_fragment_entry(
          shader, entry, index, resources, global_names, overrides, out,
        )
      @moonnaga.Compute =>
        msl_emit_compute_entry(
          shader, entry, index, resources, global_names, overrides, out,
        )
      _ => raise Unsupported("metal: task and mesh shaders are not supported")
    }
  }
  { source: out.join("\n") + "\n", entry_names, workgroup_sizes, }
}
