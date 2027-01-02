// Compile with cjc --test build.cj tests/build/openssl_headers_test.cj.
import std.env.*
import std.fs.*
import std.unittest.*
import std.unittest.testmacro.*

@Test
func testOpenSSLVersionMacro(): Unit {
    let tools = Toolchain(Invocation(HOST_TRIPLE, "target", "release", false))
    let root = Directory.createTemp(getVariable("TMPDIR") ?? "/tmp")
    try {
        Directory.create(root.join("openssl"))
        let header = root.join("openssl/opensslv.h")
        for (major in [3, 4]) {
            File.writeTo(header, "# define\tOPENSSL_VERSION_MAJOR\t${major} /* release */\n".toArray())
            @Expect(hasSupportedOpenSSL(tools, root.toString()))
        }
        for (invalid in ["#define OPENSSL_VERSION_MAJOR  2", "// OPENSSL_VERSION_MAJOR  3",
            "#define NOT_OPENSSL_VERSION_MAJOR  3", "#if 0\n#define OPENSSL_VERSION_MAJOR  3\n#endif"]) {
            File.writeTo(header, (invalid + "\n").toArray())
            @Expect(!hasSupportedOpenSSL(tools, root.toString()))
        }
    } finally {
        remove(root, recursive: true)
    }
}
