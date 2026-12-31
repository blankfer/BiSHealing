"""STRICT: the suite and the raid rehearsal with the game's own refusals (29 Dec 2026).

The game stops an addon that compares a hidden value (`==`, `~=`) or tests a hidden yes / no (`if`, `and`, `or`, `not`). Plain Lua lets a
pretend hidden value through both without a word, so the suite could never see it: the first battleground's fault went in that way.
Here every such place in a COPY of the addon asks first. Line numbers stay as they are.

  python dev/strict.py soak "SHAMAN 40 1 300" "DRUID 20 2 300" ...    rehearsals, side by side
  python dev/strict.py suite                                          the whole suite; two checks that read the source as text fail
                                                                      on the changed copy ("the hidden check comes before"): no fault
A line "REFUSED <file>:<line>" = the game would stop us there, also where a pcall swallows it.
  python dev/strict.py put <folder>                                   only write the copy
"""
import concurrent.futures as cf, os, re, shutil, subprocess, sys, tempfile

TOK = re.compile(r'''(?P<ws>\s+)|(?P<com>--\[(?P<ce>=*)\[.*?\](?P=ce)\]|--[^\n]*)|(?P<ls>\[(?P<le>=*)\[.*?\](?P=le)\])
|(?P<str>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')|(?P<num>0[xX][0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+(?:[eE][+-]?\d+)?)
|(?P<name>[A-Za-z_]\w*)|(?P<op>\.\.\.|\.\.|==|~=|<=|>=|[-+*/%^#<>=(){}\[\];:,.])''', re.S | re.X)
KEY = set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split())
PRI = {'or': (1, 1), 'and': (2, 2), '<': (3, 3), '>': (3, 3), '<=': (3, 3), '>=': (3, 3), '~=': (3, 3), '==': (3, 3), '..': (5, 4),
       '+': (6, 6), '-': (6, 6), '*': (7, 7), '/': (7, 7), '%': (7, 7), '^': (10, 9)}


