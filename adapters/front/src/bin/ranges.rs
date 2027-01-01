// SPDX-License-Identifier: MIT
//! Build-time only. Read reviewed teaching examples into cobfront.
use cobfront::{ast::Stmt, source::SourceFormat};
fn main() {
    let mut opts = cobfront::Options::default();
    opts.read.format = Some(if std::env::args().nth(1).unwrap() == "fixed" {
        SourceFormat::Fixed
    } else {
        SourceFormat::Free
    });
    let text = std::io::read_to_string(std::io::stdin()).unwrap();
    let doc = cobfront::parse_source(&text, "sample", &mut cobfront::MemLoader::default(), &opts);
    assert!(doc.diagnostics.is_empty(), "{:?}", doc.diagnostics);
    let mut offsets = vec![0];
    for (i, _) in text.match_indices('\n') {
        offsets.push(i + 1);
    }
    for p in doc.unit.programs {
        for s in p.statements() {
            let tag = match s.stmt {
                Stmt::If { .. } => "if",
                Stmt::Perform { .. } => "loop",
                Stmt::Call { .. } => "bridge",
                Stmt::Stop { .. } | Stmt::GoBack { .. } => "exit",
                _ => "statement",
            };
            let start = offsets[s.pos.line as usize - 1] + s.pos.col as usize - 1;
            let end = offsets[s.end.line as usize - 1] + s.end.col as usize - 1;
            println!(
                "{} {} {} {} {} {}",
                p.name, tag, s.pos.line, s.end.line, start, end
            );
        }
    }
}
