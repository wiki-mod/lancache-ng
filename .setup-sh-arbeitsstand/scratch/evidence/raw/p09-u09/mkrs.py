import re
L=open('/opt/lancache_ng/worktree/setup_sh_u08_u10/services/lancache-ng/src/lancache-ng.rs').read().split('\n')
def fn(name,after=0):
    for i in range(after,len(L)):
        m=re.match(r'( *)(pub(\(crate\))? )?fn %s\('%name,L[i])
        if m:
            ind=m.group(1)
            for j in range(i+1,len(L)):
                if L[j]==ind+'}': return '\n'.join(L[i:j+1])
bz,dn,ho,v6=fn('bare_zone'),fn('is_dns_name'),fn('host_port'),fn('is_ipv6_text')
below,within,ph=fn('is_below'),fn('is_within'),fn('is_placeholder')
zn,uz=fn('zone_names',10100),fn('upstream_zones')
src=f'''#![allow(dead_code)]
// Funktionen wortgetreu aus lancache-ng.rs; nur Settings und managed_zones sind Stellvertreter
pub struct Settings {{ zones: Vec<String>, managed: Vec<String> }}
impl Settings {{ fn list(&self, _k: &str) -> Result<Vec<String>, String> {{ Ok(self.zones.clone()) }} }}
mod shared {{ pub mod net {{ {bz}
{dn}
{v6}
{ho} }} }}
mod dns {{ {below}
{within}
pub fn managed_zones(s: &crate::Settings) -> Result<Vec<String>, String> {{ Ok(s.managed.clone()) }} }}
{ph}
{zn}
{uz}
fn words(t: &str) -> Vec<String> {{ t.split(|c: char| c == ',' || c.is_whitespace()).filter(|w| !w.is_empty()).map(String::from).collect() }}
fn main() {{
    let mode = std::env::args().nth(1).unwrap();
    let mut t = String::new(); std::io::Read::read_to_string(&mut std::io::stdin(), &mut t).unwrap();
    for line in t.lines() {{
        if mode == "ph" {{ println!("{{}}", if is_placeholder(line) {{ "Platzhalter" }} else {{ "echt" }}); continue; }}
        if mode == "hp" {{ let (h, p) = line.split_once(' ').unwrap(); println!("{{}}", shared::net::host_port(h, p)); continue; }}
        let f: Vec<&str> = line.split('|').collect();
        let s = Settings {{ managed: words(&format!("{{}} {{}}", f[0], f[1])), zones: words(f[2]) }};
        match upstream_zones(&s) {{
            Ok(z) if z.iter().any(|x| x == ".") => println!("angenommen: alle"),
            Ok(z) => println!("angenommen: {{}}", z.join(",")),
            Err(_) => println!("abgelehnt"),
        }}
    }}
}}
'''
open('/opt/lancache_ng/tmp/u0810/rs/rules.rs','w').write(src)