class Lua:
    """One file read as Lua is; `ins` = what goes in front of which place."""

    def __init__(self, src):
        self.src, self.t, i = src, [], 0
        if src.startswith('#'): i = src.index('\n')
        while i < len(src):
            m = TOK.match(src, i)
            if not m: raise SyntaxError('line %d: %r' % (src.count('\n', 0, i) + 1, src[i:i + 20]))
            if not (m.group('ws') or m.group('com')):
                kind = 'str' if m.group('ls') else m.lastgroup if m.lastgroup in ('str', 'num', 'name', 'op') else next(k for k in ('str', 'num', 'name', 'op') if m.group(k))
                self.t.append((kind if not (kind == 'name' and m.group() in KEY) else 'key', m.group(), i, m.end()))
            i = m.end()
        self.t.append(('eof', '', len(src), len(src)))
        self.p, self.ins, self.cut, self.n = 0, [], [], 0

    def v(self): return self.t[self.p][1] if self.t[self.p][0] != 'str' else '\0str'
    def nxt(self): self.p += 1
    def want(self, s):
        if self.v() != s: raise SyntaxError('line %d: %r, not %r' % (self.src.count('\n', 0, self.t[self.p][2]) + 1, self.v(), s))
        self.nxt()
    def here(self): return self.t[self.p][2]
    def back(self): return self.t[self.p - 1][3]
    def wrap(self, a, b, f):
        self.n += 1
        self.ins += [(a, 1, -self.n, f + '('), (b, 0, self.n, ')')]

    # -- an expression: answers whether a truth test is worth asking (not for what is plainly yes or no already)
    def expr(self, lim=0):
        a = self.here()
        if self.v() in ('not', '-', '#'):
            op = self.v(); self.nxt(); b = self.here(); soft = self.expr(8)
            if op == 'not' and soft: self.wrap(b, self.back(), '__T')
            soft = False
        else: soft = self.simple()
        while self.v() in PRI and PRI[self.v()][0] > lim:
            op, end = self.v(), self.back()
            if op in ('and', 'or'):
                if soft: self.wrap(a, end, '__T')
                self.nxt(); soft = self.expr(PRI[op][1])
            elif op in ('==', '~='):
                c, d = self.t[self.p][2], self.t[self.p][3]
                self.nxt(); self.expr(3)
                self.cut.append((c, d))
                self.n += 1
                self.ins += [(a, 1, -self.n, ('__EQ(' if op == '==' else '__NE(')), (self.back(), 0, self.n, ')')]
                soft = False
            else: self.nxt(); self.expr(PRI[op][1]); soft = False
        return soft

    def test(self):
        a = self.here()
        if self.expr(): self.wrap(a, self.back(), '__T')

    def simple(self):
        k, v = self.t[self.p][0], self.v()
        if k in ('num', 'str') or v in ('nil', 'true', 'false', '...'): self.nxt(); return v == '...'
        if v == '{': self.table(); return False
        if v == 'function': self.nxt(); self.body(); return False
        self.suffixed(); return True

    def table(self):
        self.want('{')
        while self.v() != '}':
            if self.v() == '[': self.nxt(); self.expr(); self.want(']'); self.want('='); self.expr()
            elif self.t[self.p][0] == 'name' and self.t[self.p + 1][1] == '=' : self.nxt(); self.nxt(); self.expr()
            else: self.expr()
            if self.v() in (',', ';'): self.nxt()
        self.want('}')

    def suffixed(self):
        if self.v() == '(': self.nxt(); self.expr(); self.want(')')
        elif self.t[self.p][0] == 'name': self.nxt()
        else: raise SyntaxError('line %d: %r' % (self.src.count('\n', 0, self.here()) + 1, self.v()))
        while True:
            k, v = self.t[self.p][0], self.v()
            if v == '.': self.nxt(); self.nxt()
            elif v == '[': self.nxt(); self.expr(); self.want(']')
            elif v == ':': self.nxt(); self.nxt(); self.args()
            elif v in ('(', '{') or k == 'str': self.args()
            else: return

    def args(self):
        if self.t[self.p][0] == 'str': self.nxt()
        elif self.v() == '{': self.table()
        else:
            self.want('(')
            if self.v() != ')': self.list()
            self.want(')')

    def list(self):
        self.expr()
        while self.v() == ',': self.nxt(); self.expr()

    def body(self):
        self.want('(')
        while self.v() != ')': self.nxt()
        self.nxt(); self.block(); self.want('end')

    def block(self):
        while self.v() not in ('end', 'else', 'elseif', 'until', '') or self.t[self.p][0] == 'str':
            v = self.v(); self.nxt()
            if v == ';': pass
            elif v == 'if':
                self.test(); self.want('then'); self.block()
                while self.v() == 'elseif': self.nxt(); self.test(); self.want('then'); self.block()
                if self.v() == 'else': self.nxt(); self.block()
                self.want('end')
            elif v == 'while': self.test(); self.want('do'); self.block(); self.want('end')
            elif v == 'do': self.block(); self.want('end')
            elif v == 'repeat': self.block(); self.want('until'); self.test()
            elif v == 'for':
                while self.v() not in ('=', 'in'): self.nxt()
                self.nxt(); self.list(); self.want('do'); self.block(); self.want('end')
            elif v == 'function':
                while self.v() != '(': self.nxt()
                self.body()
            elif v == 'local':
                if self.v() == 'function': self.nxt(); self.nxt(); self.body(); continue
                self.nxt()
                while self.v() == ',': self.nxt(); self.nxt()
                if self.v() == '=': self.nxt(); self.list()
            elif v == 'return':
                if self.v() not in ('end', 'else', 'elseif', 'until', '', ';'): self.list()
            elif v == 'break': pass
            else:
                self.p -= 1; self.suffixed()
                while self.v() == ',': self.nxt(); self.suffixed()
                if self.v() == '=': self.nxt(); self.list()

    def out(self):
        self.block()
        if self.t[self.p][0] != 'eof': raise SyntaxError('line %d: %r' % (self.src.count('\n', 0, self.here()) + 1, self.v()))
        # closing brackets before opening ones at one place; the outermost opens first (made last) and closes last
        put = [(a, w, o, s) for a, w, o, s in self.ins] + [(c, 2, 0, None) for c, _ in self.cut]
        ends, res, at = dict(self.cut), [], 0
        for a, w, o, s in sorted(put, key=lambda x: (x[0], x[1], x[2])):
            res.append(self.src[at:a]); at = a
            if s is None: res.append(','); at = ends[a]
            else: res.append(s)
        return ''.join(res) + self.src[at:]


