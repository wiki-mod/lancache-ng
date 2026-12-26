#![allow(dead_code)]
// Funktionen wortgetreu aus lancache-ng.rs; nur Settings und managed_zones sind Stellvertreter
pub struct Settings { zones: Vec<String>, managed: Vec<String> }
impl Settings { fn list(&self, _k: &str) -> Result<Vec<String>, String> { Ok(self.zones.clone()) } }
mod shared { pub mod net {         pub fn bare_zone(zone: &str) -> &str {
            zone.trim_end_matches('.')
        }
        pub fn is_dns_name(name: &str, underscore: bool, wildcard: bool) -> bool {
            let name = bare_zone(name);
            let label_ok = |label: &str| {
                (1..=63).contains(&label.len())
                    && !label.starts_with('-')
                    && !label.ends_with('-')
                    && label.bytes().all(|b| {
                        b.is_ascii_alphanumeric() || b == b'-' || (underscore && b == b'_')
                    })
            };
            !name.is_empty()
                && name.len() <= 253
                && name
                    .split('.')
                    .enumerate()
                    .all(|(i, l)| (wildcard && i == 0 && l == "*") || label_ok(l))
        }
        pub fn is_ipv6_text(host: &str) -> bool {
            host.contains(':')
        }
        pub fn host_port(host: &str, port: impl std::fmt::Display) -> String {
            if is_ipv6_text(host) {
                format!("[{host}]:{port}")
            } else {
                format!("{host}:{port}")
            }
        } } }
mod dns {     pub fn is_below(name: &str, zone: &str) -> bool {
        name.ends_with(&format!(".{zone}"))
    }
    pub fn is_within(name: &str, zone: &str) -> bool {
        name == zone || is_below(name, zone)
    }
pub fn managed_zones(s: &crate::Settings) -> Result<Vec<String>, String> { Ok(s.managed.clone()) } }
        pub fn is_placeholder(value: &str) -> bool {
            let v = value.trim().to_ascii_lowercase().replace('-', "_");
            v.is_empty()
                || v.contains("change_me")
                || v.starts_with("changeme")
                || v.starts_with("your_")
                || v.ends_with("_here")
                || (v.starts_with('<') && v.ends_with('>'))
        }
        fn zone_names(s: &Settings, key: &str) -> Result<Vec<String>, String> {
            let mut out = Vec::new();
            for raw in s.list(key)? {
                let z = crate::shared::net::bare_zone(&raw).to_ascii_lowercase();
                // What: name with "_" allowed; empty is "."
                // Why: a..b, -bad- are no names to forward
                // From: Issue #1918 | PR #2020
                if !z.is_empty() && !crate::shared::net::is_dns_name(&z, true, false) {
                    return Err(format!("{key}: bad domain {raw}"));
                }
                out.push(if z.is_empty() { ".".to_string() } else { z });
            }
            Ok(out)
        }
        fn upstream_zones(s: &Settings) -> Result<Vec<String>, String> {
            let key = "DNS_UPSTREAM_ZONES";
            let mut out = zone_names(s, key)?;
            if out.is_empty() {
                out.push(".".to_string());
            }
            // What: local zone or its subzone never leaves.
            // Why: local names sent out return NXDOMAIN.
            // From: Issue #1683 | PR #1980
            for m in crate::dns::managed_zones(s)? {
                let m = crate::shared::net::bare_zone(&m).to_ascii_lowercase();
                if let Some(z) = out.iter().find(|z| crate::dns::is_within(z, &m)) {
                    return Err(format!(
                        "{key}: {z} is the local zone {m}; it is answered here"
                    ));
                }
            }
            Ok(out)
        }
fn words(t: &str) -> Vec<String> { t.split(|c: char| c == ',' || c.is_whitespace()).filter(|w| !w.is_empty()).map(String::from).collect() }
fn main() {
    let mode = std::env::args().nth(1).unwrap();
    let mut t = String::new(); std::io::Read::read_to_string(&mut std::io::stdin(), &mut t).unwrap();
    for line in t.lines() {
        if mode == "ph" { println!("{}", if is_placeholder(line) { "Platzhalter" } else { "echt" }); continue; }
        if mode == "hp" { let (h, p) = line.split_once(' ').unwrap(); println!("{}", shared::net::host_port(h, p)); continue; }
        let f: Vec<&str> = line.split('|').collect();
        let s = Settings { managed: words(&format!("{} {}", f[0], f[1])), zones: words(f[2]) };
        match upstream_zones(&s) {
            Ok(z) if z.iter().any(|x| x == ".") => println!("angenommen: alle"),
            Ok(z) => println!("angenommen: {}", z.join(",")),
            Err(_) => println!("abgelehnt"),
        }
    }
}
