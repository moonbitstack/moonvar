///|
test "stream-vbyte fast path matches scalar reference across random sizes" {
  let vals : Array[UInt32] = []
  let mut x = 0x1234_5678U
  for i in 0..<257 {
    x = x * 1664525U + 1013904223U
    let mode = i % 4
    let v = match mode {
      0 => x & 0xffU
      1 => x & 0xffffU
      2 => x & 0xff_ffffU
      _ => x
    }
    vals.push(v)
  }
  let (ctrl, data) = @pack.encode_u32(vals[:])
  assert_eq(ctrl.length(), @pack.ctrl_len(vals.length()))
  assert_true(data.length() <= @pack.max_encoded_len(vals.length()))

  let fast = @pack.decode_u32(ctrl[:], data[:], vals.length())
  let ref_dec = @pack.decode_u32_scalar(ctrl[:], data[:], vals.length())
  assert_eq(fast, vals)
  assert_eq(ref_dec, vals)
}

///|
test "stream-vbyte delta roundtrip" {
  let mono : Array[UInt32] = []
  let mut cur = 100U
  for i in 0..<130 {
    cur = cur + i.reinterpret_as_uint() % 7U + 1U
    mono.push(cur)
  }
  let (ctrl, data) = @pack.encode_delta_u32(mono[:])
  let got = @pack.decode_delta_u32(ctrl[:], data[:], mono.length())
  assert_eq(got, mono)
}

///|
test "bp128 block roundtrip for all bit widths 0..=32" {
  for bw in 0..<=32 {
    let vals : Array[UInt32] = Array::make(@pack.block_size, 0U)
    let mask : UInt32 = if bw == 0 {
      0U
    } else if bw == 32 {
      0xffff_ffffU
    } else {
      (1U << bw) - 1U
    }
    let mut seed = 0x9e37_79b9U ^ bw.reinterpret_as_uint()
    for i in 0..<@pack.block_size {
      seed = seed * 1664525U + 1013904223U
      vals[i] = seed & mask
    }
    let packed = @pack.pack_block128(vals[:], bw)
    assert_eq(packed.length(), 16 * bw)
    let unpacked = @pack.unpack_block128(packed[:], bw)
    assert_eq(unpacked, vals)
  }
}

///|
test "bp128 full, delta, and FOR roundtrip with tail block" {
  let vals : Array[UInt32] = []
  for i in 0..<300 {
    vals.push(10000U + i.reinterpret_as_uint() * 3U)
  }
  let enc = @pack.encode_bp128(vals[:])
  assert_eq(@pack.decode_bp128(enc[:]), vals)

  let d_enc = @pack.encode_delta_bp128(vals[:])
  assert_eq(@pack.decode_delta_bp128(d_enc[:]), vals)

  let f_enc = @pack.encode_for_bp128(vals[:])
  assert_eq(@pack.decode_for_bp128(f_enc[:]), vals)
}
