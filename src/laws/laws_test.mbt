///|
test "moonvar formal laws" {
  assert_true(@laws.law_pod_elem_offset_bounds(2, 4, 8, 32))
  assert_true(@laws.law_layout_size_positive(4))
  assert_true(@laws.law_align_positive(8))
  assert_true(@laws.law_pod_index_in_range(3, 8))
  assert_true(@laws.law_slice_subrange_ordered(2, 5, 10))
  assert_true(@laws.law_varint_len_bounded(1))
  assert_true(@laws.law_varint_len_bounded(10))
  assert_true(@laws.law_zigzag_bijection(-42L))
  assert_true(@laws.law_quic_tag_partition(0))
  assert_true(@laws.law_quic_tag_partition(3))
  assert_true(@laws.law_vint_ctz_length(0))
  assert_true(@laws.law_vint_ctz_length(8))
  assert_true(@laws.law_bit_cursor_advance(4, 12, 64))
  assert_true(@laws.law_bp128_block_bytes(0))
  assert_true(@laws.law_bp128_block_bytes(32))
}
