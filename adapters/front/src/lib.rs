// SPDX-License-Identifier: MIT
//! Memory-only cobfront adapter. Reports syntax and physical positions,
//! never paths, source text for literals, or edits.
use cobfront::{ast::*, lexer::TokKind, source::SourceFormat, visit, Pos};
use std::collections::HashSet;

// Lexical words alone cannot distinguish e.g. a name from its address.
// Preserve this distinction while projecting the cobfront expression tree.
fn scalar(value: &Operand) -> bool {
    matches!(value, Operand::Ident { .. } | Operand::Literal { .. })
}
fn arithmetic(expr: &Expr) -> bool {
    match expr {
        Expr::Operand { operand } => scalar(operand),
        Expr::Neg { expr } | Expr::Plus { expr } => arithmetic(expr),
        Expr::Binary { left, right, .. } => arithmetic(left) && arithmetic(right),
    }
}
fn comparison(cond: &Cond) -> bool {
    match cond {
        Cond::Relation { left, right, .. } => arithmetic(left) && arithmetic(right),
        Cond::Not { cond } => comparison(cond),
        Cond::And { left, right } | Cond::Or { left, right } => {
            comparison(left) && comparison(right)
        }
        _ => false,
    }
}

struct Events {
    generated: bool,
    rows: Vec<u8>,
    lines: Vec<usize>,
    locals: HashSet<String>,
}

