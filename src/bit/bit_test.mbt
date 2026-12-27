///|
test "bit reader and writer roundtrip mixed widths in MSB and LSB orders" {
  let fields : Array[(UInt64, Int32)] = [
    (1UL, 1),
    (5UL, 3),
    (0xabUL, 8),
    (0x123UL, 9),
    (0xdead_beefUL, 32),
    (0x12_3456_789a_bcdeUL, 56),
    (0xfeed_face_cafe_babeUL, 64),
    (0UL, 1),
    (0x3fUL, 6),
  ]
  for order in [@bit.BitOrder::Msb, @bit.BitOrder::Lsb] {
    let w = @bit.BitWriter::of(order~)
    for pair in fields {
      w.write_bits(pair.0, pair.1)
    }
    let data = w.to_bytes()
    let r = @bit.BitReader::of(data[:], order~)
    for pair in fields {
      let got = r.read_bits(pair.1)
      assert_eq(got, pair.0)
    }
  }
}

///|
test "bit peek, skip, align, and bool semantics" {
  let w = @bit.BitWriter::of(order=@bit.BitOrder::Msb)
  w.write_bool(true)
  w.write_bool(false)
  w.write_bits(0b10110UL, 5)
  w.align()
  w.write_bits(0xc3UL, 8)
  let bytes = w.to_bytes()
  assert_eq(bytes.length(), 2)

  let r = @bit.BitReader::of(bytes[:], order=@bit.BitOrder::Msb)
  assert_eq(r.peek_bits(2), 0b10UL)
  assert_eq(r.pos_bits(), 0)
  assert_true(r.read_bool())
  assert_false(r.read_bool())
  assert_eq(r.read_bits(5), 0b10110UL)
  r.align()
  assert_eq(r.pos_bits(), 8)
  assert_eq(r.read_bits(8), 0xc3UL)
  assert_true(r.is_empty())
}

///|
test "H.264 Exp-Golomb ue(v) and se(v) vectors and roundtrip" {
  let w = @bit.BitWriter::of(order=@bit.BitOrder::Msb)
  let ues : Array[UInt64] = [0UL, 1UL, 2UL, 3UL, 4UL, 7UL, 8UL, 15UL, 1024UL]
  for v in ues {
    w.write_ue(v)
  }
  let ses : Array[Int64] = [0L, 1L, -1L, 2L, -2L, 3L, -3L, 100L, -100L]
  for v in ses {
    w.write_se(v)
  }
  let r = @bit.BitReader::of(w.to_bytes()[:], order=@bit.BitOrder::Msb)
  for v in ues {
    assert_eq(r.read_ue(), v)
  }
  for v in ses {
    assert_eq(r.read_se(), v)
  }

  // Known H.264 ue(v) bit patterns: 0->1, 1->010, 2->011, 3->00100
  // Concatenated: 1010_0110 0100_0000 = 0xa6 0x40
  let raw = @bit.BitReader::of(b"\xa6\x40"[:], order=@bit.BitOrder::Msb)
  assert_eq(raw.read_ue(), 0UL)
  assert_eq(raw.read_ue(), 1UL)
  assert_eq(raw.read_ue(), 2UL)
  assert_eq(raw.read_ue(), 3UL)
}
