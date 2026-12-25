import re
import sys

HEADER = re.compile(r'^  (&?[A-Za-z_]\w*) = ')
SECTION = re.compile(r'^(const|type|var|implementation|function|procedure)\b')
IDENT = re.compile(r'\^?&?[A-Za-z_]\w*')


def split_decls(lines):
    decls = []
    head = []
    for line in lines:
        m = HEADER.match(line)
        if m:
            decls.append([m.group(1), [line]])
        elif decls:
            decls[-1][1].append(line)
        else:
            head.append(line)
    return head, decls


def deps_of(name, body, known):
    found = []
    for i, line in enumerate(body):
        code = line.split('//')[0]
        if i == 0:
            code = code.split(' = ', 1)[1]
        elif ':' in code:
            code = code.split(':', 1)[1]
        elif not code.strip().startswith('array') and ' of ' not in code:
            continue
        for tok in IDENT.findall(code):
            if tok.startswith('^'):
                continue
            tok = tok.lstrip('&')
            if tok != name and tok in known and tok not in found:
                found.append(tok)
    return found


def reorder(lines):
    head, decls = split_decls(lines)
    index = {}
    for i, (name, _) in enumerate(decls):
        index.setdefault(name.lstrip('&'), i)
    known = set(index)
    deps = [deps_of(n.lstrip('&'), b, known) for n, b in decls]
    state = [0] * len(decls)
    order = []
    moved = 0
    for start in range(len(decls)):
        if state[start]:
            continue
        stack = [(start, iter(deps[start]))]
        state[start] = 1
        while stack:
            node, it = stack[-1]
            for dep in it:
                j = index[dep]
                if state[j] == 0:
                    state[j] = 1
                    stack.append((j, iter(deps[j])))
                    break
            else:
                stack.pop()
                state[node] = 2
                order.append(node)
    for pos, node in enumerate(order):
        if pos != node:
            moved += 1
    out = list(head)
    seen = set()
    for node in order:
        name = decls[node][0].lower()
        if name in seen and len([l for l in decls[node][1] if l.strip()]) == 1:
            continue
        seen.add(name)
        out.extend(decls[node][1])
    return out, moved


def main(path):
    with open(path, 'r', encoding='utf-8', newline='') as f:
        text = f.read()
    eol = '\r\n' if '\r\n' in text else '\n'
    lines = text.split(eol)
    start = next(i for i, l in enumerate(lines) if l.startswith('type'))
    end = next(i for i in range(start + 1, len(lines)) if SECTION.match(lines[i]))
    body = [l for l in lines[start + 1:end] if l.strip() != 'PPointer = ^Pointer;']
    body = ['  graphene_simd4f_t = record x, y, z, w: Single; end;' if l.strip() == 'graphene_simd4f_t = __m128;' else l
            for l in body]
    declared = {m.group(1).lower() for m in map(HEADER.match, body) if m}
    for name, target in (('Ptm', 'Pointer'), ('PPPangoTabAlign', '^PPangoTabAlign')):
        if name.lower() not in declared:
            body.insert(0, '  %s = %s;' % (name, target))
    body, moved = reorder(body)
    lines[start + 1:end] = body
    routine = re.compile(r'^(?:function|procedure) (&?\w+)')
    routines = {m.group(1).lstrip('&').lower() for m in map(routine.match, lines) if m}
    section = ''
    clashes = 0
    for i, line in enumerate(lines):
        m = SECTION.match(line)
        if m:
            section = m.group(1)
            continue
        m = HEADER.match(line)
        if section == 'const' and m and m.group(1).lower() in routines:
            lines[i] = '  (* dropped, same name as a function: %s *)' % m.group(1)
            clashes += 1
    print('constants named like a function: %d dropped' % clashes)
    boolean = re.compile(r'^  (\w+) = \(?\s*(TRUE|FALSE)\s*\)?;\s*$')
    longs = {'  glong = Integer;': '  glong = {$IF Defined(MSWINDOWS)}Integer{$ELSE}NativeInt{$ENDIF};',
             '  gulong = Cardinal;': '  gulong = {$IF Defined(MSWINDOWS)}Cardinal{$ELSE}NativeUInt{$ENDIF};'}
    booleans = 0
    for i, line in enumerate(lines):
        m = boolean.match(line)
        if m:
            lines[i] = '  %s = %d;' % (m.group(1), 1 if m.group(2) == 'TRUE' else 0)
            booleans += 1
        elif re.match(r'^  (TRUE|FALSE) = ', line):
            lines[i] = '  (* dropped, hides the Pascal constant: %s *)' % line.split(' = ')[0].strip()
            booleans += 1
        elif line in longs:
            lines[i] = longs[line]
    print('TRUE and FALSE constants: %d replaced' % booleans)
    with open(path, 'w', encoding='utf-8', newline='') as f:
        f.write(eol.join(lines))
    print('type declarations: %d moved' % moved)


if __name__ == '__main__':
    main(sys.argv[1])
