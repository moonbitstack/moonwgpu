// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// What one `CommandEncoder` has recorded so far.
///
/// The frame is a small state machine: a pass has to be ended before the next
/// command, and a finished encoder records nothing more. Both are rules of the
/// specification that a caller notices immediately, so both are refused at
/// once rather than at submit.
pub struct Frame {
  priv owner : Hub?
  priv mut debug_depth : Int32
  commands : Array[@types.Command]
  mut open : Bool
  mut finished : Bool
}

///|
/// Bind a recording to its device at creation. A standalone frame can still
/// produce a raw command list through `finish`.
pub fn Frame::new(hub? : Hub) -> Frame {
  { owner: hub, debug_depth: 0, commands: [], open: false, finished: false, }
}

///|
fn Frame::device(self : Frame) -> Hub raise Refused {
  guard self.owner is Some(hub) else {
    raise invalid(
      @types.InvalidResource,
      "encoder",
      "an encoder created by a device",
      "a standalone frame",
    )
  }
  hub
}

///|
/// Check a resource before recording its backend-local ID in a pass.
pub fn Frame::check_device(
  self : Frame,
  owner : Hub,
  at : String,
) -> Unit raise Refused {
  self.device().check_device(owner, at)
}

///|
/// The reason a command cannot be recorded right now.
fn Frame::refuse_if_busy(self : Frame, at : String) -> Unit raise Refused {
  require(
    !self.finished,
    @types.EncoderFinished,
    at,
    "an encoder that has not finished",
    "a finished encoder",
  )
  require(
    !self.open,
    @types.PassNotEnded,
    at,
    "a pass that has ended",
    "an open pass",
  )
}

///|
/// Refuse a command that arrives while a pass is open or after the encoder has
/// finished. Debug markers and other commands with no recorded effect still
/// have to obey these two rules.
pub fn Frame::check(self : Frame, at : String) -> Unit raise Refused {
  self.refuse_if_busy(at)
}

///|
/// Track debug groups until finish. An unmatched pop invalidates the recording
/// even if a later push would balance the count.
pub fn Frame::push_debug_group(self : Frame) -> Unit raise Refused {
  self.refuse_if_busy("pushDebugGroup")
  if self.debug_depth >= 0 {
    self.debug_depth += 1
  }
}

///|
pub fn Frame::pop_debug_group(self : Frame) -> Unit raise Refused {
  self.refuse_if_busy("popDebugGroup")
  if self.debug_depth >= 0 {
    self.debug_depth -= 1
  }
}

///|
/// Record a command that stands on its own, such as a copy or a clear.
pub fn Frame::record(
  self : Frame,
  command : @types.Command,
) -> Unit raise Refused {
  self.refuse_if_busy("encoder")
  self.commands.push(command)
}

///|
/// Mark the start of a pass.
pub fn Frame::open_pass(self : Frame) -> Unit raise Refused {
  self.refuse_if_busy("beginPass")
  self.open = true
}

///|
/// Mark the end of a pass and keep its recorded commands.
pub fn Frame::close_pass(
  self : Frame,
  command : @types.Command,
) -> Unit raise Refused {
  require(
    self.open,
    @types.InvalidPassState,
    "end",
    "a pass that started",
    "no open pass",
  )
  self.open = false
  self.commands.push(command)
}

///|
/// Finish recording once. A failed attempt also ends the encoder.
pub fn Frame::finish(self : Frame) -> Array[@types.Command] raise Refused {
  defer {
    self.finished = true
  }
  self.refuse_if_busy("finish")
  require(
    self.debug_depth == 0,
    @types.InvalidPassState,
    "finish",
    "balanced debug groups",
    "an unmatched push or pop",
  )
  self.commands.copy()
}

///|
/// A finished recording for one submission to the device that recorded it.
pub struct CommandBuffer {
  label : String
  commands : ArrayView[@types.Command]
  priv recorded : Array[@types.Command]
  priv device_id : UInt64
  priv mut submitted : Bool
}

///|
pub impl @debug.Debug for CommandBuffer with fn to_repr(self) {
  let description : @types.CommandBuffer = {
    label: self.label,
    commands: self.recorded,
  }
  @debug.Debug::to_repr(description)
}

///|
#doc(hidden)
pub extend CommandBuffer with @debug.Debug::{to_repr}

///|
/// Finish this device's recording and freeze its top-level command list.
pub fn Frame::finish_buffer(
  self : Frame,
  label~ : String,
) -> CommandBuffer raise Refused {
  let recorded = self.finish()
  {
    label,
    commands: recorded[:],
    recorded,
    device_id: self.device().device_id,
    submitted: false,
  }
}
