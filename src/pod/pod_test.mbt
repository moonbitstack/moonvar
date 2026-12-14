///|
test "pod view/mut view casts, validates layout and projects Vec3F32" {
  let buf = FixedArray::make(24, b'\x00')
  let mut_slice = @slice.MutByteSlice::of(buf)
  let v0 : @pod.Vec3F32 = { x: 1.5, y: -2.0, z: 3.25, }
  let v1 : @pod.Vec3F32 = { x: 4.0, y: 5.5, z: -6.5, }
  (v0 as &@pod.Pod).encode_le(mut_slice, 0)
  (v1 as &@pod.Pod).encode_le(mut_slice, 1)

  let view = @pod.PodView::cast(mut_slice.to_bytes(), 12, align=4)
  assert_eq(view.length(), 2)
  assert_eq(@pod.Vec3F32::decode_le(view, 0), v0)
  assert_eq(@pod.Vec3F32::decode_le(view, 1), v1)
  assert_eq(view.elem_slice(1).length(), 12)
}

///|
test "pod rejects mis-sized buffer and out-of-bounds access" {
  let bad_len = try {
    let _ = @pod.PodView::cast(b"\x01\x02\x03", 4, align=4)
    false
  } catch {
    @slice.Refused::LengthMismatch(_) => true
    _ => false
  }
  assert_true(bad_len)

  let oob = try {
    let v = @pod.PodView::cast(b"\x01\x00\x00\x00", 4, align=4)
    let _ = v.get_i32_le(1)
    false
  } catch {
    @slice.Refused::OutOfBounds(_) => true
    _ => false
  }
  assert_true(oob)
}
