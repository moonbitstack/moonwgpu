// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
