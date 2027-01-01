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
}, t => {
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
  post();
  const links = fs.readFileSync(path.join(cwd, 'links'), 'utf8').trim().split('\n').map(JSON.parse);
  assert.equal(links.length, 3);
  for (const args of links) {
    const fuzz = args[args.indexOf('-o') + 1].endsWith('libstdx.fuzz.dylib');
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
  assert.equal(membersOf('syntax'), '');
  assert.equal(membersOf('chir'), '');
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
    put(`out/${target}/release/stdx/libstdx.syntax.a`, archive);
    const postEnv = { ...baseEnv, STDX_TARGET: target, STDX_AR: llvmAr, STDX_NATIVE_ONLY: '0', STDX_DARWIN_LD: fakeLld };
    clearLinks();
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

test('preparePackages includes syntax on all wasm targets and swaps parser_fs for wasm32-js', {
  skip: process.platform !== 'linux' || !sdk,
}, t => {
  const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'stdx-wasm-syntax-'));
  t.after(() => fs.rmSync(cwd, { recursive: true, force: true }));
  const hook = path.join(cwd, 'hook');
  execFileSync(path.join(sdk, 'bin/cjc'), [source, '-o', hook], { cwd });

  const repoSrc = fileURLToPath(new URL('../../src', import.meta.url));
  fs.cpSync(repoSrc, path.join(cwd, 'src'), { recursive: true });
  fs.mkdirSync(path.join(cwd, 'build/packages'), { recursive: true });
  fs.writeFileSync(path.join(cwd, 'build/packages/.gitignore'), '*\n!.gitignore\n');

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
if (args[0] === '--version') {
  console.log('clang');
} else if (args.includes('-E')) {
  console.log('#define OPENSSL_VERSION_MAJOR 3');
} else if (args.includes('-c') || args.includes('-shared')) {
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
    STDX_CC: recorder,
    STDX_CXX: recorder,
    STDX_AR: recorder,
    STDX_NATIVE_ONLY: '0',
    OPENSSL_INCLUDE_DIR: opensslDir,
    STDX_ZLIB_SOURCE_DIR: zlibDir,
  };

  const syntaxDir = path.join(cwd, 'build/packages/syntax');
  for (const target of ['wasm32-wasi', 'wasm32-wasip2', 'wasm32-wasip3', 'x86_64-unknown-linux-gnu']) {
    execFileSync(hook, ['pre-build'], { cwd, env: { ...baseEnv, STDX_TARGET: target } });
    assert.ok(fs.existsSync(syntaxDir), `${target} must stage build/packages/syntax`);
    const files = fs.readdirSync(syntaxDir);
    assert.ok(files.includes('parser.cj'), `${target} missing parser.cj`);
    assert.ok(files.includes('parser_fs.cj'), `${target} missing parser_fs.cj`);
    assert.ok(!files.includes('parser_fs_wasmjs.cj'), `${target} must exclude parser_fs_wasmjs.cj`);
  }

  execFileSync(hook, ['pre-build'], { cwd, env: { ...baseEnv, STDX_TARGET: 'wasm32-js' } });
  assert.ok(fs.existsSync(syntaxDir), 'wasm32-js must stage build/packages/syntax');
  const jsFiles = fs.readdirSync(syntaxDir);
  assert.ok(jsFiles.includes('parser.cj'), 'wasm32-js missing parser.cj');
  assert.ok(jsFiles.includes('parser_fs_wasmjs.cj'), 'wasm32-js missing parser_fs_wasmjs.cj');
  assert.ok(!jsFiles.includes('parser_fs.cj'), 'wasm32-js must exclude parser_fs.cj');
  assert.ok(!fs.existsSync(path.join(cwd, 'build/packages/compress/tar_gzip.cj')),
    'wasm32-js must still exclude tar_gzip.cj');
});
