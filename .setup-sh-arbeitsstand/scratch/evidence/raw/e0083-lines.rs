// Prüft str::lines() wie edit_lines es nutzt: CRLF, nacktes CR, fehlendes Zeilenende.
fn main() {
    let old = "A=1\r\nB=2\rX\nC=3";
    let mut body = String::new();
    for line in old.lines() { body.push_str(line); body.push('\n'); }
    println!("{:?}", old.lines().collect::<Vec<_>>());
    println!("{:?}", body);
}
