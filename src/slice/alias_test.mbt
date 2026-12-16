// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "MutByteSlice bracket indexing and zero-copy slicing" {
  let s = @slice.MutByteSlice::from_bytes(b"ABCD")
  assert_eq(s[0], b'A')
  assert_eq(s[3], b'D')
  s[1] = b'Z'
  assert_eq(s[1], b'Z')
  let sub = s[1:3]
  assert_eq(sub.length(), 2)
  assert_eq(sub[0], b'Z')
  sub[0] = b'X'
  assert_eq(s[1], b'X')
  assert_eq(s.to_bytes(), b"AXCD")
}
