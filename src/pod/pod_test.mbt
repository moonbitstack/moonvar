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

///|
test "pod endian-parameterized and big-endian accessors + ByteSource int readers" {
  let buf = FixedArray::make(16, b'\x00')
  let mv = @pod.PodMutView::cast(@slice.MutByteSlice::of(buf), 16, align=4)
  mv.set_u16_be(0, 0x1234, field_off=0)
  mv.set_i32_be(0, -0x01020304, field_off=2)
  mv.set_u32_be(0, 0x89ABCDEFU, field_off=6)
  mv.set_u64_be(0, 0x0123456789ABCDEFUL, field_off=8)

  let v = mv.as_view()
  assert_eq(v.get_u16_be(0, field_off=0), 0x1234)
  assert_eq(v.get_u16(0, field_off=0, order=@fixed.Order::Big), 0x1234)
  assert_eq(v.get_i32_be(0, field_off=2), -0x01020304)
  assert_eq(v.get_u64_be(0, field_off=8), 0x0123456789ABCDEFUL)

  let raw = v.elem_slice(0)
  let src = @slice.BytesSource::of(raw)
  assert_eq(@slice.read_u16_at(src, 0L, order=@fixed.Order::Big), 0x1234)
  assert_eq(@slice.read_i32_at(src, 2L, order=@fixed.Order::Big), -0x01020304)
  assert_eq(
    @slice.read_u64_at(src, 8L, order=@fixed.Order::Big),
    0x0123456789ABCDEFUL,
  )
}

///|
test "PodSlice and PodMutSlice typed projection and big-endian Vec3F32" {
  let buf = FixedArray::make(24, b'\x00')
  let mv = @pod.PodMutView::cast(@slice.MutByteSlice::of(buf), 12, align=4)
  let ms : @pod.PodMutSlice[@pod.Vec3F32] = @pod.PodMutSlice::of(
    mv,
    (v, s, i) => (v as &@pod.Pod).encode_be(s, i),
    (view, i) => @pod.Vec3F32::decode_be(view, i),
  )
  let p0 : @pod.Vec3F32 = { x: 1.0, y: 2.0, z: 3.0, }
  let p1 : @pod.Vec3F32 = { x: -4.5, y: 5.25, z: 6.75, }
  ms[0] = p0
  ms[1] = p1
  assert_eq(ms.length(), 2)
  assert_eq(ms[0], p0)
  assert_eq(ms[1], p1)

  let ro = ms.as_slice()
  let collected : Array[@pod.Vec3F32] = []
  for item in ro.iter() {
    collected.push(item)
  }
  assert_eq(collected, [p0, p1])
}
