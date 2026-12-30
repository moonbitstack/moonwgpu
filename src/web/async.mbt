// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Resolution state of an asynchronous browser WebGPU promise.
#derive(Eq, Debug)
pub(all) enum WebAsyncState {
  Pending
  Resolved
  Rejected(String)
}

///|
/// One tracked asynchronous operation in `WebAsyncQueue`.
#derive(Eq, Debug)
pub(all) struct WebAsyncJob {
  id : UInt64
  op : WebOp
  state : WebAsyncState
}

///|
/// Deterministic queue modeling browser `Promise` lifecycles without
/// requiring JS-only event loop globals on non-JS targets.
pub struct WebAsyncQueue {
  mut next_id : UInt64
  jobs : Map[UInt64, WebAsyncJob]
}

///|
pub fn WebAsyncQueue::new() -> WebAsyncQueue {
  { next_id: 1UL, jobs: Map([]), }
}

///|
/// Enqueue a pending operation and return its monotonic job id.
pub fn WebAsyncQueue::enqueue(self : WebAsyncQueue, op : WebOp) -> UInt64 {
  let id = self.next_id
  self.next_id = self.next_id + 1UL
  self.jobs[id] = { id, op, state: WebAsyncState::Pending, }
  id
}

///|
/// Mark a pending job as resolved.
pub fn WebAsyncQueue::resolve(self : WebAsyncQueue, id : UInt64) -> Bool {
  match self.jobs.get(id) {
    Some(job) if job.state == WebAsyncState::Pending => {
      self.jobs[id] = { ..job, state: WebAsyncState::Resolved, }
      true
    }
    _ => false
  }
}

///|
/// Mark a pending job as rejected with a diagnostic message.
pub fn WebAsyncQueue::reject(
  self : WebAsyncQueue,
  id : UInt64,
  reason : String,
) -> Bool {
  match self.jobs.get(id) {
    Some(job) if job.state == WebAsyncState::Pending => {
      self.jobs[id] = { ..job, state: WebAsyncState::Rejected(reason), }
      true
    }
    _ => false
  }
}

///|
/// Query the current state of a tracked job.
pub fn WebAsyncQueue::state(
  self : WebAsyncQueue,
  id : UInt64,
) -> WebAsyncState? {
  match self.jobs.get(id) {
    Some(job) => Some(job.state)
    None => None
  }
}

///|
/// Number of currently pending jobs.
pub fn WebAsyncQueue::pending_count(self : WebAsyncQueue) -> Int32 {
  let mut count = 0
  for _, job in self.jobs {
    if job.state == WebAsyncState::Pending {
      count += 1
    }
  }
  count
}

///|
/// Remove completed (resolved or rejected) jobs and return them.
pub fn WebAsyncQueue::drain_completed(
  self : WebAsyncQueue,
) -> Array[WebAsyncJob] {
  let done = []
  let keep = []
  for id, job in self.jobs {
    match job.state {
      WebAsyncState::Pending => keep.push((id, job))
      _ => done.push(job)
    }
  }
  self.jobs.clear()
  for pair in keep {
    let (id, job) = pair
    self.jobs[id] = job
  }
  done
}