impl Events {
    fn put(&mut self, tag: &str, pos: Pos, depth: usize) {
        assert!(self.rows.len() < 43 * 262144);
        assert!(pos.line < 10000 && pos.col < 1000 && depth < 10000 && tag.len() <= 32);
        let row = format!("{tag:32}{:04}{:03}{depth:04}", pos.line, pos.col);
        assert_eq!(row.len(), 43);
        self.rows.extend(row.as_bytes());
    }
    fn unsupported(&mut self, p: Pos) {
        self.put("OTHER", p, 0);
    }
    fn branch(&mut self, b: &Branch, d: usize, p: Pos) {
        match b {
            Branch::Statements { body } => self.stmts(body, d),
            _ => self.unsupported(p),
        }
    }
    fn stmts(&mut self, items: &[Statement], depth: usize) {
        for s in items {
            for p in [s.pos, s.end] {
                assert!(
                    p.col > 0
                        && p.line > 0
                        && p.file == 0
                        && p.col as usize <= self.lines[p.line as usize - 1]
                );
            }
            let kind = match &s.stmt {
                Stmt::Display {
                    items,
                    upon: None,
                    handlers,
                    ..
                } if handlers.is_empty() && items.iter().all(scalar) => "DISPLAY",
                Stmt::Add {
                    corresponding: false,
                    operands,
                    handlers,
                    ..
                } if handlers.is_empty() && operands.iter().all(scalar) => "ADD",
                Stmt::Subtract {
                    corresponding: false,
                    operands,
                    handlers,
                    ..
                } if handlers.is_empty() && operands.iter().all(scalar) => "SUBTRACT",
                Stmt::Compute { handlers, expr, .. } if handlers.is_empty() && arithmetic(expr) => {
                    "COMPUTE"
                }
                Stmt::Move {
                    corresponding: false,
                    from,
                    ..
                } if scalar(from) => "MOVE",
                Stmt::Continue => "CONTINUE",
                Stmt::If { cond, .. } if self.generated || comparison(cond) => "IF",
                Stmt::Initialize { .. } if self.generated => "INITIALIZE",
                Stmt::Call {
                    program: Operand::Literal { lit },
                    using,
                    returning: None,
                    handlers,
                } if self.generated
                    && lit.value == "COBOTEL"
                    && matches!(using.as_slice(), [CallArg {mode:PassMode::Reference,
                          value:Some(Operand::Ident { ident })}] if ident.name=="OTEL-REC")
                    && handlers
                        .iter()
                        .any(|h| h.kind == HandlerKind::Exception && !h.not) =>
                {
                    "CALL"
                }
                Stmt::Perform {
                    target: None,
                    kind: PerformKind::Until { cond, .. },
                    body: Some(_),
                } if comparison(cond) => "PERFORM",
                Stmt::GoBack { returning: None } => "GOBACK",
                Stmt::Stop {
                    kind: StopKind::Run { returning: None },
                } => "STOP",
                _ => "OTHER",
            };
            self.put(kind, s.pos, depth);
            if let Stmt::If {
                then, otherwise, ..
            } = &s.stmt
            {
                self.branch(then, depth + 1, s.pos);
                if let Some(b) = otherwise {
                    self.branch(b, depth + 1, s.pos);
                }
            }
            if let Stmt::Perform {
                body: Some(body), ..
            } = &s.stmt
            {
                self.stmts(body, depth + 1);
            }
            self.put("NODE-END", s.end, depth);
        }
    }
}
impl visit::Visitor for Events {
    fn ident(&mut self, id: &Ident) {
        if !id.subscripts.is_empty()
            || id.refmod.is_some()
            || !id.qualifiers.is_empty()
            || !(id.name == "RETURN-CODE" || self.locals.contains(&id.name))
        {
            self.unsupported(id.pos);
        }
    }
}
fn parse(text: &str, free: bool, generated: bool) -> Vec<u8> {
    let mut opts = cobfront::Options::default();
    opts.read.format = Some(if free {
        SourceFormat::Free
    } else {
        SourceFormat::Fixed
    });
    opts.resolve_names = true;
    let mut ev = Events {
        generated,
        rows: vec![],
        lines: text.lines().map(str::len).collect(),
        locals: HashSet::new(),
    };
    let mut d = vec![];
    let raw = cobfront::source::read_source(text, 0, &opts.read, &mut d);
    let toks = cobfront::lexer::lex(&raw, &Default::default(), &mut d);
    for directive in &raw.directives {
        ev.put("DIRECTIVE", directive.pos, 0);
    }
    for diag in d {
        ev.unsupported(diag.pos);
    }
    let mut loader = cobfront::MemLoader::default();
    if generated {
        loader.add(
            "OTELREC",
            include_str!("../../../third_party/cobotel/OTELREC.cpy"),
        );
    }
    let parsed = cobfront::parse_source(text, "input", &mut loader, &opts);
    for diag in parsed.diagnostics {
        ev.unsupported(diag.pos);
    }
    if generated {
        for p in &parsed.unit.programs {
            ev.put("PROGRAM", p.pos, 0);
            if let Some(pd) = &p.procedure {
                for section in &pd.sections {
                    for para in &section.paragraphs {
                        ev.put("PARAGRAPH", para.pos, 0);
                        for sent in &para.sentences {
                            ev.stmts(&sent.statements, 0);
                        }
                    }
                }
            }
        }
    } else {
        for t in &toks {
            let tag = match t.kind {
                TokKind::Word if t.up.len() <= 31 => format!("@{}", t.up),
                TokKind::Period => "@.".into(),
                TokKind::Number
                | TokKind::Pic
                | TokKind::Literal
                | TokKind::LParen
                | TokKind::RParen
                | TokKind::Op => "@".into(),
                _ => "OTHER".into(),
            };
            ev.put(&tag, t.pos, 0);
        }
        for p in &parsed.unit.programs {
            ev.put("PROGRAM", p.pos, 0);
            if p.external_name.is_some()
                || p.is_function
                || !p.attributes.is_empty()
                || !p.nested.is_empty()
                || !p.id_paragraphs.is_empty()
            {
                ev.unsupported(p.pos);
            }
            for i in &p.data.working_storage {
                if let Some(name) = &i.name {
                    if !ev.locals.insert(name.clone()) {
                        ev.unsupported(i.pos);
                    }
                }
                if let Some(child) = i.children.first() {
                    ev.unsupported(child.pos);
                }
                if i.level != 1
                    || !matches!(i.value, None | Some(Value::Literal { .. }))
                    || i.redefines.is_some()
                    || i.sign.is_some()
                    || i.occurs.is_some()
                    || i.justified
                    || i.blank_when_zero
                    || i.synchronized
                    || i.external
                    || i.global
                    || i.based
                    || i.constant.is_some()
                    || !i.other.is_empty()
                    || !matches!(i.usage, None | Some(Usage::Display | Usage::Packed))
                    || !i.picture.as_ref().is_some_and(|pic| {
                        !pic.expanded.is_empty()
                            && (pic.expanded.bytes().all(|b| b == b'9')
                                || (i.usage != Some(Usage::Packed)
                                    && pic.expanded.bytes().all(|b| b == b'X')))
                    })
                {
                    ev.unsupported(i.pos);
                }
            }
            visit::walk_program(p, &mut ev);
            if let Some(pd) = &p.procedure {
                if !pd.declaratives.is_empty() || !pd.using.is_empty() || pd.returning.is_some() {
                    ev.unsupported(pd.pos);
                }
                for section in &pd.sections {
                    if !section.name.is_empty() {
                        ev.unsupported(section.pos);
                    }
                    for para in &section.paragraphs {
                        ev.put("PARAGRAPH", para.pos, 0);
                        for sent in &para.sentences {
                            ev.stmts(&sent.statements, 0);
                        }
                    }
                }
            }
        }
    }
    ev.put("FINISH", Pos::default(), 0);
    ev.rows
}

/// # Safety
/// Called once per isolated worker. Input is readable for n bytes, result
/// points to 262144 contiguous 43-byte records in the shared mapping.
#[no_mangle]
pub unsafe extern "C" fn ci_events(
    src: *const u8,
    n: i32,
    free: i32,
    generated: i32,
    result: *mut u8,
) -> i32 {
    let text = std::str::from_utf8(std::slice::from_raw_parts(src, n as usize)).unwrap();
    let rows = parse(text, free != 0, generated != 0);
    std::ptr::copy_nonoverlapping(rows.as_ptr(), result, rows.len());
    (rows.len() / 43) as i32
}
