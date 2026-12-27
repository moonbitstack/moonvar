// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Read-only scatter-gather buffer contract over one or more contiguous chunks.
pub(open) trait Buf {
  fn remaining(Self) -> Int32
  fn chunk(Self) -> BytesView
  fn advance(Self, cnt : Int32) -> Unit raise Refused
}

///|
/// Writable bounded buffer contract supporting sequential byte emission.
pub(open) trait BufMut {
  fn remaining_mut(Self) -> Int32
  fn put_u8_mut(Self, v : Byte) -> Unit raise Refused
  fn put_bytes_mut(Self, src : BytesView) -> Unit raise Refused
}

///|
pub impl Buf for Cursor with fn remaining(self) {
  Cursor::remaining(self)
}

///|
pub impl Buf for Cursor with fn chunk(self) {
  self.rest()
}

///|
pub impl Buf for Cursor with fn advance(self, cnt) {
  self.skip(cnt)
}

///|
pub impl BufMut for SliceWriter with fn remaining_mut(self) {
  SliceWriter::remaining(self)
}

///|
pub impl BufMut for SliceWriter with fn put_u8_mut(self, v) {
  self.write_u8(v.to_int())
}

///|
pub impl BufMut for SliceWriter with fn put_bytes_mut(self, src) {
  self.write_bytes(src)
}

///|
/// Scatter-gather slice descriptor pairing a byte view for vectored I/O APIs.
pub struct IoSlice {
  view : BytesView
}

///|
/// Wrap a `BytesView` as an `IoSlice`.
pub fn IoSlice::of(view : BytesView) -> IoSlice {
  { view, }
}

///|
/// Length of the descriptor in bytes.
pub fn IoSlice::length(self : IoSlice) -> Int32 {
  self.view.length()
}

///|
/// Underlying byte view.
pub fn IoSlice::as_bytes(self : IoSlice) -> BytesView {
  self.view
}

///|
/// Zero-copy concatenation of two `Buf` values presented as a single logical stream.
pub struct Chain {
  first : &Buf
  second : &Buf
}

///|
/// Chain `first` followed by `second` without copying either buffer.
pub fn Chain::of(first : &Buf, second : &Buf) -> Chain {
  { first, second, }
}

///|
pub impl Buf for Chain with fn remaining(self) {
  self.first.remaining() + self.second.remaining()
}

///|
pub impl Buf for Chain with fn chunk(self) {
  if self.first.remaining() > 0 {
    self.first.chunk()
  } else {
    self.second.chunk()
  }
}

///|
pub impl Buf for Chain with fn advance(self, cnt) {
  if cnt < 0 {
    raise NegativeLength(cnt)
  }
  let total = self.first.remaining() + self.second.remaining()
  if cnt > total {
    raise OutOfBounds(offset=0, need=cnt, avail=total)
  }
  let mut rem = cnt
  let first_rem = self.first.remaining()
  if first_rem > 0 {
    let take = if rem < first_rem { rem } else { first_rem }
    self.first.advance(take)
    rem = rem - take
  }
  if rem > 0 {
    self.second.advance(rem)
  }
}

///|
pub extend Chain with Buf::{remaining, chunk, advance}

///|
/// Discontiguous queue of byte chunks implementing `Buf` and cross-chunk scalar decoding.
pub struct Rope {
  chunks : Array[BytesView]
  mut head : Int32
  mut offset : Int32
  mut total : Int32
}

///|
/// Construct a `Rope` from an ordered array of byte chunks without flattening.
pub fn Rope::of(chunks : Array[BytesView]) -> Rope {
  let mut total = 0
  let kept : Array[BytesView] = []
  for c in chunks {
    if c.length() > 0 {
      kept.push(c)
      total = total + c.length()
    }
  }
  { chunks: kept, head: 0, offset: 0, total, }
}

///|
/// Append a non-empty chunk to the tail of the rope.
pub fn Rope::push(self : Rope, chunk : BytesView) -> Unit {
  if chunk.length() > 0 {
    self.chunks.push(chunk)
    self.total = self.total + chunk.length()
  }
}

///|
/// Number of unread bytes across all remaining chunks.
pub fn Rope::remaining(self : Rope) -> Int32 {
  self.total
}

///|
/// Whether no unread bytes remain.
pub fn Rope::is_empty(self : Rope) -> Bool {
  self.total == 0
}

///|
/// Current contiguous head chunk view.
pub fn Rope::chunk(self : Rope) -> BytesView {
  while self.head < self.chunks.length() {
    let c = self.chunks[self.head]
    if self.offset < c.length() {
      return c[self.offset:c.length()]
    }
    self.head = self.head + 1
    self.offset = 0
  }
  b""[:]
}

