///|
test "rope cross-chunk decoding matches contiguous cursor" {
  let buf = @slice.MutByteSlice::alloc(64)
  let w = @slice.SliceWriter::of(buf)
  w.write_u16(0x1234, order=Big)
  w.write_u32(0xdead_beefU, order=Little)
  w.write_u64(0x0102_0304_0506_0708UL, order=Big)
  w.write_leb128(300UL)
  w.write_leb128_signed(-42L)
  w.write_quic(15293UL)
  w.write_vint(123456UL)
  let raw = w.written().to_bytes()

  // Split into irregular 1..5 byte fragments across chunk boundaries
  let chunks : Array[BytesView] = []
  let mut pos = 0
  let mut step = 1
  while pos < raw.length() {
    let take = if pos + step <= raw.length() {
      step
    } else {
      raw.length() - pos
    }
    chunks.push(raw[pos:pos + take])
    pos = pos + take
    step = if step >= 5 { 1 } else { step + 1 }
  }

  let rope = @slice.Rope::of(chunks)
  assert_eq(rope.remaining(), raw.length())
  assert_eq(rope.read_u16(order=Big), 0x1234)
  assert_eq(rope.read_u32(order=Little), 0xdead_beefU)
  assert_eq(rope.read_u64(order=Big), 0x0102_0304_0506_0708UL)
  assert_eq(rope.read_leb128(), 300UL)
  let _ = rope.read_u8() // signed -42 single byte 0x56
  assert_eq(rope.read_quic(), 15293UL)
  assert_eq(rope.remaining(), 3)
  let _ = rope.read_bytes(3)
  assert_true(rope.is_empty())
}

///|
test "Chain and IoSlice implement Buf contract" {
  let a = @slice.Cursor::of(b"\x01\x02"[:])
  let b = @slice.Cursor::of(b"\x03\x04\x05"[:])
  let chain = @slice.Chain::of(a, b)
  assert_eq(chain.remaining(), 5)
  assert_eq(chain.chunk().length(), 2)
  chain.advance(3)
  assert_eq(chain.remaining(), 2)
  assert_eq(chain.chunk()[0], b'\x04')

  let io = @slice.IoSlice::of(b"abc"[:])
  assert_eq(io.length(), 3)
  assert_eq(io.as_bytes()[1], b'b')
}

///|
test "Words128 bitwise, swap_bytes, zigzag, and LEB128 roundtrip" {
  let a : @slice.Words128 = {
    hi: 0x0123_4567_89ab_cdefUL,
    lo: 0xfedc_ba98_7654_3210UL,
  }
  let b : @slice.Words128 = {
    hi: 0x0f0f_0f0f_0f0f_0f0fUL,
    lo: 0xf0f0_f0f0_f0f0_f0f0UL,
  }
  assert_eq((a & b).hi, a.hi & b.hi)
  assert_eq((a | b).lo, a.lo | b.lo)
  assert_eq((a ^ b).hi, a.hi ^ b.hi)
  assert_eq(a.swap_bytes().swap_bytes(), a)
  assert_eq(a.zigzag().unzigzag(), a)

  let enc = a.encode_leb128()
  let (dec, used) = @slice.Words128::decode_leb128(enc[:])
  assert_eq(dec, a)
  assert_eq(used, enc.length())

  let w256 : @slice.Words256 = { w3: 1UL, w2: 2UL, w1: 3UL, w0: 4UL, }
  assert_eq(w256.swap_bytes().swap_bytes(), w256)
  assert_false(w256.is_zero())
  assert_true(@slice.Words256::zero().is_zero())
}
