// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Forward bounded reader over an immutable `BytesView`.
///
/// Failed reads raise `Refused` before advancing the cursor so callers can inspect or
/// retry safely.
pub struct Cursor {
  priv data : BytesView
  priv mut pos : Int32
}

///|
/// Create a `Cursor` positioned at byte 0 of `data`.
pub fn Cursor::of(data : BytesView) -> Cursor {
  { data, pos: 0, }
}

///|
/// Current byte offset of the cursor.
pub fn Cursor::pos(self : Cursor) -> Int32 {
  self.pos
}

///|
/// Number of unread bytes remaining.
pub fn Cursor::remaining(self : Cursor) -> Int32 {
  self.data.length() - self.pos
}

///|
/// Whether all bytes have been read.
pub fn Cursor::is_empty(self : Cursor) -> Bool {
  self.pos >= self.data.length()
}

///|
/// Move the cursor to an absolute byte offset.
pub fn Cursor::seek(self : Cursor, pos : Int32) -> Unit raise Refused {
  if pos < 0 {
    raise NegativeLength(pos)
  }
  if pos > self.data.length() {
    raise OutOfBounds(offset=pos, need=0, avail=self.data.length())
  }
  self.pos = pos
}

///|
/// Advance the cursor by `n` bytes without allocating.
pub fn Cursor::skip(self : Cursor, n : Int32) -> Unit raise Refused {
  let _ = self.ensure(n)
  self.pos = self.pos + n
}

///|
fn Cursor::ensure(self : Cursor, need : Int32) -> Int32 raise Refused {
  if need < 0 {
    raise NegativeLength(need)
  }
  let avail = self.data.length() - self.pos
  if avail < need {
    raise OutOfBounds(offset=self.pos, need~, avail~)
  }
  self.pos
}

///|
/// Slice the next `n` bytes without copying and advance the cursor.
pub fn Cursor::read_bytes(self : Cursor, n : Int32) -> BytesView raise Refused {
  let start = self.ensure(n)
  self.pos = start + n
  self.data[start:start + n]
}

///|
/// Return the remaining unread view without advancing the cursor.
pub fn Cursor::rest(self : Cursor) -> BytesView {
  self.data[self.pos:self.data.length()]
}

///|
/// Read an unsigned 8-bit integer.
pub fn Cursor::read_u8(self : Cursor) -> Int32 raise Refused {
  let p = self.ensure(1)
  self.pos = p + 1
  self.data[p].to_int()
}

///|
/// Read a signed 8-bit integer as `Int`.
pub fn Cursor::read_i8(self : Cursor) -> Int32 raise Refused {
  let v = self.read_u8()
  if v >= 128 {
    v - 256
  } else {
    v
  }
}

///|
/// Read an unsigned 16-bit integer.
pub fn Cursor::read_u16(
  self : Cursor,
  order~ : Order = Big,
) -> Int32 raise Refused {
  let p = self.ensure(2)
  match @fixed.read_u16(self.data, at=p, order~) {
    Some(v) => {
      self.pos = p + 2
      v
    }
    None => raise OutOfBounds(offset=p, need=2, avail=self.remaining())
  }
}

///|
/// Read a signed 16-bit integer.
pub fn Cursor::read_i16(
  self : Cursor,
  order~ : Order = Big,
) -> Int32 raise Refused {
  let v = self.read_u16(order~)
  if v >= 0x8000 {
    v - 0x10000
  } else {
    v
  }
}

///|
/// Read an unsigned 24-bit integer.
pub fn Cursor::read_u24(
  self : Cursor,
  order~ : Order = Big,
) -> Int32 raise Refused {
  let p = self.ensure(3)
  let b0 = self.data[p].to_int()
  let b1 = self.data[p + 1].to_int()
  let b2 = self.data[p + 2].to_int()
  self.pos = p + 3
  match order {
    Big => (b0 << 16) | (b1 << 8) | b2
    Little => b0 | (b1 << 8) | (b2 << 16)
  }
}

///|
/// Read an unsigned 32-bit integer.
pub fn Cursor::read_u32(
  self : Cursor,
  order~ : Order = Big,
) -> UInt32 raise Refused {
  let p = self.ensure(4)
  match @fixed.read_u32(self.data, at=p, order~) {
    Some(v) => {
      self.pos = p + 4
      v
    }
    None => raise OutOfBounds(offset=p, need=4, avail=self.remaining())
  }
}

///|
/// Read a signed 32-bit integer.
pub fn Cursor::read_i32(
  self : Cursor,
  order~ : Order = Big,
) -> Int32 raise Refused {
  self.read_u32(order~).reinterpret_as_int()
}

///|
/// Read an unsigned 64-bit integer.
pub fn Cursor::read_u64(
  self : Cursor,
  order~ : Order = Big,
) -> UInt64 raise Refused {
  let p = self.ensure(8)
  match @fixed.read_u64(self.data, at=p, order~) {
    Some(v) => {
      self.pos = p + 8
      v
    }
    None => raise OutOfBounds(offset=p, need=8, avail=self.remaining())
  }
}

///|
/// Read a signed 64-bit integer.
pub fn Cursor::read_i64(
  self : Cursor,
  order~ : Order = Big,
) -> Int64 raise Refused {
  self.read_u64(order~).reinterpret_as_int64()
}

///|
/// Read an IEEE 754 32-bit float.
pub fn Cursor::read_f32(
  self : Cursor,
  order~ : Order = Big,
) -> Float raise Refused {
  Float::reinterpret_from_uint(self.read_u32(order~))
}

