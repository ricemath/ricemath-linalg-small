package com.ricemath.linalgsmall;

import java.io.IOException;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.Arena;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.util.Locale;

/** Load once. Only library symbols, never call buffers, survive a call. */
final class NativeLibrary {
    private NativeLibrary() {}

    static String platform() {
        String os = System.getProperty("os.name").toLowerCase(Locale.ROOT);
        os = os.startsWith("windows") ? "windows" : os.startsWith("mac") ? "macos"
            : os.equals("linux") ? "linux" : os.replace(' ', '-');
        String arch = System.getProperty("os.arch").toLowerCase(Locale.ROOT);
        arch = switch (arch) {
            case "amd64", "x86_64" -> "x86_64";
            case "arm64", "aarch64" -> "aarch64";
            default -> arch;
        };
        return os + "-" + arch;
    }

    @SuppressWarnings("restricted")
    static SymbolLookup load() {
        String name = System.mapLibraryName("ricemath_linalg_small_capi");
        var failure = new UnsatisfiedLinkError("Cannot load " + name + " for platform " + platform()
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
        // Each jar resource holds a library for one operating system and architecture.
        try (var input = NativeLibrary.class.getResourceAsStream("/native/" + platform() + "/" + name)) {
            if (input != null) {
                Path directory = Files.getFileStore(Path.of(System.getProperty("java.io.tmpdir")))
                    .supportsFileAttributeView("posix")
                    ? Files.createTempDirectory("ricemath-linalg-small-",
                        PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rwx------")))
                    : Files.createTempDirectory("ricemath-linalg-small-");
                directory.toFile().deleteOnExit();
                Path library = directory.resolve(name);
                library.toFile().deleteOnExit();
                Files.copy(input, library);
                Arena arena = Arena.ofShared();
                try {
                    SymbolLookup lookup = SymbolLookup.libraryLookup(library.toAbsolutePath(), arena);
                    Runtime.getRuntime().addShutdownHook(new Thread(() -> {
                        arena.close();
                        try {
                            Files.deleteIfExists(library);
                            Files.deleteIfExists(directory);
                        } catch (IOException ignored) {
                            // deleteOnExit retries if another process briefly holds the file.
                        }
                    }));
                    return lookup;
                } catch (RuntimeException | Error error) {
                    arena.close();
                    throw error;
                }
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
