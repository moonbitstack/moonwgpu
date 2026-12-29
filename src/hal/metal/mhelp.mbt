// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
