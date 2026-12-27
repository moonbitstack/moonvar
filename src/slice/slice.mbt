// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
pub using @fixed {type Order}

///|
/// Why a byte slice, cursor, or byte source operation was refused.
#derive(Eq, Debug)
pub(all) suberror Refused {
  OutOfBounds(offset~ : Int32, need~ : Int32, avail~ : Int32)
  NegativeLength(Int32)
  LengthMismatch(expected~ : Int32, got~ : Int32)
  InvalidRange(start~ : Int32, end~ : Int32, len~ : Int32)
  Truncated(offset~ : Int64, need~ : Int32, avail~ : Int32)
  Overflow(String)
}

///|
/// Render the refusal reason.
pub impl Show for Refused with fn output(self, logger) {
  match self {
    OutOfBounds(offset~, need~, avail~) =>
      logger.write_string(
        "OutOfBounds(offset=\{offset}, need=\{need}, avail=\{avail})",
      )
    NegativeLength(n) => logger.write_string("NegativeLength(\{n})")
    LengthMismatch(expected~, got~) =>
      logger.write_string("LengthMismatch(expected=\{expected}, got=\{got})")
    InvalidRange(start~, end~, len~) =>
      logger.write_string(
        "InvalidRange(start=\{start}, end=\{end}, len=\{len})",
      )
    Truncated(offset~, need~, avail~) =>
      logger.write_string(
        "Truncated(offset=\{offset}, need=\{need}, avail=\{avail})",
      )
    Overflow(msg) => logger.write_string("Overflow(\{msg})")
  }
}

///|
/// Zero-copy mutable view over a contiguous `FixedArray[Byte]` window.
struct MutByteSlice {
  buf : FixedArray[Byte]
  offset : Int32
  len : Int32
}

///|
/// Wrap an entire `FixedArray[Byte]` as a `MutByteSlice` without copying.
pub fn MutByteSlice::of(buf : FixedArray[Byte]) -> MutByteSlice {
  { buf, offset: 0, len: buf.length(), }
}

///|
/// Allocate a new mutable slice of `len` bytes initialized to `fill`.
pub fn MutByteSlice::alloc(
  len : Int32,
  fill~ : Byte = b'\x00',
) -> MutByteSlice raise Refused {
  if len < 0 {
    raise NegativeLength(len)
  }
  { buf: FixedArray::make(len, fill), offset: 0, len, }
}

///|
/// Copy immutable bytes into a fresh mutable slice.
pub fn MutByteSlice::from_bytes(bytes : BytesView) -> MutByteSlice {
  let len = bytes.length()
  let buf = FixedArray::makei(len, i => bytes[i])
  { buf, offset: 0, len, }
}

///|
/// Length of the mutable slice in bytes.
pub fn MutByteSlice::length(self : MutByteSlice) -> Int32 {
  self.len
}

///|
/// Whether the slice has zero bytes.
pub fn MutByteSlice::is_empty(self : MutByteSlice) -> Bool {
  self.len == 0
}

///|
/// Return a zero-copy sub-slice covering `[start, end)`.
pub fn MutByteSlice::sub(
  self : MutByteSlice,
  start : Int32,
  end? : Int32,
) -> MutByteSlice raise Refused {
  let actual_end = match end {
    Some(e) => e
    None => self.len
  }
  if start < 0 || actual_end < start || actual_end > self.len {
    raise InvalidRange(start~, end=actual_end, len=self.len)
  }
  { buf: self.buf, offset: self.offset + start, len: actual_end - start, }
}

///|
/// Copy the active slice window into an immutable `Bytes`.
pub fn MutByteSlice::to_bytes(self : MutByteSlice) -> Bytes {
  Bytes::makei(self.len, i => self.buf[self.offset + i])
}

///|
/// Copy the active slice window into a fresh `FixedArray[Byte]`.
pub fn MutByteSlice::to_array(self : MutByteSlice) -> FixedArray[Byte] {
  FixedArray::makei(self.len, i => self.buf[self.offset + i])
}

