// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
