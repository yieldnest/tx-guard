#![no_main]
use risc0_zkvm::guest::env;
risc0_zkvm::guest::entry!(main);

fn main() {
    let mut observation = [0u8; 88];
    env::read_slice(&mut observation);
    let journal = policy::evaluate(observation).expect("incomplete quiet period");
    env::commit_slice(&journal);
}

mod policy;
