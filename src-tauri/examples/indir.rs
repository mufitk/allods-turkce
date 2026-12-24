//! Kaynak metinleri indirir: `cargo run --example indir -- KLASOR`
use std::{env, path::Path};
use tr_dil_yamasi_lib::sources::{update, Web};

fn main() {
    let dir = env::args().nth(1).expect("klasör ver");
    println!("{:?}", update(Path::new(&dir), &Web::default(), "elle").unwrap());
}
