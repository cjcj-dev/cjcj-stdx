// Exercise the compiled hook on Linux. Record link commands without requiring Xcode or MinGW.
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

const sdk = process.env.CANGJIE_HOME;
const source = fileURLToPath(new URL('../../build.cj', import.meta.url));

const zlib = process.env.STDX_ZLIB_SOURCE_DIR || path.join(path.dirname(source), 'third_party/zlib');
test('JSON FFI archives link together under --whole-archive', {
  skip: process.platform !== 'linux' || !sdk || !fs.existsSync(zlib),
}, async t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-json-link-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });
  fs.cpSync(path.join(path.dirname(source), 'src'), path.join(cwd, 'src'), {
    recursive: true, filter: file => !file.endsWith('.cj'),
  });
  const llvm = path.join(sdk, 'third_party/llvm/bin');
  const sysroot = process.env.CJCJ_WASI_SYSROOT || path.join(sdk, 'third_party/wasi-sysroot');
  for (const [target, tuple] of [['x86_64-unknown-linux-gnu', 'linux_x86_64'],
    ['wasm32-wasip2', 'wasm32_wasip2'], ['wasm32-wasip3', 'wasm32_wasip3']]) {
    const wasm = target.startsWith('wasm');
    await t.test(target, { skip: wasm && !fs.existsSync(sysroot) }, async t => {
      const env = { ...process.env, STDX_NATIVE_ONLY: '1', STDX_TARGET: target,
        STDX_ZLIB_SOURCE_DIR: path.resolve(zlib) };
      execFileSync(hook, ['pre-build'], { cwd, env });
      const dir = path.join(cwd, 'build-script-cache/native', tuple + '_cjnative/static');
      const archives = ['json', 'json.stream'].map(pkg => path.join(dir, `libstdx.encoding.${pkg}FFI.a`));
      const symbols = archives.map(archive => execFileSync(path.join(llvm, 'llvm-nm'),
        ['--extern-only', '--defined-only', archive], { encoding: 'utf8' }));
      assert.match(symbols[0], / T CJ_JSON_WriteBufferAppendFloat$/m);
      assert.match(symbols[0], / T CJ_JSON_ParseFloat64$/m);
      assert.match(symbols[1], / T CJ_JSON_FloatPrint$/m);
      const linker = path.join(llvm, wasm ? 'wasm-ld' : 'ld.lld');
      for (const mode of wasm ? ['-r'] : ['-r', '-shared']) {
        await t.test(mode, () => {
          execFileSync(linker, [mode, '--whole-archive', ...archives, '-o', 'combined.o'], { cwd });
        });
      }
    });
  }
});

test('JSON rejects conversions when newlocale fails even if another thread changes LC_NUMERIC', {
  skip: process.platform !== 'linux' || !fs.existsSync('/usr/share/i18n/locales/de_DE'),
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-json-locale-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const native = path.join(path.dirname(source), 'src/stdx/encoding/json/native');
  execFileSync('localedef', ['--no-archive', '-i', 'de_DE', '-f', 'UTF-8', path.join(cwd, 'de_DE.UTF-8')]);
  execFileSync('cc', ['-I', native, path.join(native, 'json_number.c'), path.join(native, '../stream/native/utils.c'),
    fileURLToPath(new URL('json_locale_test.c', import.meta.url)), '-pthread', '-Wl,--wrap=newlocale,--wrap=snprintf',
    '-o', 'locale-test'], { cwd });
  execFileSync('./locale-test', [], { cwd, env: { ...process.env, LOCPATH: cwd } });
});

test('local zlib is read-only and only library sources are compiled', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-zlib-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });
  const local = path.join(cwd, 'local zlib');
  const git = path.join(cwd, 'git');
  fs.writeFileSync(git, '#!/bin/sh\ntouch git-called\nexit 1\n', { mode: 0o755 });
  fs.mkdirSync(path.join(cwd, 'src'));
  const env = { ...process.env, PATH: `${cwd}:${process.env.PATH}`, STDX_ZLIB_SOURCE_DIR: local,
    STDX_NATIVE_ONLY: '1', STDX_TARGET: 'wasm32-wasi' };
  const run = () => spawnSync(hook, ['pre-build'], { cwd, env, encoding: 'utf8' });
  assert.match(run().stderr, /missing required zlib file: .*zlib\.h/);
  assert.ok(!fs.existsSync(local));
  fs.mkdirSync(local);
  for (const name of ['zlib.h', 'zconf.h', 'unrelated.c']) fs.writeFileSync(path.join(local, name), '');
  assert.match(run().stderr, /missing required zlib file: .*adler32\.c/);
  assert.ok(!fs.existsSync(path.join(cwd, 'git-called')));
  assert.deepEqual(fs.readdirSync(local).sort(), ['unrelated.c', 'zconf.h', 'zlib.h']);

  const sources = ['adler32', 'compress', 'crc32', 'deflate', 'gzclose', 'gzlib', 'gzread', 'gzwrite',
    'infback', 'inffast', 'inflate', 'inftrees', 'trees', 'uncompr', 'zutil'].map(name => `${name}.c`);
  for (const name of sources) fs.writeFileSync(path.join(local, name), '');
  const recorder = path.join(cwd, 'cc');
  fs.writeFileSync(recorder, `#!/bin/sh
if [ "$1" = --version ]; then echo clang; exit; fi
for arg do
  case "$arg" in "$STDX_ZLIB_SOURCE_DIR"/*.c) basename "$arg" >> compiled ;; esac
done
`, { mode: 0o755 });
  Object.assign(env, { STDX_CC: recorder, STDX_AR: recorder });
  const result = run();
  assert.equal(result.status, 0, result.stderr);
  assert.deepEqual(fs.readFileSync(path.join(cwd, 'compiled'), 'utf8').trim().split('\n').sort(), sources);
});

