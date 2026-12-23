///|
test "moonvar formal laws" {
  assert_true(@laws.law_pod_elem_offset_bounds(2, 4, 8, 32))
  assert_true(@laws.law_layout_size_positive(4))
  assert_true(@laws.law_align_positive(8))
  assert_true(@laws.law_pod_index_in_range(3, 8))
  assert_true(@laws.law_slice_subrange_ordered(2, 5, 10))
  assert_true(@laws.law_varint_len_bounded(1))
  assert_true(@laws.law_varint_len_bounded(10))
}