///|
#callsite(autofill(loc))
fn MutByteSlice::check_window(
  self : MutByteSlice,
  at : Int32,
  need : Int32,
  loc~ : SourceLoc,
) -> Int32 raise Refused {
  ignore(loc)
  if at < 0 {
    raise NegativeLength(at)
  }
  if need < 0 {
    raise NegativeLength(need)
  }
  let avail = self.len - at
  if avail < need {
    raise OutOfBounds(offset=at, need~, avail=if avail < 0 { 0 } else { avail })
  }
  self.offset + at
}

///|
/// Read a single byte at `index` with bounds checking.
#callsite(autofill(loc))
pub fn MutByteSlice::get(
  self : MutByteSlice,
  index : Int32,
  loc~ : SourceLoc,
) -> Byte raise Refused {
  let pos = self.check_window(index, 1, loc~)
  self.buf[pos]
}

///|
/// Read a single byte at `index` (`slice[i]`), aborting if out of bounds.
#alias("_[_]")
pub fn MutByteSlice::at(self : MutByteSlice, index : Int32) -> Byte {
  if index < 0 || index >= self.len {
    abort("moonvar: MutByteSlice index \{index} out of bounds 0..\{self.len}")
  }
  self.buf[self.offset + index]
}

///|
/// Write a single byte at `index` with bounds checking.
#callsite(autofill(loc))
pub fn MutByteSlice::set(
  self : MutByteSlice,
  index : Int32,
  val : Byte,
  loc~ : SourceLoc,
) -> Unit raise Refused {
  let pos = self.check_window(index, 1, loc~)
  self.buf[pos] = val
}

///|
/// Write a single byte at `index` (`slice[i] = b`), aborting if out of bounds.
#alias("_[_]=_")
pub fn MutByteSlice::set_at(
  self : MutByteSlice,
  index : Int32,
  val : Byte,
) -> Unit {
  if index < 0 || index >= self.len {
    abort("moonvar: MutByteSlice index \{index} out of bounds 0..\{self.len}")
  }
  self.buf[self.offset + index] = val
}

///|
/// Return a clamped zero-copy sub-slice (`slice[start:end]`).
#alias("_[_:_]")
pub fn MutByteSlice::view(
  self : MutByteSlice,
  start~ : Int32 = 0,
  end? : Int32,
) -> MutByteSlice {
  let lo = if start < 0 {
    0
  } else if start > self.len {
    self.len
  } else {
    start
  }
  let hi_raw = match end {
    Some(e) => e
    None => self.len
  }
  let hi = if hi_raw < lo {
    lo
  } else if hi_raw > self.len {
    self.len
  } else {
    hi_raw
  }
  { buf: self.buf, offset: self.offset + lo, len: hi - lo, }
}

///|
/// Fill every byte in the slice with `val`.
pub fn MutByteSlice::fill(self : MutByteSlice, val : Byte) -> Unit {
  for i in 0..<self.len {
    self.buf[self.offset + i] = val
  }
}

///|
/// Copy `src` bytes into `self` starting at `at`.
pub fn MutByteSlice::copy_from(
  self : MutByteSlice,
  src : BytesView,
  at~ : Int32 = 0,
) -> Unit raise Refused {
  let base = self.check_window(at, src.length())
  for i in 0..<src.length() {
    self.buf[base + i] = src[i]
  }
}

///|
/// Overlap-safe copy (memmove semantics) from `src` into `self` starting at `at`.
pub fn MutByteSlice::copy_from_slice(
  self : MutByteSlice,
  src : MutByteSlice,
  at~ : Int32 = 0,
) -> Unit raise Refused {
  let dst_base = self.check_window(at, src.len)
  let src_base = src.offset
  let n = src.len
  if dst_base > src_base {
    for i = n - 1; i >= 0; i = i - 1 {
      self.buf[dst_base + i] = src.buf[src_base + i]
    }
  } else {
    for i in 0..<n {
      self.buf[dst_base + i] = src.buf[src_base + i]
    }
  }
}
