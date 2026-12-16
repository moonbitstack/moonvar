// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "bench MutByteSlice bracket read/write" (b : @bench.T) {
  let s = @slice.MutByteSlice::from_bytes(Bytes::make(64, b'\x01'))
  b.bench(fn() {
    let mut acc = 0
    for i = 0; i < 64; i = i + 1 {
      acc = acc + s[i].to_int()
    }
    b.keep(acc)
  })
}
