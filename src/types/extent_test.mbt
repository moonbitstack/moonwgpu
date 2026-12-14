///|
test "Color interop with moonrgba sRGB and linear sRGB" {
  let css = @moonrgba.Color::srgb(0.5, 0.25, 0.75, alpha=0.8)
  let srgb = @types.Color::from_rgba(css)
  assert_true((srgb.r - 0.5).abs() < 1.0e-9)
  assert_true((srgb.g - 0.25).abs() < 1.0e-9)
  assert_true((srgb.b - 0.75).abs() < 1.0e-9)
  assert_true((srgb.a - 0.8).abs() < 1.0e-9)
  let back = srgb.to_rgba()
  assert_true((back.x - 0.5).abs() < 1.0e-9)
  assert_true((back.alpha - 0.8).abs() < 1.0e-9)

  let lin = @types.Color::from_rgba_linear(css)
  // sRGB 0.5 maps to ~0.214041 in linear sRGB, strictly smaller than 0.5.
  assert_true(lin.r < 0.25 && lin.r > 0.20)
  let back_lin = lin.to_rgba_linear().to_srgb()
  assert_true((back_lin.x - 0.5).abs() < 1.0e-6)
}
