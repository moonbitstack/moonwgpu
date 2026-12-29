// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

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