test('cross staging selects target archives and scopes the fuzz exception', {
  skip: process.platform !== 'linux' || !sdk,
}, async t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-cross-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });
  function put(file, data = '') {
    const dest = path.join(cwd, file);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, data, { mode: 0o755 });
    return dest;
  }
  const recorder = put('recorder', `#!${process.execPath}
const fs = require('node:fs');
const args = process.argv.slice(2);
if (args[0] === '--version') console.log('clang');
else if (args.includes('--package')) {
  const out = args[args.indexOf('-o') + 1];
  fs.writeFileSync(out.replace(/libstdx\\.(.*)\\.(dylib|so)$/, 'stdx.aspect_cj.plugins.$1.cjo'), 'plugin');
} else fs.appendFileSync('links', JSON.stringify(args) + '\\n');
`);
  const env = { ...process.env, STDX_CC: recorder, STDX_CXX: recorder, CJPM_CJC: recorder,
    CJPM_SDK_ROOT: cwd, STDX_TARGET_DIR: 'out', STDX_NATIVE_ONLY: '0',
    STDX_AR: path.join(sdk, 'third_party/llvm/bin/llvm-ar'), STDX_TARGET: 'x86_64-w64-mingw32' };
  delete env.CJCJ_SYNTAXCORE_SRC;
  const post = () => execFileSync(hook, ['post-build'], { cwd, env });
  const windows = 'out/windows_x86_64_cjnative/static/stdx';
  for (const name of ['libstdx.fuzz.a', 'stdx.fuzz.cjo']) {
    put(`out/${env.STDX_TARGET}/release/stdx/${name}`);
    put(`${windows}/${name}`);
  }
  post();
  assert.deepEqual(fs.readdirSync(path.join(cwd, windows)), []);
  assert.ok(!fs.existsSync(path.join(cwd, 'links')));

  const tuple = 'darwin_aarch64_cjnative';
  const native = 'build-script-cache/native/' + tuple;
  const archive = '!<arch>\n';
  env.STDX_TARGET = 'aarch64-apple-darwin';
  env.STDX_DARWIN_LD = '/tools/ld64.lld-19';
  env.STDX_DARWIN_RT = '/compiler rt/libclang_rt.osx.a';
  put(`runtime/lib/${tuple}/libcangjie-runtime.dylib`);
  for (const name of ['fuzz', 'syntax', 'chir']) put(`out/${env.STDX_TARGET}/release/stdx/libstdx.${name}.a`, archive);
  const openssl = ['cangjie-dynamicLoader-opensslFFI', 'stdx.crypto.keysFFI', 'stdx.crypto.x509FFI', 'stdx.net.tlsFFI'];
  for (const name of openssl) {
    put(`${native}/static-strong/lib${name}.a`, archive);
    put(`${native}/dynamic/lib${name}.dylib`);
  }
  for (const name of [...openssl, ...['compress.tar', 'compress.zlib', 'encoding.json', 'encoding.json.stream',
    'fuzz'].map(n => `stdx.${n}FFI`)]) put(`${native}/static/lib${name}.a`, archive);
  const member = put('guest.o', 'target member');
  execFileSync(env.STDX_AR, ['rcs', `${native}/static/libstdx.fuzzFFI.a`, member], { cwd });
  const core = put('core.o', 'syntax core member');
  execFileSync(env.STDX_AR, ['rcs', `${native}/static/libcangjie-cjsyntax.a`, core], { cwd });
  post();
  const links = fs.readFileSync(path.join(cwd, 'links'), 'utf8').trim().split('\n').map(JSON.parse);
  assert.equal(links.length, 3);
  for (const args of links) {
    const fuzz = args[args.indexOf('-o') + 1].endsWith('libstdx.fuzz.dylib');
    const syntax = args[args.indexOf('-o') + 1].endsWith('libstdx.syntax.dylib');
    assert.equal(args.includes(`-Wl,-load_hidden,${native}/static/libcangjie-cjsyntax.a`), syntax);
    if (syntax) assert.ok(args.includes(`-Wl,-force_load,out/${env.STDX_TARGET}/release/stdx/libstdx.syntax.a`));
    assert.equal(args.includes('-Wl,-undefined,dynamic_lookup'), fuzz);
    assert.equal(args.includes('-lstdx.fuzzFFI'), fuzz);
    assert.ok(!args.some(a => /syntaxFFI|flatbuffers/.test(a)));
    const fuseLd = args.indexOf('-fuse-ld=lld');
    const ldPath = args.indexOf('--ld-path=' + env.STDX_DARWIN_LD);
    assert.ok(fuseLd >= 0, 'expected -fuse-ld=lld for lld Darwin linker');
    assert.ok(ldPath > fuseLd, 'expected -fuse-ld=lld before --ld-path');
    assert.equal(args.filter(a => a === env.STDX_DARWIN_RT).length, 1);
    assert.ok(!args.some(a => /clang_rt[-.]builtins/.test(a)));
  }
  const membersOf = pkg => execFileSync(env.STDX_AR, ['t', `out/${tuple}/static/stdx/libstdx.${pkg}.a`],
    { cwd, encoding: 'utf8' }).trim();
  assert.equal(membersOf('fuzz'), 'guest.o');
  assert.equal(membersOf('syntax'), 'core.o');
  assert.equal(membersOf('chir'), '');
  put(`runtime/lib/${tuple}/libcangjie-cjsyntax.dylib`);
  fs.unlinkSync(path.join(cwd, 'links'));
  post();
  const dylibs = fs.readFileSync(path.join(cwd, 'links'), 'utf8').trim().split('\n').map(JSON.parse);
  const syntaxDylib = dylibs.find(args => args[args.indexOf('-o') + 1].endsWith('libstdx.syntax.dylib'));
  assert.ok(syntaxDylib.includes('-lcangjie-cjsyntax'));
  assert.ok(syntaxDylib.includes('-Wl,-rpath,@loader_path'));
  assert.ok(!syntaxDylib.some(arg => arg.endsWith('libcangjie-cjsyntax.a')));
  const linux = 'linux_aarch64_cjnative';
  env.STDX_TARGET = 'aarch64-unknown-linux-gnu';
  put(`runtime/lib/${linux}/libcangjie-runtime.so`);
  put(`out/${env.STDX_TARGET}/release/stdx/libstdx.actors.a`, archive);
  const linuxNative = `build-script-cache/native/${linux}`;
  fs.cpSync(path.join(cwd, native), path.join(cwd, linuxNative), { recursive: true });
  for (const name of openssl) put(`${linuxNative}/dynamic/lib${name}.so`);
  for (const file of [null, 'libclang_rt.builtins.a', 'libclang_rt-builtins.a']) {
    const builtins = file && put(`lib/${linux}/${file}`, archive);
    fs.unlinkSync(path.join(cwd, 'links'));
    post();
    const args = JSON.parse(fs.readFileSync(path.join(cwd, 'links'), 'utf8'));
    assert.deepEqual(args.filter(a => /clang_rt[-.]builtins/.test(a)), builtins ? [builtins] : []);
  }
  const syntaxArchive = `out/${env.STDX_TARGET}/release/stdx/libstdx.syntax.a`;
  put(syntaxArchive, archive);
  function checkSyntaxLink(shared) {
    fs.unlinkSync(path.join(cwd, 'links'));
    post();
    const commands = fs.readFileSync(path.join(cwd, 'links'), 'utf8').trim().split('\n').map(JSON.parse);
    const syntax = commands.find(args => args[args.indexOf('-o') + 1].endsWith('libstdx.syntax.so'));
    assert.ok(syntax.includes(syntaxArchive));
    assert.equal(syntax.includes('-lcangjie-cjsyntax'), shared);
    assert.equal(syntax.includes('-Wl,--exclude-libs,libcangjie-cjsyntax.a'), !shared);
    assert.equal(syntax.includes(`${linuxNative}/static/libcangjie-cjsyntax.a`), !shared);
    assert.ok(syntax.includes('-Wl,-rpath,$ORIGIN'));
    const staged = `out/${linux}/static/stdx/libstdx.syntax.a`;
    assert.equal(execFileSync(env.STDX_AR, ['t', staged], { cwd, encoding: 'utf8' }).trim(), 'core.o');
  }
  checkSyntaxLink(false);
  put(`runtime/lib/${linux}/libcangjie-cjsyntax.so`);
  checkSyntaxLink(true);
  await t.test('CJCJ_SYNTAXCORE_SRC overrides the SDK shared library for stdx.syntax', () => {
    env.CJCJ_SYNTAXCORE_SRC = path.join(cwd, 'core');
    checkSyntaxLink(false);
  });
  delete env.CJCJ_SYNTAXCORE_SRC;
  env.STDX_TARGET = 'aarch64-apple-darwin';
  fs.unlinkSync(path.join(cwd, native, 'static-strong/libstdx.net.tlsFFI.a'));
  const missing = spawnSync(hook, ['post-build'], { cwd, env, encoding: 'utf8' });
  assert.equal(missing.status, 1);
  assert.match(missing.stderr, /missing required FFI: .*static-strong/);
  assert.equal(membersOf('fuzz'), 'guest.o');
});