///|
/// Advance the rope by `cnt` bytes across chunk boundaries.
pub fn Rope::advance(self : Rope, cnt : Int32) -> Unit raise Refused {
  if cnt < 0 {
    raise NegativeLength(cnt)
  }
  if cnt > self.total {
    raise OutOfBounds(offset=0, need=cnt, avail=self.total)
  }
  let mut rem = cnt
  while rem > 0 {
    let c = self.chunks[self.head]
    let avail = c.length() - self.offset
    if rem < avail {
      self.offset = self.offset + rem
      self.total = self.total - rem
      rem = 0
    } else {
      self.head = self.head + 1
      self.offset = 0
      self.total = self.total - avail
      rem = rem - avail
    }
  }
}

///|
pub impl Buf for Rope with fn remaining(self) {
  Rope::remaining(self)
}

///|
pub impl Buf for Rope with fn chunk(self) {
  Rope::chunk(self)
}

///|
pub impl Buf for Rope with fn advance(self, cnt) {
  Rope::advance(self, cnt)
}

///|
/// Collect `n` bytes from the rope into a contiguous `Bytes` (fast path avoids copy loop
/// only when a single chunk satisfies `n`, matching `Cursor` byte-for-byte).
pub fn Rope::read_bytes(self : Rope, n : Int32) -> Bytes raise Refused {
  if n < 0 {
    raise NegativeLength(n)
  }
  if n > self.total {
    raise OutOfBounds(offset=0, need=n, avail=self.total)
  }
  if n == 0 {
    return b""
  }
  let first = self.chunk()
  if first.length() >= n {
    let out = first[0:n].to_owned()
    self.advance(n)
    return out
  }
  let buf = @buffer.Buffer(capacity=n)
  let mut left = n
  while left > 0 {
    let c = self.chunk()
    let take = if c.length() < left { c.length() } else { left }
    buf.write_bytesview(c[0:take].to_owned())
    self.advance(take)
    left = left - take
  }
  buf.to_bytes()
}

///|
/// Read an unsigned 8-bit integer across chunks.
pub fn Rope::read_u8(self : Rope) -> Int32 raise Refused {
  let c = self.chunk()
  if c.length() == 0 {
    raise OutOfBounds(offset=0, need=1, avail=0)
  }
  let v = c[0].to_int()
  self.advance(1)
  v
}

///|
/// Read an unsigned 16-bit integer across chunks.
pub fn Rope::read_u16(self : Rope, order~ : Order = Big) -> Int32 raise Refused {
  let raw = self.read_bytes(2)
  match @fixed.read_u16(raw[:], at=0, order~) {
    Some(v) => v
    None => raise OutOfBounds(offset=0, need=2, avail=raw.length())
  }
}

///|
/// Read an unsigned 32-bit integer across chunks.
pub fn Rope::read_u32(
  self : Rope,
  order~ : Order = Big,
) -> UInt32 raise Refused {
  let raw = self.read_bytes(4)
  match @fixed.read_u32(raw[:], at=0, order~) {
    Some(v) => v
    None => raise OutOfBounds(offset=0, need=4, avail=raw.length())
  }
}

///|
/// Read a signed 32-bit integer across chunks.
pub fn Rope::read_i32(self : Rope, order~ : Order = Big) -> Int32 raise Refused {
  self.read_u32(order~).reinterpret_as_int()
}

///|
/// Read an unsigned 64-bit integer across chunks.
pub fn Rope::read_u64(
  self : Rope,
  order~ : Order = Big,
) -> UInt64 raise Refused {
  let raw = self.read_bytes(8)
  match @fixed.read_u64(raw[:], at=0, order~) {
    Some(v) => v
    None => raise OutOfBounds(offset=0, need=8, avail=raw.length())
  }
}

///|
/// Read a signed 64-bit integer across chunks.
pub fn Rope::read_i64(self : Rope, order~ : Order = Big) -> Int64 raise Refused {
  self.read_u64(order~).reinterpret_as_int64()
}

///|
/// Read an unsigned LEB128 varint across chunk boundaries.
pub fn Rope::read_leb128(self : Rope) -> UInt64 raise Refused {
  let mut out = 0UL
  let mut shift = 0
  let mut used = 0
  for ;; {
    if used >= 10 {
      raise Overflow("LEB128 exceeded 10 bytes")
    }
    let b = self.read_u8()
    used = used + 1
    out = out | ((b & 0x7f).to_uint64() << shift)
    if (b & 0x80) == 0 {
      break
    }
    shift = shift + 7
  }
  out
}

///|
/// Read an RFC 9000 §16 QUIC varint across chunk boundaries.
pub fn Rope::read_quic(self : Rope) -> UInt64 raise Refused {
  let first = self.read_u8()
  let len = 1 << (first >> 6)
  let mut v = (first & 0x3f).to_uint64()
  for _i = 1; _i < len; _i = _i + 1 {
    v = (v << 8) | self.read_u8().to_uint64()
  }
  v
}
