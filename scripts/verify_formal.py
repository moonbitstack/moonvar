"""Z3 formal proofs for moonvar slice safety, memmove overlap, and multi-word bijections."""

from z3 import (
    And,
    BitVec,
    Extract,
    ForAll,
    If,
    Int,
    Or,
    Solver,
    Concat,
    unsat,
)


def prove(name, claim):
    s = Solver()
    s.add(Not_claim := (claim == False))
    r = s.check()
    if r != unsat:
        raise AssertionError(f"FAILED proof {name}: counterexample {s.model()}")
    print(f"PROVED: {name}")


def prove_formula(name, negated_goal):
    s = Solver()
    s.add(negated_goal)
    r = s.check()
    if r != unsat:
        raise AssertionError(f"FAILED proof {name}: counterexample {s.model()}")
    print(f"PROVED: {name}")


def main():
    # 1. check_window bounds invariant:
    # Given sub-slice invariant 0 <= sub_off <= sub_off + sub_len <= cap:
    # if at >= 0, need >= 0, sub_len - at >= need, then every accessed byte i in [0, need)
    # satisfies 0 <= (sub_off + at) + i < cap.
    cap, sub_off, sub_len, at, need, i = (
        Int("cap"),
        Int("sub_off"),
        Int("sub_len"),
        Int("at"),
        Int("need"),
        Int("i"),
    )
    sub_inv = And(sub_off >= 0, sub_len >= 0, sub_off + sub_len <= cap)
    guard = And(at >= 0, need >= 0, sub_len - at >= need)
    access_range = And(i >= 0, i < need)
    in_backing = And(sub_off + at + i >= 0, sub_off + at + i < cap)
    # Negate implication (sub_inv & guard & access_range) => in_backing
    prove_formula(
        "MutByteSlice::check_window backing-array bounds safety",
        And(sub_inv, guard, access_range, in_backing == False),
    )

    # 2. Overlap-safe memmove copy-order theorem (for arbitrary s, d, k, i, j):
    # Suppose step t copies element at order[t].
    # Forward (d <= s): index i copies at step t = i; target write index is d + i.
    # It overwrites source index s + j iff d + i == s + j, i.e., j - i == d - s <= 0, so j <= i.
    # Hence j is already copied (or equal to i) before step i overwrites s + j!
    s_base, d_base, k, idx_i, idx_j = (
        Int("s_base"),
        Int("d_base"),
        Int("k"),
        Int("idx_i"),
        Int("idx_j"),
    )
    fwd_pre = And(k > 0, d_base <= s_base, 0 <= idx_i, idx_i < k, 0 <= idx_j, idx_j < k)
    fwd_overwrite = (d_base + idx_i == s_base + idx_j)
    # Conflict if step idx_i overwrites s_base + idx_j STRICTLY BEFORE idx_j is read (idx_i < idx_j)
    prove_formula(
        "MutByteSlice::copy_from_slice forward memmove never clobbers unread source",
        And(fwd_pre, fwd_overwrite, idx_i < idx_j),
    )

    # Backward (d > s): copies from k - 1 down to 0, so idx_j is read BEFORE idx_i iff idx_j > idx_i.
    # Conflict if step idx_i overwrites s_base + idx_j while idx_j has NOT been copied yet (idx_j < idx_i).
    bwd_pre = And(k > 0, d_base > s_base, 0 <= idx_i, idx_i < k, 0 <= idx_j, idx_j < k)
    bwd_overwrite = (d_base + idx_i == s_base + idx_j)
    prove_formula(
        "MutByteSlice::copy_from_slice backward memmove never clobbers unread source",
        And(bwd_pre, bwd_overwrite, idx_j < idx_i),
    )

    # 3. Words128 Big/Little encode-decode bijection over 16 byte bitvectors
    hi = BitVec("hi", 64)
    lo = BitVec("lo", 64)

    def bytes_u64_big(x):
        return [Extract(63 - 8 * b, 56 - 8 * b, x) for b in range(8)]

    def bytes_u64_little(x):
        return [Extract(8 * b + 7, 8 * b, x) for b in range(8)]

    def from_bytes_big(bs):
        return Concat(*bs)

    def from_bytes_little(bs):
        return Concat(*reversed(bs))

    enc128_big = bytes_u64_big(hi) + bytes_u64_big(lo)
    dec128_big_hi = from_bytes_big(enc128_big[:8])
    dec128_big_lo = from_bytes_big(enc128_big[8:])
    prove_formula(
        "Words128 Big-endian encode/decode bijection",
        Or(dec128_big_hi != hi, dec128_big_lo != lo),
    )

    enc128_lit = bytes_u64_little(lo) + bytes_u64_little(hi)
    dec128_lit_lo = from_bytes_little(enc128_lit[:8])
    dec128_lit_hi = from_bytes_little(enc128_lit[8:])
    prove_formula(
        "Words128 Little-endian encode/decode bijection",
        Or(dec128_lit_hi != hi, dec128_lit_lo != lo),
    )

    # 4. SegmentedSource binary search invariant (for arbitrary 4-segment boundary array)
    l0, l1, l2, l3, off = Int("l0"), Int("l1"), Int("l2"), Int("l3"), Int("off")
    lens_ok = And(l0 >= 0, l1 >= 0, l2 >= 0, l3 >= 0)
    e0, e1, e2, e3 = l0, l0 + l1, l0 + l1 + l2, l0 + l1 + l2 + l3
    ends = [e0, e1, e2, e3]
    # Simulate binary search loop of length 4: max 2 iterations for N=4
    lo_b, hi_b = 0, 3
    # exact unrolling using Z3 If:
    def bsearch_step(l_var, h_var):
        mid = (l_var + h_var) / 2
        val = (
            If(mid == 0, e0, If(mid == 1, e1, If(mid == 2, e2, e3)))
        )
        return If(l_var < h_var, If(val <= off, mid + 1, l_var), l_var), If(
            l_var < h_var, If(val <= off, h_var, mid), h_var
        )

    l_1, h_1 = bsearch_step(Int("zero") * 0, Int("three") * 0 + 3)
    # Simpler concrete symbolic indices:
    lA, hA = 0, 3
    m1 = (lA + hA) // 2  # 1
    lA1 = If(e1 <= off, 2, 0)
    hA1 = If(e1 <= off, 3, 1)
    # Step 2:
    val2 = If(lA1 == 2, e2, e0)  # mid of (2,3)=2; mid of (0,1)=0
    lA2 = If(lA1 < hA1, If(val2 <= off, If(lA1 == 2, 3, 1), lA1), lA1)
    hA2 = If(lA1 < hA1, If(val2 <= off, hA1, If(lA1 == 2, 2, 0)), hA1)
    end_res = If(lA2 == 0, e0, If(lA2 == 1, e1, If(lA2 == 2, e2, e3)))
    prev_end_ok = If(
        lA2 == 0,
        True,
        If(lA2 == 1, e0 <= off, If(lA2 == 2, e1 <= off, e2 <= off)),
    )
    prove_formula(
        "SegmentedSource::find_segment locates unique enclosing interval",
        And(
            lens_ok,
            off >= 0,
            off < e3,
            Or(end_res <= off, prev_end_ok == False),
        ),
    )


if __name__ == "__main__":
    main()