test('darwin cross-link emits -fuse-ld=lld before --ld-path for lld linkers', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-darwin-lld-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  function put(file, data = '', mode = 0o644) {
    const dest = path.join(cwd, file);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, data, { mode });
    return dest;
  }

  fs.mkdirSync(path.join(cwd, 'src'), { recursive: true });
  const opensslDir = path.join(cwd, 'openssl/include');
  put('openssl/include/openssl/opensslv.h', '#define OPENSSL_VERSION_MAJOR 3\n');
  const zlibDir = path.join(cwd, 'zlib');
  const zlibFiles = ['zlib.h', 'zconf.h', ...['adler32', 'compress', 'crc32', 'deflate', 'gzclose', 'gzlib',
    'gzread', 'gzwrite', 'infback', 'inffast', 'inflate', 'inftrees', 'trees', 'uncompr', 'zutil'].map(n => `${n}.c`)];
  for (const name of zlibFiles) put(`zlib/${name}`, '');

  const fakeLld = put('bin/ld64.lld-19', '#!/bin/sh\nexit 0\n', 0o755);
  const fakeNonLld = put('lld-tools/bin/ld', '#!/bin/sh\nexit 0\n', 0o755);
  const fakeRt = put('libclang_rt.osx.a', '!<arch>\n');
  const fakeSysroot = path.join(cwd, 'MacOSX.sdk');
  fs.mkdirSync(fakeSysroot, { recursive: true });

  const recorder = put('recorder', `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('-E')) {
  console.log('#define OPENSSL_VERSION_MAJOR 3');
} else if (args.includes('--package')) {
  const out = args[args.indexOf('-o') + 1];
  fs.writeFileSync(out.replace(/libstdx\\.(.*)\\.(dylib|so)$/, 'stdx.aspect_cj.plugins.$1.cjo'), 'plugin');
} else if (args.includes('-c')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, '');
} else if (args.includes('-shared')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, '');
  fs.appendFileSync('links', JSON.stringify(args) + '\\n');
} else if (args[0] === 'rcs') {
  fs.mkdirSync(path.dirname(args[1]), { recursive: true });
  fs.writeFileSync(args[1], '!<arch>\\n');
}
`, 0o755);

  const clangDriver = ['clang-19', 'clang-18', 'clang'].find(
    bin => spawnSync(bin, ['--version'], { stdio: 'ignore' }).status === 0,
  );
  const llvmAr = path.join(sdk, 'third_party/llvm/bin/llvm-ar');
  const archive = '!<arch>\n';
  const linksFile = path.join(cwd, 'links');
  const clearLinks = () => fs.rmSync(linksFile, { force: true });
  const readLinks = () => fs.readFileSync(linksFile, 'utf8').trim().split('\n').map(JSON.parse);

  const putCore = tuple => put(`build-script-cache/native/${tuple}/static/libcangjie-cjsyntax.a`, archive);

  const baseEnv = {
    ...process.env,
    STDX_CC: recorder,
    STDX_CXX: recorder,
    CJPM_CJC: recorder,
    CJPM_SDK_ROOT: cwd,
    STDX_TARGET_DIR: 'out',
    STDX_SYSROOT: fakeSysroot,
    STDX_DARWIN_RT: fakeRt,
    OPENSSL_INCLUDE_DIR: opensslDir,
    STDX_ZLIB_SOURCE_DIR: zlibDir,
  };

  for (const [target, tuple, arch] of [
    ['aarch64-apple-darwin', 'darwin_aarch64_cjnative', 'arm64'],
    ['x86_64-apple-darwin', 'darwin_x86_64_cjnative', 'x86_64'],
  ]) {
    const preEnv = { ...baseEnv, STDX_TARGET: target, STDX_AR: recorder, STDX_NATIVE_ONLY: '1', STDX_DARWIN_LD: fakeLld };
    clearLinks();
    execFileSync(hook, ['pre-build'], { cwd, env: preEnv });
    const sharedLinks = readLinks();
    assert.equal(sharedLinks.length, 4);
    for (const args of sharedLinks) {
      const fuseLd = args.indexOf('-fuse-ld=lld');
      const ldPath = args.indexOf('--ld-path=' + fakeLld);
      assert.ok(fuseLd >= 0, `${target} pre-build missing -fuse-ld=lld`);
      assert.ok(ldPath > fuseLd, `${target} pre-build must emit -fuse-ld=lld before --ld-path`);
    }

    put(`runtime/lib/${tuple}/libcangjie-runtime.dylib`);
    put(`lib/${tuple}/cjstart.o`);
    put(`out/${target}/release/stdx/libstdx.syntax.a`, archive);
    const postEnv = { ...baseEnv, STDX_TARGET: target, STDX_AR: llvmAr, STDX_NATIVE_ONLY: '0', STDX_DARWIN_LD: fakeLld };
    clearLinks();
    putCore(tuple);
    execFileSync(hook, ['post-build'], { cwd, env: postEnv });
    const pkgLinks = readLinks();
    assert.equal(pkgLinks.length, 1);
    {
      const args = pkgLinks[0];
      const fuseLd = args.indexOf('-fuse-ld=lld');
      const ldPath = args.indexOf('--ld-path=' + fakeLld);
      assert.ok(fuseLd >= 0, `${target} post-build missing -fuse-ld=lld`);
      assert.ok(ldPath > fuseLd, `${target} post-build must emit -fuse-ld=lld before --ld-path`);
    }

    if (clangDriver) {
      for (const [phase, args] of [['linkShared', sharedLinks[0]], ['linkPackage', pkgLinks[0]]]) {
        const probe = spawnSync(clangDriver, ['-###', ...args], {
          cwd,
          env: { ...process.env, MACOSX_DEPLOYMENT_TARGET: '12.0' },
          encoding: 'utf8',
        });
        assert.equal(probe.status, 0, `${target} ${phase} clang -### failed: ${probe.stderr}`);
        assert.match(probe.stderr, new RegExp(`"${fakeLld.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}"`));
        assert.match(probe.stderr, new RegExp(`"-arch" "${arch}"`));
        assert.match(probe.stderr, /"-platform_version" "macos" "12\.0\.0" "12\.0\.0"/);
        assert.doesNotMatch(probe.stderr, /"-macosx_version_min"/);
      }
    }
  }

  // Non-lld Darwin linker (even under a directory containing "lld"): keep --ld-path without -fuse-ld=lld.
  clearLinks();
  execFileSync(hook, ['pre-build'], {
    cwd,
    env: { ...baseEnv, STDX_TARGET: 'aarch64-apple-darwin', STDX_AR: recorder, STDX_NATIVE_ONLY: '1', STDX_DARWIN_LD: fakeNonLld },
  });
  for (const args of readLinks()) {
    assert.ok(args.includes('--ld-path=' + fakeNonLld));
    assert.ok(!args.includes('-fuse-ld=lld'));
  }
  clearLinks();
  putCore('darwin_aarch64_cjnative');
  execFileSync(hook, ['post-build'], {
    cwd,
    env: { ...baseEnv, STDX_TARGET: 'aarch64-apple-darwin', STDX_AR: llvmAr, STDX_NATIVE_ONLY: '0', STDX_DARWIN_LD: fakeNonLld },
  });
  for (const args of readLinks()) {
    assert.ok(args.includes('--ld-path=' + fakeNonLld));
    assert.ok(!args.includes('-fuse-ld=lld'));
  }

  // Unset STDX_DARWIN_LD: neither flag is emitted.
  const noLdEnv = { ...baseEnv, STDX_TARGET: 'aarch64-apple-darwin', STDX_AR: recorder, STDX_NATIVE_ONLY: '1' };
  delete noLdEnv.STDX_DARWIN_LD;
  clearLinks();
  execFileSync(hook, ['pre-build'], { cwd, env: noLdEnv });
  for (const args of readLinks()) {
    assert.ok(!args.some(a => a === '-fuse-ld=lld' || a.startsWith('--ld-path=')));
  }
});

