package com.ricemath.linalgsmall;

import java.io.IOException;
import java.lang.foreign.SymbolLookup;
import java.nio.file.Files;
import java.nio.file.Path;

/** Load once. Only library symbols, never call buffers, survive a call. */
final class NativeLibrary {
    private NativeLibrary() {}

    static SymbolLookup load() {
        String name = System.mapLibraryName("ricemath_linalg_small_capi");
        var failure = new UnsatisfiedLinkError("Cannot load " + name
            + "; set -Dricemath.linalg-small.lib=/absolute/path/" + name
            + " or RICEMATH_LINALG_SMALL_LIB");
        String[] candidates = {System.getProperty("ricemath.linalg-small.lib"),
            System.getenv("RICEMATH_LINALG_SMALL_LIB")};
        for (String candidate : candidates) {
            if (candidate == null || candidate.isBlank()) continue;
            try {
                System.load(Path.of(candidate).toAbsolutePath().toString());
                return SymbolLookup.loaderLookup();
            } catch (UnsatisfiedLinkError | RuntimeException error) {
                failure.addSuppressed(error);
            }
        }
        // A packaging step can place the platform library at /native/<mapped name>.
        try (var input = NativeLibrary.class.getResourceAsStream("/native/" + name)) {
            if (input != null) {
                Path directory = Files.createTempDirectory("ricemath-linalg-small-");
                directory.toFile().deleteOnExit();
                Path library = directory.resolve(name);
                library.toFile().deleteOnExit();
                Files.copy(input, library);
                System.load(library.toAbsolutePath().toString());
                return SymbolLookup.loaderLookup();
            }
        } catch (IOException | UnsatisfiedLinkError | RuntimeException error) {
            failure.addSuppressed(error);
        }
        try {
            System.loadLibrary("ricemath_linalg_small_capi");
            return SymbolLookup.loaderLookup();
        } catch (UnsatisfiedLinkError | RuntimeException error) {
            failure.addSuppressed(error);
            throw failure;
        }
    }
}
