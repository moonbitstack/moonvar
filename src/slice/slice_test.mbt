// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "MutByteSlice sub and overlap-safe memmove" {
  let backing = @slice.MutByteSlice::from_bytes(b"abcdefgh")
  // Shift right with overlap (dst_base > src_base): must preserve overwritten prefix.
  let left = backing.sub(0, end=5)
  backing.copy_from_slice(left, at=2)
  assert_eq(backing.to_bytes(), b"ababcdeh")

  // Shift left with overlap (dst_base < src_base).
  let tail = backing.sub(2, end=8)
  backing.copy_from_slice(tail, at=0)
  assert_eq(backing.to_bytes(), b"abcdeheh")

  // Mutating through sub-slice updates backing storage in place.
  let mid = backing.sub(1, end=4)
  mid.fill(b'X')
  assert_eq(backing.to_bytes(), b"aXXXeheh")
  assert_eq(mid.get(0), b'X')
  mid.set(1, b'Y')
  assert_eq(backing.get(2), b'Y')
}

///|
test "MutByteSlice bounds errors" {
  let s = @slice.MutByteSlice::alloc(4)
  try {
    let _ = s.get(-1)
    fail("expected NegativeLength")
  } catch {
    @slice.NegativeLength(-1) => ()
    e => fail("unexpected error: \{e}")
  }
  try {
    let _ = s.get(4)
    fail("expected OutOfBounds")
  } catch {
    @slice.OutOfBounds(offset=4, need=1, avail=0) => ()
    e => fail("unexpected error: \{e}")
  }
  try {
    let _ = s.get_u32(1)
    fail("expected OutOfBounds")
  } catch {
    @slice.OutOfBounds(offset=1, need=4, avail=3) => ()
    e => fail("unexpected error: \{e}")
  }
  try {
    let _ = s.sub(2, end=5)
    fail("expected InvalidRange")
  } catch {
    @slice.InvalidRange(start=2, end=5, len=4) => ()
    e => fail("unexpected error: \{e}")
  }
  try {
    let _ = @slice.MutByteSlice::alloc(-2)
    fail("expected NegativeLength")
  } catch {
    @slice.NegativeLength(-2) => ()
    e => fail("unexpected error: \{e}")
  }
}

///|
test "fixed widths and 128/256-bit words round-trip both endians" {
  let buf = @slice.MutByteSlice::alloc(128)
  let w = @slice.SliceWriter::of(buf)
  w.write_u8(0xfe)
  w.write_i8(-42)
  w.write_u16(0x1234, order=Big)
  w.write_i16(-12345, order=Little)
  w.write_u24(0xabcdef, order=Big)
  w.write_u32(0x12345678U, order=Little)
  w.write_i32(-987654321, order=Big)
  w.write_u64(0x0102030405060708UL, order=Little)
  w.write_i64(-123456789012345L, order=Big)
  w.write_f32(3.5F, order=Little)
  w.write_f64(-125.25, order=Big)
  let w128 : @slice.Words128 = {
    hi: 0x0123456789abcdefUL,
    lo: 0xfedcba9876543210UL,
  }
  let w256 : @slice.Words256 = {
    w3: 0x1111222233334444UL,
    w2: 0x5555666677778888UL,
    w1: 0x9999aaaabbbbccccUL,
    w0: 0xddddeeeeffff0001UL,
  }
  w.write_u128(w128, order=Little)
  w.write_u256(w256, order=Big)
  w.write_bytes(b"end"[:])

  let cur = @slice.Cursor::of(w.written().to_bytes()[:])
  assert_eq(cur.read_u8(), 0xfe)
  assert_eq(cur.read_i8(), -42)
  assert_eq(cur.read_u16(order=Big), 0x1234)
  assert_eq(cur.read_i16(order=Little), -12345)
  assert_eq(cur.read_u24(order=Big), 0xabcdef)
  assert_eq(cur.read_u32(order=Little), 0x12345678U)
  assert_eq(cur.read_i32(order=Big), -987654321)
  assert_eq(cur.read_u64(order=Little), 0x0102030405060708UL)
  assert_eq(cur.read_i64(order=Big), -123456789012345L)
  assert_eq(cur.read_f32(order=Little), 3.5F)
  assert_eq(cur.read_f64(order=Big), -125.25)
  assert_eq(cur.read_u128(order=Little), w128)
  assert_eq(cur.read_u256(order=Big), w256)
  assert_eq(cur.read_bytes(3), b"end"[:])
  assert_true(cur.is_empty())

  // Cursor failure does not advance position.
  cur.seek(cur.pos() - 2)
  assert_eq(cur.remaining(), 2)
  try {
    let _ = cur.read_u32()
    fail("expected OutOfBounds")
  } catch {
    @slice.OutOfBounds(_) => ()
    e => fail("unexpected error: \{e}")
  }
  assert_eq(cur.remaining(), 2)
}