test('Wasm builds select syntax sources and compile WASI HTTP directly from read-only sources', {
  skip: process.platform !== 'linux' || !sdk,
}, async t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-wasm-syntax-'));
  const http = path.join(cwd, 'src/wasi/net/http');
  let external;
  t.after(() => {
    if (fs.existsSync(http)) fs.chmodSync(http, 0o755);
    if (external) fs.rmSync(external, { recursive: true, force: true });
    fs.rmSync(cwd, { recursive: true, force: true });
  });
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  const repoSrc = fileURLToPath(new URL('../../src', import.meta.url));
  fs.cpSync(repoSrc, path.join(cwd, 'src'), { recursive: true,
    filter: file => file !== path.join(repoSrc, 'wasi/net/http') });
  // Put the client on another filesystem when tmpfs is available.
  if (fs.existsSync('/dev/shm') && fs.statSync('/dev/shm').dev !== fs.statSync(cwd).dev) {
    external = fs.mkdtempSync('/dev/shm/stdx-http-');
    fs.symlinkSync(external, http);
    assert.notEqual(fs.statSync(http).dev, fs.statSync(cwd).dev);
  } else {
    fs.mkdirSync(http);
  }
  const client = path.join(http, 'client.cj');
  fs.copyFileSync(path.join(repoSrc, 'wasi/net/http/client.cj'), client);
  fs.chmodSync(client, 0o444);
  fs.chmodSync(http, 0o555);
  fs.mkdirSync(path.join(cwd, 'build/packages'), { recursive: true });
  fs.writeFileSync(path.join(cwd, 'build/packages/.gitignore'), '*\n!.gitignore\n');
  fs.cpSync(path.join(path.dirname(source), 'build/cfg'), path.join(cwd, 'build/cfg'), { recursive: true });
  fs.writeFileSync(path.join(cwd, 'cjpm.toml'), `[package]
compile-option = "-Woff=unused"
[package.package-configuration."stdx.encoding.json"]
compile-option = "--mock=off"
[target.wasm32-wasip2]
compile-option = "--cfg build/cfg/wasm"
[target.wasm32-wasip3]
compile-option = "--cfg build/cfg/wasm"
`);

  const fakeSdk = path.join(cwd, 'sdk');
  fs.mkdirSync(fakeSdk, { recursive: true });

  const opensslDir = path.join(cwd, 'openssl/include');
  fs.mkdirSync(path.join(opensslDir, 'openssl'), { recursive: true });
  fs.writeFileSync(path.join(opensslDir, 'openssl/opensslv.h'), '#define OPENSSL_VERSION_MAJOR 3\n');
  const zlibDir = path.join(cwd, 'zlib');
  fs.mkdirSync(zlibDir, { recursive: true });
  const zlibFiles = ['zlib.h', 'zconf.h', ...['adler32', 'compress', 'crc32', 'deflate', 'gzclose', 'gzlib',
    'gzread', 'gzwrite', 'infback', 'inffast', 'inflate', 'inftrees', 'trees', 'uncompr', 'zutil'].map(n => `${n}.c`)];
  for (const name of zlibFiles) fs.writeFileSync(path.join(zlibDir, name), '');

  const recorder = path.join(cwd, 'recorder');
  fs.writeFileSync(recorder, `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
if (args.includes('--output-type=staticlib')) {
  fs.writeFileSync('http-compile', JSON.stringify(args));
  const out = args[args.indexOf('-o') + 1];
  fs.writeFileSync(out, '!<arch>\\n');
  fs.writeFileSync(path.join(path.dirname(out), 'stdx.net.http.cjo'), 'http');
} else if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('-E')) {
  console.log('#define OPENSSL_VERSION_MAJOR 3');
} else if (args.includes('-c') || args.includes('-shared')) {
  if (args.includes('-c') && args.some(arg => arg.endsWith('/net/http/http.c'))) {
    fs.appendFileSync('http-bindings', args[args.indexOf('-c') + 1] + '\\n');
  }
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, '');
} else if (args[0] === 'rcs') {
  fs.mkdirSync(path.dirname(args[1]), { recursive: true });
  fs.writeFileSync(args[1], '!<arch>\\n');
}
`, { mode: 0o755 });

  const baseEnv = {
    ...process.env,
    // The stub SDK provides cjsyntax here.
    CJCJ_SYNTAXCORE_SRC: undefined,
    CJPM_SDK_ROOT: fakeSdk,
    STDX_CC: recorder,
    STDX_CXX: recorder,
    STDX_AR: recorder,
    STDX_NATIVE_ONLY: '0',
    OPENSSL_INCLUDE_DIR: opensslDir,
    STDX_ZLIB_SOURCE_DIR: zlibDir,
  };

  const syntaxDir = path.join(cwd, 'build/packages/syntax');
  const wasmTuples = [
    ['wasm32-wasi', 'wasm32_wasi_cjnative'],
    ['wasm32-wasip2', 'wasm32_wasip2_cjnative'],
    ['wasm32-wasip3', 'wasm32_wasip3_cjnative'],
    ['wasm32-js', 'wasm32_js_cjnative'],
  ];

  // Without modules/<tuple>/std/std.ast.cjo, wasm targets omit syntax while keeping other packages.
  for (const [target, tuple] of wasmTuples) {
    const bindings = path.join(cwd, 'http-bindings');
    fs.rmSync(bindings, { force: true });
    execFileSync(hook, ['pre-build'], { cwd, env: { ...baseEnv, STDX_TARGET: target } });
    assert.ok(!fs.existsSync(syntaxDir), `${target} must omit build/packages/syntax without std.ast.cjo`);
    assert.ok(fs.existsSync(path.join(cwd, 'build/packages/encoding/json')),
      `${target} must still stage encoding/json`);
    assert.ok(!fs.existsSync(path.join(cwd, 'build/packages/net/http')), `${target} must not stage HTTP sources`);
    if (target === 'wasm32-wasip2' || target === 'wasm32-wasip3') {
      assert.equal(fs.readFileSync(bindings, 'utf8'), `src/${target.split('-')[1]}/net/http/http.c\n`);
      const triple = target.replace('wasm32-', 'wasm32-unknown-');
      const compiled = path.join('out', triple, 'release/stdx');
      fs.mkdirSync(path.join(cwd, compiled), { recursive: true });
      const llvm = path.join(sdk, 'third_party/llvm/bin');
      const env = { ...baseEnv, STDX_TARGET: target, STDX_TARGET_DIR: 'out', CJPM_CJC: recorder,
        STDX_AR: path.join(llvm, 'llvm-ar') };
      execFileSync(hook, ['post-build'], { cwd, env });
      const args = JSON.parse(fs.readFileSync(path.join(cwd, 'http-compile')));
      assert.ok(args.includes(`--target=${target}`));
      assert.equal(args[args.indexOf('--import-path') + 1], compiled);
      const inputs = args.filter(arg => arg.endsWith('.cj'));
      assert.ok(inputs.includes('src/wasi/net/http/client.cj'));
      assert.equal(inputs.filter(file => file.startsWith('src/stdx/net/http/')).length, 10);
      assert.ok(fs.existsSync(path.join(cwd, 'out', tuple, 'static/stdx/libstdx.net.http.a')));
      await t.test(`${target} HTTP matches leaf package exports`, {
        skip: !fs.existsSync(path.join(sdk, 'modules', tuple, 'std/std.core.cjo')),
      }, () => {
        const cjc = path.join(sdk, 'bin/cjc');
        const flags = [`--target=${target}`, '--output-type=staticlib', '--no-sub-pkg', '--cfg', 'build/cfg/wasm'];
        execFileSync(cjc, [...flags, '-p', 'src/stdx/encoding/url', '-o', `${compiled}/libstdx.encoding.url.a`], { cwd });
        execFileSync(hook, ['post-build'], { cwd, env: { ...env, CJPM_SDK_ROOT: sdk, CJPM_CJC: cjc } });
        const reference = fs.mkdtempSync(path.join(cwd, 'leaf-'));
        execFileSync(cjc, [...flags, '--import-path', compiled, ...inputs, '-o', `${reference}/libstdx.net.http.a`],
          { cwd, stdio: 'pipe' });
        const symbols = dir => new Set(execFileSync(path.join(llvm, 'llvm-nm'),
          ['--extern-only', '--defined-only', '-j', `${dir}/libstdx.net.http.a`], { cwd, encoding: 'utf8' })
          .split('\n').filter(s => s && !s.endsWith(':')));
        const size = dir => fs.statSync(path.resolve(cwd, dir, 'stdx.net.http.cjo')).size;
        const actual = symbols(compiled);
        const expected = symbols(reference);
        t.diagnostic(`${target}: ${size(compiled)}/${size(reference)} interface bytes, ${actual.size}/${expected.size} exports`);
        assert.ok(![...actual].some(s => s.includes('isHttp11')), 'internal isHttp11 must not be exported');
        assert.deepEqual(actual, expected);
        // The fixture's native archive is empty, so staging must preserve exactly this set.
        assert.deepEqual(symbols(`out/${tuple}/static/stdx`), expected);
        assert.equal(size(compiled), size(reference));
      });
      // The hook reads its parent argv; only the stage name is passed to the hook itself.
      const recordAt = (base, ...options) => {
        const dir = path.join(base, triple, options.includes('--mock') ? 'mock' : '',
          options.includes('-g') ? 'debug' : 'release', 'stdx');
        fs.mkdirSync(path.join(cwd, dir), { recursive: true });
        execFileSync(process.execPath, ['-e', `require('node:child_process').execFileSync('./hook', ['post-build'])`,
          '--', 'build', '--target-dir', base, ...options], {
          cwd, env: { ...env, STDX_TARGET_DIR: undefined, CJPM_TARGET_DIR: undefined }, argv0: 'cjpm',
        });
        return JSON.parse(fs.readFileSync(path.join(cwd, 'http-compile')));
      };
      const record = (...options) => recordAt('out', ...options);
      await t.test(`${target} HTTP preserves a target directory named mock`, () => {
        for (const base of ['target', 'target/mock']) {
          const argv = recordAt(base, '--mock');
          const dir = path.join(base, triple, 'mock/release/stdx');
          assert.equal(argv[argv.indexOf('--import-path') + 1], dir);
          assert.equal(argv[argv.indexOf('-o') + 1], path.join(dir, 'libstdx.net.http.a'));
          assert.ok(fs.existsSync(path.join(cwd, base, 'mock', tuple, 'static/stdx/libstdx.net.http.a')));
        }
      });
      await t.test(`${target} HTTP ignores --test in cjpm compile overrides`, () => {
        assert.deepEqual(record('--override-compile-option=--test'), args);
        assert.deepEqual(record('--override-compile-option', '-O2 --test --mock=off'),
          record('--override-compile-option', '-O2 --mock=off'));
      });
      await t.test(`${target} HTTP inherits cjpm compile options`, () => {
        const flags = argv => argv.filter(a => /^(-O|-g|--mock|--coverage)/.test(a)).sort();
        assert.deepEqual(flags(args), []);
        assert.deepEqual(flags(record('--opt-level', '2', '--coverage')), ['--coverage', '-O2']);
        const optimized = record('--opt-level', '2', '--mock', '--coverage');
        assert.deepEqual(flags(optimized), ['--coverage', '--mock=on', '-O2']);
        assert.ok(optimized.includes('-Woff=unused'));
        assert.equal(optimized[optimized.indexOf('--cfg') + 1], 'build/cfg/wasm');
        for (const level of ['0', '1', '3', 's', 'z']) {
          const debug = record('-g', `--opt-level=${level}`, '--override-compile-option',
            '-O2 --mock=runtime-error --import-path "extra modules"');
          assert.deepEqual(flags(debug), ['--mock=runtime-error', `-O${level}`, '-g']);
          assert.ok(debug.includes('extra modules'));
        }
        assert.deepEqual(flags(record('--override-compile-option=--mock=off -Os')), ['--mock=off', '-Os']);
        assert.deepEqual(flags(record('--override-compile-option', '--mock=off')), ['--mock=off']);
        assert.deepEqual(flags(record('--mock=runtime-error')), ['--mock=runtime-error']);
      });
      execFileSync(hook, ['pre-clean'], { cwd, env: baseEnv });
      assert.deepEqual(fs.readdirSync(path.join(cwd, 'build/packages')), ['.gitignore']);
      assert.deepEqual(fs.readFileSync(client), fs.readFileSync(path.join(repoSrc, 'wasi/net/http/client.cj')));
      assert.equal(fs.statSync(client).mode & 0o777, 0o444);
    } else {
      assert.ok(!fs.existsSync(bindings), `${target} must omit WASI HTTP`);
    }
  }

  // Native targets always stage syntax regardless of wasm std.ast.cjo.
  const provideCore = tuple => {
    for (const [file, data] of [[`modules/${tuple}/cjsyntax.cjo`, 'core'], [`lib/${tuple}/libcangjie-cjsyntax.a`, '!<arch>\n']]) {
      fs.mkdirSync(path.dirname(path.join(fakeSdk, file)), { recursive: true });
      fs.writeFileSync(path.join(fakeSdk, file), data);
    }
  };
  provideCore('linux_x86_64_cjnative');
  execFileSync(hook, ['pre-build'], { cwd, env: { ...baseEnv, STDX_TARGET: 'x86_64-unknown-linux-gnu' } });
  assert.ok(fs.existsSync(syntaxDir), 'native linux must stage build/packages/syntax');
  const nativeFiles = fs.readdirSync(syntaxDir);
  assert.ok(nativeFiles.includes('parser_fs.cj'));
  assert.ok(!nativeFiles.includes('parser_fs_wasmjs.cj'));

  // With modules/<tuple>/std/std.ast.cjo present, all wasm targets stage syntax with target parser_fs.
  for (const [target, tuple] of wasmTuples) {
    const astCjo = path.join(fakeSdk, 'modules', tuple, 'std', 'std.ast.cjo');
    fs.mkdirSync(path.dirname(astCjo), { recursive: true });
    fs.writeFileSync(astCjo, '');
    provideCore(tuple);
    execFileSync(hook, ['pre-build'], { cwd, env: { ...baseEnv, STDX_TARGET: target } });
    assert.ok(fs.existsSync(syntaxDir), `${target} must stage build/packages/syntax when std.ast.cjo exists`);
    const files = fs.readdirSync(syntaxDir);
    assert.ok(files.includes('parser.cj'), `${target} missing parser.cj`);
    if (target === 'wasm32-js') {
      assert.ok(files.includes('parser_fs_wasmjs.cj'), 'wasm32-js missing parser_fs_wasmjs.cj');
      assert.ok(!files.includes('parser_fs.cj'), 'wasm32-js must exclude parser_fs.cj');
      assert.ok(!fs.existsSync(path.join(cwd, 'build/packages/compress/tar_gzip.cj')),
        'wasm32-js must still exclude tar_gzip.cj');
    } else {
      assert.ok(files.includes('parser_fs.cj'), `${target} missing parser_fs.cj`);
      assert.ok(!files.includes('parser_fs_wasmjs.cj'), `${target} must exclude parser_fs_wasmjs.cj`);
    }
  }
});

