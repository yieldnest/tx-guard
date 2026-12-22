use risc0_zkvm::{default_executor, default_prover, ExecutorEnv, ProverOpts};
use std::env;

include!(concat!(env!("OUT_DIR"), "/methods.rs"));

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().skip(1).collect();
    let image_id = risc0_zkvm::sha::Digest::from(QUIET_ID);
    println!("imageId=0x{}", hex::encode(image_id.as_bytes()));
    if args.is_empty() {
        return Ok(());
    }
    if args.len() != 6 || !matches!(args[0].as_str(), "execute" | "local" | "prove") {
        return Err("usage: execute|local|prove CHAIN_ID VAULT MODEL QUIET_SINCE AS_OF".into());
    }
    let mut observation = [0u8; 88];
    observation[24..32].copy_from_slice(&args[1].parse::<u64>()?.to_be_bytes());
    for (value, offset) in [(&args[2], 32), (&args[3], 52)] {
        hex::decode_to_slice(
            value.trim_start_matches("0x"),
            &mut observation[offset..offset + 20],
        )?;
    }
    observation[72..80].copy_from_slice(&args[4].parse::<u64>()?.to_be_bytes());
    observation[80..88].copy_from_slice(&args[5].parse::<u64>()?.to_be_bytes());

    let env = ExecutorEnv::builder().write_slice(&observation).build()?;
    if args[0] == "execute" {
        let session = default_executor().execute(env, QUIET_ELF)?;
        println!("journal=0x{}", hex::encode(session.journal.bytes));
    } else {
        let opts = if args[0] == "local" {
            ProverOpts::composite()
        } else {
            ProverOpts::groth16()
        };
        let receipt = default_prover()
            .prove_with_opts(env, QUIET_ELF, &opts)?
            .receipt;
        receipt.verify(image_id)?;
        if args[0] == "local" {
            println!(
                "Verified composite receipt for journal=0x{}",
                hex::encode(receipt.journal.bytes)
            );
            return Ok(());
        }
        let proof = receipt.inner.groth16()?;
        // RISC Zero verifier router selector followed by the Groth16 seal.
        let seal = [&proof.verifier_parameters.as_bytes()[..4], &proof.seal].concat();
        println!("journal=0x{}", hex::encode(receipt.journal.bytes));
        println!("asOf={} seal=0x{}", args[5], hex::encode(seal));
    }
    Ok(())
}