///|
test "SegmentedSource cross-boundary reads and EOF handling" {
  let src = @slice.SegmentedSource::of([
    b"hel"[:],
    b""[:],
    b"lo "[:],
    b"moon"[:],
    b"var"[:],
  ])
  let s : &@slice.ByteSource = src
  assert_eq(s.length(), 13L)
  assert_eq(@slice.read_bytes_at(s, 0L, 13), b"hello moonvar")
  assert_eq(@slice.read_bytes_at(s, 2L, 7), b"llo moo")
  try {
    let _ = @slice.read_bytes_at(s, 10L, 4)
    fail("expected Truncated")
  } catch {
    @slice.Truncated(offset=13L, need=4, avail=3) => ()
    e => fail("unexpected error: \{e}")
  }

  let dst = @slice.MutByteSlice::alloc(5)
  assert_eq(s.read_at(13L, dst), 0)
  try {
    let _ = s.read_at(-1L, dst)
    fail("expected OutOfBounds")
  } catch {
    @slice.OutOfBounds(_) => ()
    e => fail("unexpected error: \{e}")
  }

  let single : &@slice.ByteSource = @slice.BytesSource::of(b"0123456789"[:])
  assert_eq(@slice.read_bytes_at(single, 4L, 4), b"4567")
}

///|
test "Words128 and Words256 direct encode decode and error bounds" {
  let w128 : @slice.Words128 = { hi: 0x0a0bUL, lo: 0x0c0dUL, }
  let raw128 = w128.encode(order=Little)
  assert_eq(@slice.Words128::decode(raw128[:], order=Little), w128)
  try {
    let _ = @slice.Words128::decode(b"\x01\x02"[:])
    fail("expected OutOfBounds")
  } catch {
    @slice.OutOfBounds(offset=0, need=16, avail=2) => ()
    e => fail("unexpected error: \{e}")
  }

  let w256 : @slice.Words256 = { w3: 1UL, w2: 2UL, w1: 3UL, w0: 4UL, }
  let raw256 = w256.encode(order=Big)
  assert_eq(@slice.Words256::decode(raw256[:], order=Big), w256)
  try {
    let _ = @slice.Words256::decode(raw256[:], at=1)
    fail("expected OutOfBounds")
  } catch {
    @slice.OutOfBounds(offset=1, need=32, avail=31) => ()
    e => fail("unexpected error: \{e}")
  }
}

///|
/// A positive short read is progress, not EOF.
priv struct OneByteSource {
  inner : &@slice.ByteSource
}

///|
impl @slice.ByteSource for OneByteSource with fn length(self) {
  self.inner.length()
}

///|
impl @slice.ByteSource for OneByteSource with fn read_at(self, offset, dst) {
  self.inner.read_at(offset, dst.sub(0, end=dst.length().min(1)))
}

///|
test "read_exact_at advances the source and destination across short reads" {
  let src : OneByteSource = { inner: @slice.BytesSource::of(b"abc"[:]), }
  assert_eq(@slice.read_bytes_at(src, 1L, 2), b"bc")
  try {
    ignore(@slice.read_bytes_at(src, 1L, 3))
    fail("expected Truncated")
  } catch {
    @slice.Truncated(offset=3L, need=3, avail=2) => ()
    e => raise e
  }
}