test('openssl header detection accepts OpenSSL 3+ majors and rejects older majors', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-openssl-major-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  fs.mkdirSync(path.join(cwd, 'src'), { recursive: true });
  const opensslDir = path.join(cwd, 'openssl/include');
  fs.mkdirSync(path.join(opensslDir, 'openssl'), { recursive: true });
  const zlibDir = path.join(cwd, 'zlib');
  fs.mkdirSync(zlibDir, { recursive: true });
  for (const name of ['zlib.h', 'zconf.h', ...['adler32', 'compress', 'crc32', 'deflate', 'gzclose', 'gzlib',
    'gzread', 'gzwrite', 'infback', 'inffast', 'inflate', 'inftrees', 'trees', 'uncompr', 'zutil'].map(n => `${n}.c`)]) {
    fs.writeFileSync(path.join(zlibDir, name), '');
  }

  const recorder = path.join(cwd, 'recorder');
  fs.writeFileSync(recorder, `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('-E')) {
  const header = args[args.length - 1];
  console.log(fs.readFileSync(header, 'utf8'));
} else if (args.includes('-c') || args.includes('-shared')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, '');
} else if (args[0] === 'rcs') {
  fs.mkdirSync(path.dirname(args[1]), { recursive: true });
  fs.writeFileSync(args[1], '!<arch>\\n');
}
`, { mode: 0o755 });

  const env = {
    ...process.env,
    CJPM_SDK_ROOT: cwd,
    STDX_CC: recorder,
    STDX_CXX: recorder,
    STDX_AR: recorder,
    STDX_NATIVE_ONLY: '1',
    STDX_TARGET: 'x86_64-w64-mingw32',
    OPENSSL_INCLUDE_DIR: opensslDir,
    STDX_ZLIB_SOURCE_DIR: zlibDir,
  };

  for (const major of [1, 2]) {
    fs.writeFileSync(path.join(opensslDir, 'openssl/opensslv.h'), `#define OPENSSL_VERSION_MAJOR ${major}\n`);
    const result = spawnSync(hook, ['pre-build'], { cwd, env, encoding: 'utf8' });
    assert.equal(result.status, 1, `OpenSSL major ${major} must be rejected`);
    assert.match(result.stderr, /OpenSSL 3\+ headers were not found/);
  }
  for (const major of [3, 4, 5]) {
    fs.writeFileSync(path.join(opensslDir, 'openssl/opensslv.h'), `#define OPENSSL_VERSION_MAJOR ${major}\n`);
    const result = spawnSync(hook, ['pre-build'], { cwd, env, encoding: 'utf8' });
    assert.equal(result.status, 0, `OpenSSL major ${major} must be accepted: ${result.stderr}`);
    assert.match(result.stdout, /stdx native: OpenSSL 3\+ headers in /);
  }
});

