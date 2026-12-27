///|
test "vint trailing-zero roundtrip across all 1..9 byte boundaries" {
  let samples : Array[UInt64] = [
    0UL, 1UL, 127UL, 128UL, 16383UL, 16384UL, 2097151UL, 2097152UL, 0x0fff_ffffUL,
    0x1000_0000UL, 0x07_ffff_ffffUL, 0x08_0000_0000UL, 0x03ff_ffff_ffffUL, 0x0400_0000_0000UL,
    0x01_ffff_ffff_ffffUL, 0x02_0000_0000_0000UL, 0x00ff_ffff_ffff_ffffUL, 0x0100_0000_0000_0000UL,
    0xffff_ffff_ffff_ffffUL,
  ]
  for v in samples {
    let enc = @vint.encode(v)
    assert_eq(enc.length(), @vint.size(v))
    let (got, used) = @vint.decode(enc[:])
    assert_eq(got, v)
    assert_eq(used, enc.length())

    let buf : FixedArray[Byte] = FixedArray::make(16, b'\xaa')
    let n = @vint.write_slice(buf, 3, v)
    assert_eq(n, enc.length())
    let view = Bytes::makei(n, i => buf[3 + i])
    assert_eq(view, enc)
  }
}

///|
test "vint rejects truncated input" {
  let truncated = try {
    let _ = @vint.decode(b"\x02"[:])
    false
  } catch {
    @vint.Refused::Truncated(need~, avail~) => need == 2 && avail == 1
    _ => false
  }
  assert_true(truncated)

  let empty = try {
    let _ = @vint.decode(b""[:])
    false
  } catch {
    @vint.Refused::Truncated(_) => true
    _ => false
  }
  assert_true(empty)
}

///|
test "ebml vint RFC 8794 vectors and boundaries" {
  let samples : Array[UInt64] = [
    0UL, 1UL, 126UL, 127UL, 128UL, 16383UL, 16384UL, 0x1fffffUL, 0x200000UL, 0x0fff_ffffUL,
    0x00ff_ffff_ffff_ffffUL,
  ]
  for v in samples {
    let enc = @vint.encode_ebml(v)
    assert_eq(enc.length(), @vint.size_ebml(v))
    let (got, used) = @vint.decode_ebml(enc[:])
    assert_eq(got, v)
    assert_eq(used, enc.length())
  }
  // Known EBML encoding: 0x01 in 1 byte -> 0x81
  assert_eq(@vint.encode_ebml(1UL), b"\x81")
  // Leading 0x00 is invalid marker
  let bad = try {
    let _ = @vint.decode_ebml(b"\x00\x01"[:])
    false
  } catch {
    @vint.Refused::InvalidMarker(_) => true
    _ => false
  }
  assert_true(bad)
  // Overflow above 56 bits
  let ov = try {
    let _ = @vint.encode_ebml(0x0100_0000_0000_0000UL)
    false
  } catch {
    @vint.Refused::Overflow(_) => true
    _ => false
  }
  assert_true(ov)
}
