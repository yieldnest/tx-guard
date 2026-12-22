#[path = "../guest/src/policy.rs"]
mod policy;

use policy::evaluate;

#[test]
fn threshold_and_encoding() {
    let mut input = [0u8; 88];
    input[31] = 1;
    input[32..52].fill(0x11);
    input[52..72].fill(0x22);
    input[72..80].copy_from_slice(&100u64.to_be_bytes());
    for end in [0u64, 99, 1209699, 1209700, 1209701] {
        input[80..].copy_from_slice(&end.to_be_bytes());
        assert_eq!(evaluate(input).is_some(), end >= 1209700);
    }
    let journal = evaluate(input).unwrap();
    assert_eq!(&journal[..88], input);
    assert_eq!(&journal[88..], [0; 32]);
    input[72..80].fill(0);
    assert!(evaluate(input).is_none());
}