test('aspect plugin cross-compilation prioritizes host macro dir and sets target link options', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-aspect-plugins-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  function put(file, data = '', mode = 0o644) {
    const dest = path.join(cwd, file);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, data, { mode });
    return dest;
  }

  const recorder = put('recorder', `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('--package')) {
  fs.appendFileSync('cjc-calls', JSON.stringify(args) + '\\n');
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, 'plugin-lib');
  fs.writeFileSync(out.replace(/libstdx\\.(.*)\\.(dylib|so|dll)$/, 'stdx.aspect_cj.plugins.$1.cjo'), 'plugin-cjo');
} else if (args.includes('-shared')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, 'shared-lib');
}
`, 0o755);

  const llvmAr = path.join(sdk, 'third_party/llvm/bin/llvm-ar');
  const archive = '!<arch>\n';
  const openssl = ['cangjie-dynamicLoader-opensslFFI', 'stdx.crypto.keysFFI', 'stdx.crypto.x509FFI', 'stdx.net.tlsFFI'];
  const allFfi = [...openssl, ...['compress.tar', 'compress.zlib', 'encoding.json', 'encoding.json.stream']
    .map(n => `stdx.${n}FFI`)];

  function setupNative(tuple, suffix, includeFuzz = true) {
    const dir = `build-script-cache/native/${tuple}`;
    for (const name of openssl) {
      put(`${dir}/static-strong/lib${name}.a`, archive);
      put(`${dir}/dynamic/lib${name}${suffix}`, '');
    }
    for (const name of [...allFfi, ...(includeFuzz ? ['stdx.fuzzFFI'] : [])]) {
      put(`${dir}/static/lib${name}.a`, archive);
    }
  }

  const baseEnv = {
    ...process.env,
    STDX_CC: recorder,
    STDX_CXX: recorder,
    CJPM_CJC: recorder,
    CJPM_SDK_ROOT: cwd,
    STDX_TARGET_DIR: 'out',
    STDX_NATIVE_ONLY: '0',
    STDX_AR: llvmAr,
  };
  const callsFile = path.join(cwd, 'cjc-calls');
  const readCalls = () => fs.readFileSync(callsFile, 'utf8').trim().split('\n').map(JSON.parse);

  // 1. Darwin cross with host macro directory present.
  const darwinTuple = 'darwin_aarch64_cjnative';
  setupNative(darwinTuple, '.dylib');
  put(`runtime/lib/${darwinTuple}/libcangjie-runtime.dylib`);
  put('out/aarch64-apple-darwin/release/stdx/libstdx.chir.a', archive);
  put('out/release/stdx/lib-macro_stdx.plugin.so', 'host-macro');
  execFileSync(hook, ['post-build'], { cwd, env: { ...baseEnv, STDX_TARGET: 'aarch64-apple-darwin' } });
  const darwinCalls = readCalls();
  assert.equal(darwinCalls.length, 2);
  for (const [idx, name] of ['collect_aspects', 'weave_aspects'].entries()) {
    const args = darwinCalls[idx];
    const importPaths = [];
    for (let i = 0; i < args.length; i++) {
      if (args[i] === '--import-path') importPaths.push(args[i + 1]);
    }
    assert.deepEqual(importPaths, ['out/release/stdx', `out/${darwinTuple}/dynamic/stdx`]);
    assert.ok(args.includes('--target=aarch64-apple-darwin'));
    const linkOptIdx = args.indexOf('--link-options');
    assert.ok(linkOptIdx >= 0, 'darwin aspect plugin must pass --link-options');
    assert.equal(args[linkOptIdx + 1], `-install_name @rpath/libstdx.${name}.dylib -rpath @loader_path`);
  }

  // 2. Native Linux: no duplicate host import path, sets $ORIGIN DT_RPATH.
  fs.rmSync(callsFile, { force: true });
  const linuxTuple = 'linux_x86_64_cjnative';
  setupNative(linuxTuple, '.so');
  put(`runtime/lib/${linuxTuple}/libcangjie-runtime.so`);
  put('out/release/stdx/libstdx.chir.a', archive);
  fs.unlinkSync(path.join(cwd, 'out/release/stdx/lib-macro_stdx.plugin.so'));
  execFileSync(hook, ['post-build'], { cwd, env: { ...baseEnv, STDX_TARGET: 'x86_64-unknown-linux-gnu' } });
  const linuxCalls = readCalls();
  assert.equal(linuxCalls.length, 2);
  for (const args of linuxCalls) {
    const importPaths = [];
    for (let i = 0; i < args.length; i++) {
      if (args[i] === '--import-path') importPaths.push(args[i + 1]);
    }
    assert.deepEqual(importPaths, [`out/${linuxTuple}/dynamic/stdx`]);
    assert.ok(!args.some(a => a.startsWith('--target=')));
    const linkOptIdx = args.indexOf('--link-options');
    assert.ok(linkOptIdx >= 0, 'linux aspect plugin must pass --link-options');
    assert.equal(args[linkOptIdx + 1], '--disable-new-dtags -rpath $ORIGIN');
  }

  // 3. Windows: deterministic timestamp flag on aspect plugins.
  fs.rmSync(callsFile, { force: true });
  const winTuple = 'windows_x86_64_cjnative';
  setupNative(winTuple, '.dll', false);
  put(`runtime/lib/${winTuple}/libcangjie-runtime.dll`);
  put('out/x86_64-w64-mingw32/release/stdx/libstdx.chir.a', archive);
  execFileSync(hook, ['post-build'], { cwd, env: { ...baseEnv, STDX_TARGET: 'x86_64-w64-mingw32' } });
  const winCalls = readCalls();
  assert.equal(winCalls.length, 2);
  for (const args of winCalls) {
    const linkOptIdx = args.indexOf('--link-options');
    assert.ok(linkOptIdx >= 0, 'windows aspect plugin must pass --link-options');
    assert.equal(args[linkOptIdx + 1], '--no-insert-timestamp');
  }
});

test('windows shared links pass DLL entry point, export-all-symbols, no-insert-timestamp, and static pthread', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-win-link-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  function put(file, data = '', mode = 0o644) {
    const dest = path.join(cwd, file);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, data, { mode });
    return dest;
  }

  fs.mkdirSync(path.join(cwd, 'src'), { recursive: true });
  const opensslDir = path.join(cwd, 'openssl/include');
  put('openssl/include/openssl/opensslv.h', '#define OPENSSL_VERSION_MAJOR 4\n');
  const zlibDir = path.join(cwd, 'zlib');
  for (const name of ['zlib.h', 'zconf.h', ...['adler32', 'compress', 'crc32', 'deflate', 'gzclose', 'gzlib',
    'gzread', 'gzwrite', 'infback', 'inffast', 'inflate', 'inftrees', 'trees', 'uncompr', 'zutil'].map(n => `${n}.c`)]) {
    put(`zlib/${name}`, '');
  }

  const recorder = put('recorder', `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('-E')) {
  console.log('#define OPENSSL_VERSION_MAJOR 4');
} else if (args.includes('--package')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out.replace(/libstdx\\.(.*)\\.dll$/, 'stdx.aspect_cj.plugins.$1.cjo'), 'plugin');
} else if (args.includes('-c')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, '');
} else if (args.includes('-shared')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, '');
  fs.appendFileSync('links', JSON.stringify(args) + '\\n');
} else if (args[0] === 'rcs') {
  fs.mkdirSync(path.dirname(args[1]), { recursive: true });
  fs.writeFileSync(args[1], '!<arch>\\n');
}
`, 0o755);

  const tuple = 'windows_x86_64_cjnative';
  const linksFile = path.join(cwd, 'links');
  const readLinks = () => fs.readFileSync(linksFile, 'utf8').trim().split('\n').map(JSON.parse);
  const env = {
    ...process.env,
    CJPM_SDK_ROOT: cwd,
    CJPM_CJC: recorder,
    STDX_CC: recorder,
    STDX_CXX: recorder,
    STDX_AR: recorder,
    STDX_TARGET: 'x86_64-w64-mingw32',
    STDX_TARGET_DIR: 'out',
    STDX_NATIVE_ONLY: '1',
    OPENSSL_INCLUDE_DIR: opensslDir,
    STDX_ZLIB_SOURCE_DIR: zlibDir,
  };

  execFileSync(hook, ['pre-build'], { cwd, env });
  const ffiLinks = readLinks();
  assert.equal(ffiLinks.length, 4);
  for (const args of ffiLinks) {
    assert.ok(args.includes('-Wl,--export-all-symbols'));
    assert.ok(args.includes('-Wl,--no-insert-timestamp'));
    assert.ok(args.includes('-lpthread'));
    const bstatic = args.indexOf('-Wl,-Bstatic');
    const pthread = args.indexOf('-lpthread');
    const bdynamic = args.indexOf('-Wl,-Bdynamic');
    assert.ok(bstatic >= 0 && pthread === bstatic + 1 && bdynamic === pthread + 1,
      'expected -Wl,-Bstatic -lpthread -Wl,-Bdynamic in Windows FFI link');
  }

  fs.unlinkSync(linksFile);
  put(`runtime/lib/${tuple}/libcangjie-runtime.dll`);
  put('out/x86_64-w64-mingw32/release/stdx/libstdx.encoding.a', '!<arch>\n');
  const postEnv = {
    ...env,
    STDX_NATIVE_ONLY: '0',
    STDX_AR: path.join(sdk, 'third_party/llvm/bin/llvm-ar'),
  };
  execFileSync(hook, ['post-build'], { cwd, env: postEnv });
  const pkgLinks = readLinks();
  assert.equal(pkgLinks.length, 1);
  const args = pkgLinks[0];
  assert.ok(args.includes(`${cwd}/lib/${tuple}/cjstart.o`));
  assert.ok(args.includes(`${cwd}/lib/${tuple}/cjstartdllentry.o`));
  assert.ok(args.includes('-Wl,-e,__CJ_DllMainCRTStartupV1'));
  assert.ok(args.includes('-Wl,--export-all-symbols'));
  assert.ok(args.includes('-Wl,--no-insert-timestamp'));
  assert.ok(args.includes('-lcrypt32'));
  assert.ok(args.includes('-lws2_32'));
  const bstatic = args.indexOf('-Wl,-Bstatic');
  const pthread = args.indexOf('-lpthread');
  const bdynamic = args.indexOf('-Wl,-Bdynamic');
  assert.ok(bstatic >= 0 && pthread === bstatic + 1 && bdynamic === pthread + 1,
    'expected -Wl,-Bstatic -lpthread -Wl,-Bdynamic in Windows package link');

  fs.unlinkSync(linksFile);
  const core = `build-script-cache/native/${tuple}/static/libcangjie-cjsyntax.a`;
  put(core, '!<arch>\n');
  put('third_party/llvm/bin/llvm-nm', `#!${process.execPath}
if (process.argv.at(-1) !== '${core}') process.exit(1);
console.log('core.o:\\ncore_symbol');
`, 0o755);
  put('out/x86_64-w64-mingw32/release/stdx/libstdx.syntax.a', '!<arch>\n');
  execFileSync(hook, ['post-build'], { cwd, env: postEnv });
  const syntax = readLinks().find(args => args[args.indexOf('-o') + 1].endsWith('libstdx.syntax.dll'));
  assert.ok(syntax.includes(core));
  assert.ok(syntax.includes(`-Wl,@${core}.rsp`));
  assert.equal(fs.readFileSync(path.join(cwd, `${core}.rsp`), 'utf8'), '--exclude-symbols=core_symbol\n');
});

