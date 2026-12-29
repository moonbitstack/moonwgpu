// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
