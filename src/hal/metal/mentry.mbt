// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
