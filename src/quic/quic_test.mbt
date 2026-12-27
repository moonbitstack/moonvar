///|
test "quic decode_strict and is_canonical" {
  assert_true(@quic.is_canonical(37UL, 1))
  assert_false(@quic.is_canonical(37UL, 2))

  // RFC 9000 A.1 canonical 2-byte 37 is non-minimal: 0x40 0x25
  let overlong = try {
    let _ = @quic.decode_strict(b"\x40\x25"[:])
    false
  } catch {
    @quic.Refused::Overlong(len~, val~) => len == 2 && val == 37UL
    _ => false
  }
  assert_true(overlong)

  // Permissive mode accepts non-minimal encoding
  let (v, used) = @quic.decode_strict(b"\x40\x25"[:], canonical=false)
  assert_eq(v, 37UL)
  assert_eq(used, 2)

  // Truncated input
  let trunc = try {
    let _ = @quic.decode_strict(b"\x40"[:])
    false
  } catch {
    @quic.Refused::Truncated(need~, avail~) => need == 2 && avail == 1
    _ => false
  }
  assert_true(trunc)
}