test('linux and darwin macro staging links relocatable DSOs with ORIGIN/loader_path rpaths and cjstart.o', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-macros-stage-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  function put(file, data = '', mode = 0o644) {
    const dest = path.join(cwd, file);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, data, { mode });
    return dest;
  }

  for (const rel of ['actors/macros', 'chir/to_string_macro', 'plugin']) {
    put(`src/stdx/${rel}/stub.cj`, '');
  }

  const recorder = put('recorder', `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('--package')) {
  fs.appendFileSync('events', JSON.stringify({ kind: 'cjc', args }) + '\\n');
  if (args.includes('--output-type=staticlib')) {
    const pkgDir = args[args.indexOf('--package') + 1];
    const outDir = args[args.indexOf('--output-dir') + 1];
    const pkg = 'stdx.' + pkgDir.replace(/^src\\/stdx\\//, '').replaceAll('/', '.');
    fs.mkdirSync(outDir, { recursive: true });
    fs.writeFileSync(path.join(outDir, 'lib' + pkg + '.a'), '!<arch>\\n');
  } else {
    const out = args[args.indexOf('-o') + 1];
    fs.mkdirSync(path.dirname(out), { recursive: true });
    fs.writeFileSync(out, 'plugin-dso');
    fs.writeFileSync(out.replace(/libstdx\\.(.*)\\.(dylib|so)$/, 'stdx.aspect_cj.plugins.$1.cjo'), 'plugin-cjo');
  }
} else if (args.includes('-shared')) {
  const out = args[args.indexOf('-o') + 1];
  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, 'relinked-dso:' + path.basename(out));
  fs.appendFileSync('events', JSON.stringify({ kind: 'cc', args }) + '\\n');
}
`, 0o755);

  const llvmAr = path.join(sdk, 'third_party/llvm/bin/llvm-ar');
  const archive = '!<arch>\n';
  const openssl = ['cangjie-dynamicLoader-opensslFFI', 'stdx.crypto.keysFFI', 'stdx.crypto.x509FFI', 'stdx.net.tlsFFI'];
  const allFfi = [...openssl, ...['compress.tar', 'compress.zlib', 'encoding.json', 'encoding.json.stream', 'fuzz']
    .map(n => `stdx.${n}FFI`)];
  const macros = ['stdx.actors.macros', 'stdx.chir.to_string_macro', 'stdx.plugin'];

  function setupNative(tuple, suffix) {
    const dir = `build-script-cache/native/${tuple}`;
    for (const name of openssl) {
      put(`${dir}/static-strong/lib${name}.a`, archive);
      put(`${dir}/dynamic/lib${name}${suffix}`, '');
    }
    for (const name of allFfi) put(`${dir}/static/lib${name}.a`, archive);
  }

  const eventsFile = path.join(cwd, 'events');
  const readEvents = () => fs.readFileSync(eventsFile, 'utf8').trim().split('\n').map(JSON.parse);
  const baseEnv = {
    ...process.env,
    CJPM_SDK_ROOT: cwd,
    CJPM_CJC: recorder,
    STDX_CC: recorder,
    STDX_CXX: recorder,
    STDX_AR: llvmAr,
    STDX_TARGET_DIR: 'out',
    STDX_NATIVE_ONLY: '0',
  };

  // 1. Native Linux macro staging.
  const linuxTuple = 'linux_x86_64_cjnative';
  setupNative(linuxTuple, '.so');
  put(`runtime/lib/${linuxTuple}/libcangjie-runtime.so`);
  put('out/release/stdx/libstdx.plugin.manager.a', archive);
  for (const pkg of macros) {
    put(`out/release/stdx/${pkg}.cjo`, 'cjo');
    put(`out/release/stdx/lib-macro_${pkg}.so`, 'raw-cjpm-macro');
  }
  execFileSync(hook, ['post-build'], { cwd, env: { ...baseEnv, STDX_TARGET: 'x86_64-unknown-linux-gnu' } });
  const linuxEvents = readEvents();
  const aspectIndices = linuxEvents
    .map((e, i) => (e.kind === 'cjc' && e.args.includes('--output-type=dylib') ? i : -1))
    .filter(i => i >= 0);
  const macroCompileIndices = linuxEvents
    .map((e, i) => (e.kind === 'cjc' && e.args.includes('--output-type=staticlib') ? i : -1))
    .filter(i => i >= 0);
  assert.equal(aspectIndices.length, 2);
  assert.equal(macroCompileIndices.length, 3);
  assert.ok(Math.max(...aspectIndices) < Math.min(...macroCompileIndices),
    'aspect plugins must build before macro relinking overwrites dynamic/stdx macros');

  const expectedRpath = `-Wl,-rpath,$ORIGIN/../../../../runtime/lib/${linuxTuple}:$ORIGIN/../../dynamic/stdx`;
  const linuxMacroLinks = linuxEvents.filter(
    e => e.kind === 'cc' && e.args[e.args.indexOf('-o') + 1].includes('lib-macro_'),
  );
  assert.equal(linuxMacroLinks.length, 3);
  for (const { args } of linuxMacroLinks) {
    assert.ok(args.includes(`${cwd}/lib/${linuxTuple}/cjstart.o`));
    assert.ok(args.includes('-Wl,--disable-new-dtags'));
    assert.ok(args.includes(expectedRpath), `expected ${expectedRpath} in ${JSON.stringify(args)}`);
    const rpathArgs = args.filter(a => a.startsWith('-Wl,-rpath,'));
    assert.deepEqual(rpathArgs, [expectedRpath]);
    assert.ok(!rpathArgs.some(a => a.includes(cwd)), 'macro RPATH must not contain build directory');
  }
  for (const variant of ['static', 'static-static-link-extern', 'dynamic']) {
    for (const pkg of macros) {
      const staged = fs.readFileSync(path.join(cwd, `out/${linuxTuple}/${variant}/stdx/lib-macro_${pkg}.so`), 'utf8');
      assert.equal(staged, `relinked-dso:lib-macro_${pkg}.so`);
    }
  }

  // 2. Darwin cross package + macro staging.
  fs.rmSync(eventsFile, { force: true });
  const darwinTuple = 'darwin_aarch64_cjnative';
  const fakeLld = put('bin/ld64.lld-19', '#!/bin/sh\nexit 0\n', 0o755);
  const fakeRt = put('libclang_rt.osx.a', archive);
  const fakeSysroot = path.join(cwd, 'MacOSX.sdk');
  fs.mkdirSync(fakeSysroot, { recursive: true });
  setupNative(darwinTuple, '.dylib');
  put(`runtime/lib/${darwinTuple}/libcangjie-runtime.dylib`);
  put(`lib/${darwinTuple}/cjstart.o`);
  put('out/aarch64-apple-darwin/release/stdx/libstdx.plugin.manager.a', archive);
  for (const pkg of macros) {
    put(`out/aarch64-apple-darwin/release/stdx/${pkg}.cjo`, 'cjo');
    put(`out/aarch64-apple-darwin/release/stdx/lib-macro_${pkg}.dylib`, 'raw-cjpm-darwin-macro');
  }
  execFileSync(hook, ['post-build'], {
    cwd,
    env: {
      ...baseEnv,
      STDX_TARGET: 'aarch64-apple-darwin',
      STDX_SYSROOT: fakeSysroot,
      STDX_DARWIN_LD: fakeLld,
      STDX_DARWIN_RT: fakeRt,
    },
  });
  const darwinEvents = readEvents();
  const darwinPkgLink = darwinEvents.find(
    e => e.kind === 'cc' && e.args[e.args.indexOf('-o') + 1].endsWith('libstdx.plugin.manager.dylib'),
  );
  assert.ok(darwinPkgLink, 'expected Darwin package link');
  assert.ok(darwinPkgLink.args.includes(`${cwd}/lib/${darwinTuple}/cjstart.o`),
    'Darwin linkPackage must include cjstart.o');

  const darwinMacroLinks = darwinEvents.filter(
    e => e.kind === 'cc' && e.args[e.args.indexOf('-o') + 1].includes('lib-macro_'),
  );
  assert.equal(darwinMacroLinks.length, 3);
  const clangDriver = ['clang-19', 'clang-18', 'clang'].find(
    bin => spawnSync(bin, ['--version'], { stdio: 'ignore' }).status === 0,
  );
  for (const { args } of darwinMacroLinks) {
    const base = path.basename(args[args.indexOf('-o') + 1]);
    assert.ok(args.includes(`${cwd}/lib/${darwinTuple}/cjstart.o`));
    assert.ok(args.includes(`-Wl,-install_name,@rpath/${base}`));
    assert.ok(args.includes(`-Wl,-rpath,@loader_path/../../../../runtime/lib/${darwinTuple}`));
    assert.ok(args.includes('-Wl,-rpath,@loader_path/../../dynamic/stdx'));
    assert.ok(args.includes('-Wl,-rpath,@loader_path'));
    const fuseLd = args.indexOf('-fuse-ld=lld');
    const ldPath = args.indexOf('--ld-path=' + fakeLld);
    assert.ok(fuseLd >= 0 && ldPath > fuseLd);
    assert.ok(args.includes(fakeRt));
    if (clangDriver) {
      const probe = spawnSync(clangDriver, ['-###', ...args], {
        cwd,
        env: { ...process.env, MACOSX_DEPLOYMENT_TARGET: '12.0' },
        encoding: 'utf8',
      });
      assert.equal(probe.status, 0, `darwin macro clang -### failed: ${probe.stderr}`);
      assert.match(probe.stderr, /"-install_name" "@rpath\/lib-macro_/);
    }
  }
  for (const variant of ['static', 'static-static-link-extern', 'dynamic']) {
    for (const pkg of macros) {
      const staged = fs.readFileSync(path.join(cwd, `out/${darwinTuple}/${variant}/stdx/lib-macro_${pkg}.dylib`),
        'utf8');
      assert.equal(staged, `relinked-dso:lib-macro_${pkg}.dylib`);
    }
  }
});

