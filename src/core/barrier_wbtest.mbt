// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "barrier planner tracks independent mips and synthesizes transitions" {
  let planner = BarrierPlanner::new()
  let tex = @types.TextureId::from_raw(10UL)
  planner.transition_texture(
    tex,
    mip=0,
    layer=0,
    to=@types.TextureUsages::texture_binding(),
  )
  planner.transition_texture(
    tex,
    mip=1,
    layer=0,
    to=@types.TextureUsages::render_attachment(),
  )
  let p1 = planner.flush()
  assert_eq(p1.length(), 2)
  // Repeated read-only access on mip 0 needs no extra barrier.
  planner.transition_texture(
    tex,
    mip=0,
    layer=0,
    to=@types.TextureUsages::texture_binding(),
  )
  assert_true(planner.flush().is_empty())
  // Write-after-write on mip 1 emits a barrier.
  planner.transition_texture(
    tex,
    mip=1,
    layer=0,
    to=@types.TextureUsages::render_attachment(),
  )
  assert_eq(planner.flush().length(), 1)
}

///|
test "subresource scope allows disjoint mips and rejects same-mip RW conflict" {
  let scope = SubresourceScope::new()
  let tex = @types.TextureId::from_raw(42UL)
  scope.use_texture(
    tex,
    mip=0,
    layer=0,
    usage=@types.TextureUsages::texture_binding(),
  )
  scope.use_texture(
    tex,
    mip=1,
    layer=0,
    usage=@types.TextureUsages::render_attachment(),
  )
  let rejected = try {
    scope.use_texture(
      tex,
      mip=0,
      layer=0,
      usage=@types.TextureUsages::render_attachment(),
    )
    false
  } catch {
    _ => true
  }
  assert_true(rejected)
}
