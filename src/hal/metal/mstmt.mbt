// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
