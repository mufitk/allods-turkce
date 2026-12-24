pub mod backup;
pub mod config;
pub mod flow;
pub mod game;
pub mod guncelle;
pub mod haber;
pub mod pak;
mod sayi;
pub mod sources;
pub mod translate;
mod uygulama;
pub mod watch;

/// Topluluk çevirisi: `mufitk/allods-turkce` deposundan. Oyunun özgün metnini değil parmak izini taşır.
pub const TOPLULUK: &str = include_str!("../veri/ek_ceviriler.txt");
/// Eklentilerin tanıdığı, İngilizce kalan adlar
pub const KORUNAN: &str = include_str!("../veri/korunan_adlar.txt");

pub use uygulama::run;