ASKS = r'''
do      -- (dev/strict.py: the game's refusals)
    local function hid(v) return getmetatable(v) == secretMeta end
    local told = {}
    local function no(words)
        if not STRICT_TELL then error(words, 3) end
        local at = debug.getinfo(3, "Sl")
        at = at.short_src .. ":" .. at.currentline
        if not told[at] then told[at] = true print("REFUSED " .. at .. " " .. words) end
    end
    function _G.__EQ(a, b)
        if (hid(a) or hid(b)) and a ~= nil and b ~= nil then no("compare, a secret " .. type(hid(a) and a or b)) end
        return a == b
    end
    function _G.__NE(a, b)
        if (hid(a) or hid(b)) and a ~= nil and b ~= nil then no("compare, a secret " .. type(hid(a) and a or b)) end
        return a ~= b
    end
    function _G.__T(...)
        local v = ...
        if hid(v) and type(v) == "boolean" then no("test, a secret boolean") end
        return ...
    end
end
'''


def copy(to, root):
    skip = shutil.ignore_patterns('.git', '*.png', '*.ogg', '*.mp3', '*.jpg', '*.ttf', 'reports', 'box', 'studio')
    for x in ('BiSTheme', '_bisdev', 'BiSHealing'): shutil.copytree(os.path.join(root, x), os.path.join(to, x), ignore=skip)
    d = os.path.join(to, 'BiSHealing')
    toc = open(os.path.join(d, 'BiSHealing.toc'), encoding='utf-8').read().split('\n')
    n = 0
    for l in toc:
        l = l.strip().replace('\\', '/')
        if l.startswith('#') or not l.endswith('.lua'): continue
        p = os.path.join(d, l)
        s = open(p, encoding='utf-8', newline='').read().replace('\r\n', '\n')
        L = Lua(s); open(p, 'w', encoding='utf-8', newline='').write(L.out()); n += L.n
    p = os.path.join(d, 'dev', 'tests.lua')
    s = open(p, encoding='utf-8', newline='').read().replace('\r\n', '\n')
    k = 'local function secret() return setmetatable({}, secretMeta) end\n'
    assert s.count(k) == 1
    open(p, 'w', encoding='utf-8', newline='').write(s.replace(k, k + ASKS.strip().replace('\n', ' ').replace("-- (dev/strict.py: the game's refusals)", '') + '\n'))
    return d, n


def main():
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    what = sys.argv[1] if len(sys.argv) > 1 else 'soak'
    to = sys.argv[2] if what == 'put' else tempfile.mkdtemp(prefix='strict')
    d, n = copy(to, root)
    print(n, 'places ask first now')
    if what == 'put': return
    p = os.path.join(d, 'dev', 'tests.lua')
    t = open(p, encoding='utf-8').read()
    open(p, 'w', encoding='utf-8', newline='').write('_G.STRICT_TELL = true ' + t)
    runs = [['lua', 'dev/tests.lua']] if what == 'suite' else [['lua', 'dev/soak.lua'] + a.split() for a in sys.argv[2:] or ['SHAMAN 40 1 300']]
    def one(c):
        r = subprocess.run(c, cwd=d, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        return c, r.stdout.decode('utf-8', 'replace')
    with cf.ThreadPoolExecutor(6) as ex:
        for c, o in ex.map(one, runs):
            ls = [l for l in o.split('\n') if re.match(r'(!!|==|SOAK|WORLD boss|WORLD sparks|ERR|BLOCK|REFUSED)|.*lua(\.exe)?: ', l)]
            print('--', ' '.join(c[1:])); print('\n'.join(l[:300] for l in ls))
    shutil.rmtree(to, ignore_errors=True)


if __name__ == '__main__': main()