test('stdx.syntax takes cjsyntax from the SDK or from CJCJ_SYNTAXCORE_SRC and never builds without it', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-syntax-core-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });
  const put = (file, data = '') => {
    const dest = path.join(cwd, file);
    fs.mkdirSync(path.dirname(dest), { recursive: true });
    fs.writeFileSync(dest, data, { mode: 0o755 });
    return dest;
  };
  fs.cpSync(fileURLToPath(new URL('../../src', import.meta.url)), path.join(cwd, 'src'), { recursive: true });
  put('build/packages/.gitignore', '*\n!.gitignore\n');
  put('cjpm.toml', '[package]\n');
  for (const name of ['zlib.h', 'zconf.h', ...['adler32', 'compress', 'crc32', 'deflate', 'gzclose', 'gzlib',
    'gzread', 'gzwrite', 'infback', 'inffast', 'inflate', 'inftrees', 'trees', 'uncompr', 'zutil'].map(n => `${n}.c`)]) {
    put(`zlib/${name}`);
  }
  const recorder = put('recorder', `#!${process.execPath}
const fs = require('node:fs');
const path = require('node:path');
const args = process.argv.slice(2);
fs.appendFileSync('calls', JSON.stringify(args) + '\\n');
const write = (file, data) => {
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, data);
};
if (args[0] === '--version') {
  console.log('clang');
} else if (args[0] === 'rcs') {
  write(args[1], '!<arch>\\n');
} else if (args.includes('--package')) {
  const out = args[args.indexOf('--output-dir') + 1];
  write(path.join(out, args[args.indexOf('-o') + 1]), 'compiled archive');
  write(path.join(out, 'cjsyntax.cjo'), 'compiled interface');
} else {
  write(args[args.indexOf('-o') + 1], '');
}
`);
  for (const [target, tuple] of [
    ['wasm32-wasi', 'wasm32_wasi_cjnative'], ['wasm32-js', 'wasm32_js_cjnative'],
  ]) {
    put(`sdk/modules/${tuple}/std/std.ast.cjo`);
    const env = { ...process.env, CJPM_SDK_ROOT: path.join(cwd, 'sdk'), CJPM_CJC: recorder, STDX_CC: recorder, STDX_CXX: recorder,
      STDX_AR: recorder, STDX_ZLIB_SOURCE_DIR: path.join(cwd, 'zlib'), STDX_TARGET: target, STDX_NATIVE_ONLY: '0' };
    delete env.CJCJ_SYNTAXCORE_SRC;
    const run = extra => spawnSync(hook, ['pre-build'], { cwd, env: { ...env, ...extra }, encoding: 'utf8' });
    const declaration = path.join(cwd, 'build/modules/cjsyntax/cjsyntax.cjo');
    const archive = path.join(cwd, 'build-script-cache/native', tuple, 'static/libcangjie-cjsyntax.a');

    const missing = run({});
    assert.notEqual(missing.status, 0);
    assert.match(missing.stdout + missing.stderr, /stdx\.syntax requires cjsyntax/);
    assert.ok(!fs.existsSync(archive));

    const core = path.dirname(put('core/src/Parser.cj', 'package cjsyntax\n'));
    const built = run({ CJCJ_SYNTAXCORE_SRC: path.join(cwd, 'core') });
    assert.equal(built.status, 0, built.stdout + built.stderr);
    const calls = fs.readFileSync(path.join(cwd, 'calls'), 'utf8').trim().split('\n').map(JSON.parse);
    const compile = calls.findLast(args => args.includes('--package'));
    assert.equal(compile[compile.indexOf('--package') + 1], core);
    assert.ok(compile.includes(`--target=${target}`));
    assert.equal(fs.readFileSync(declaration, 'utf8'), 'compiled interface');
    assert.equal(fs.readFileSync(archive, 'utf8'), 'compiled archive');
    assert.match(built.stdout, /cjpm::link-lib=static=cangjie-cjsyntax/);
    assert.ok(fs.existsSync(path.join(cwd, 'build/packages/syntax/syntax_adapter.cj')));

    put(`sdk/modules/${tuple}/cjsyntax.cjo`, 'prebuilt interface');
    put(`sdk/lib/${tuple}/libcangjie-cjsyntax.a`, 'prebuilt archive');
    const prebuilt = run({});
    assert.equal(prebuilt.status, 0, prebuilt.stdout + prebuilt.stderr);
    assert.equal(fs.readFileSync(declaration, 'utf8'), 'prebuilt interface');
    assert.equal(fs.readFileSync(archive, 'utf8'), 'prebuilt archive');
  }
});
