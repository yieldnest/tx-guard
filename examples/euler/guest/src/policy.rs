// Solidity abi.encodePacked(uint256 chainId, address vault, address model,
// uint64 quietSince, uint64 asOf, uint256 rate). Rate is zero.
pub fn evaluate(input: [u8; 88]) -> Option<[u8; 120]> {
    let since = u64::from_be_bytes(input[72..80].try_into().unwrap());
    let as_of = u64::from_be_bytes(input[80..88].try_into().unwrap());
    if since == 0 || as_of.checked_sub(since)? < 14 * 86400 {
        return None;
    }
    let mut journal = [0; 120];
    journal[..88].copy_from_slice(&input);
    Some(journal)
}