///|
/// Read an IEEE 754 64-bit double.
pub fn Cursor::read_f64(
  self : Cursor,
  order~ : Order = Big,
) -> Double raise Refused {
  self.read_u64(order~).reinterpret_as_double()
}

///|
/// Read a 128-bit integer (`Words128`).
pub fn Cursor::read_u128(
  self : Cursor,
  order~ : Order = Big,
) -> Words128 raise Refused {
  let p = self.ensure(16)
  let out = Words128::decode(self.data, at=p, order~)
  self.pos = p + 16
  out
}

///|
/// Read a 256-bit integer (`Words256`).
pub fn Cursor::read_u256(
  self : Cursor,
  order~ : Order = Big,
) -> Words256 raise Refused {
  let p = self.ensure(32)
  let out = Words256::decode(self.data, at=p, order~)
  self.pos = p + 32
  out
}

///|
/// Forward bounded writer into a caller-owned `MutByteSlice`.
pub struct SliceWriter {
  priv slice : MutByteSlice
  priv mut pos : Int32
}

///|
/// Create a `SliceWriter` positioned at byte 0 of `slice`.
pub fn SliceWriter::of(slice : MutByteSlice) -> SliceWriter {
  { slice, pos: 0, }
}

///|
/// Current write offset in bytes.
pub fn SliceWriter::pos(self : SliceWriter) -> Int32 {
  self.pos
}

///|
/// Writable capacity remaining in bytes.
pub fn SliceWriter::remaining(self : SliceWriter) -> Int32 {
  self.slice.length() - self.pos
}

///|
/// Return the written prefix `[0, pos)` as a `MutByteSlice`.
pub fn SliceWriter::written(self : SliceWriter) -> MutByteSlice {
  { buf: self.slice.buf, offset: self.slice.offset, len: self.pos, }
}

///|
/// Move the write position to `pos`.
pub fn SliceWriter::seek(self : SliceWriter, pos : Int32) -> Unit raise Refused {
  if pos < 0 {
    raise NegativeLength(pos)
  }
  if pos > self.slice.length() {
    raise OutOfBounds(offset=pos, need=0, avail=self.slice.length())
  }
  self.pos = pos
}

///|
/// Write `src` bytes sequentially into the backing slice.
pub fn SliceWriter::write_bytes(
  self : SliceWriter,
  src : BytesView,
) -> Unit raise Refused {
  self.slice.copy_from(src, at=self.pos)
  self.pos = self.pos + src.length()
}

///|
/// Write `src` slice sequentially into the backing slice.
pub fn SliceWriter::write_slice(
  self : SliceWriter,
  src : MutByteSlice,
) -> Unit raise Refused {
  self.slice.copy_from_slice(src, at=self.pos)
  self.pos = self.pos + src.length()
}

///|
/// Write an unsigned 8-bit integer.
pub fn SliceWriter::write_u8(
  self : SliceWriter,
  v : Int32,
) -> Unit raise Refused {
  self.slice.put_u8(self.pos, v)
  self.pos = self.pos + 1
}

///|
/// Write a signed 8-bit integer.
pub fn SliceWriter::write_i8(
  self : SliceWriter,
  v : Int32,
) -> Unit raise Refused {
  self.slice.put_i8(self.pos, v)
  self.pos = self.pos + 1
}

///|
/// Write an unsigned 16-bit integer.
pub fn SliceWriter::write_u16(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u16(self.pos, v, order~)
  self.pos = self.pos + 2
}

///|
/// Write a signed 16-bit integer.
pub fn SliceWriter::write_i16(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_i16(self.pos, v, order~)
  self.pos = self.pos + 2
}

///|
/// Write an unsigned 24-bit integer.
pub fn SliceWriter::write_u24(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u24(self.pos, v, order~)
  self.pos = self.pos + 3
}

///|
/// Write an unsigned 32-bit integer.
pub fn SliceWriter::write_u32(
  self : SliceWriter,
  v : UInt32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u32(self.pos, v, order~)
  self.pos = self.pos + 4
}

///|
/// Write a signed 32-bit integer.
pub fn SliceWriter::write_i32(
  self : SliceWriter,
  v : Int32,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_i32(self.pos, v, order~)
  self.pos = self.pos + 4
}

///|
/// Write an unsigned 64-bit integer.
pub fn SliceWriter::write_u64(
  self : SliceWriter,
  v : UInt64,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u64(self.pos, v, order~)
  self.pos = self.pos + 8
}

///|
/// Write a signed 64-bit integer.
pub fn SliceWriter::write_i64(
  self : SliceWriter,
  v : Int64,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_i64(self.pos, v, order~)
  self.pos = self.pos + 8
}

///|
/// Write an IEEE 754 32-bit float.
pub fn SliceWriter::write_f32(
  self : SliceWriter,
  v : Float,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_f32(self.pos, v, order~)
  self.pos = self.pos + 4
}

///|
/// Write an IEEE 754 64-bit double.
pub fn SliceWriter::write_f64(
  self : SliceWriter,
  v : Double,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_f64(self.pos, v, order~)
  self.pos = self.pos + 8
}

///|
/// Write a 128-bit integer (`Words128`).
pub fn SliceWriter::write_u128(
  self : SliceWriter,
  v : Words128,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u128(self.pos, v, order~)
  self.pos = self.pos + 16
}

///|
/// Write a 256-bit integer (`Words256`).
pub fn SliceWriter::write_u256(
  self : SliceWriter,
  v : Words256,
  order~ : Order = Big,
) -> Unit raise Refused {
  self.slice.put_u256(self.pos, v, order~)
  self.pos = self.pos + 32
}
