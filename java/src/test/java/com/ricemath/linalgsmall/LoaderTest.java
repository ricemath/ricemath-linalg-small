package com.ricemath.linalgsmall;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;
import java.util.jar.JarEntry;
import java.util.jar.JarOutputStream;

/** Exercise loader sources in fresh processes, so no loaded library can hide a fault. */
public final class LoaderTest {
    private LoaderTest() {}

    /** Run the loader checks, or one native probe in a child process.
     * @param args "probe" for a child; empty for the checks
     * @throws Exception if loading or an assertion fails
     */
    public static void main(String[] args) throws Exception {
        if (args.length != 0) {
            // A fake architecture cannot use the native linker, so this probe stops after the loader.
            if (args[0].equals("load")) {
                NativeLibrary.load();
                System.out.println("LOADED");
                return;
            }
            if (LinalgSmall.determinant(new long[]{2}, 1).value().intValueExact() != 2) {
                throw new AssertionError("Wrong native result");
            }
            System.out.println("LOADED");
            return;
        }
        Path library = Path.of(System.getProperty("ricemath.linalg-small.lib")).toAbsolutePath();
        Path temporary = Files.createTempDirectory(Path.of("target"), "java-loader-");
        Path missing = temporary.resolve("missing");
        String classes = System.getProperty("java.class.path");
        // Given all sources, when the property works, then loading succeeds before fallbacks.
        probe(classes, List.of("-Dricemath.linalg-small.lib=" + library, "-Djava.library.path=" + missing), missing.toString(), true);
        // Given a failed property, when the environment file works, then it is used.
        probe(classes, List.of("-Dricemath.linalg-small.lib=" + missing, "-Djava.library.path=" + missing), library.toString(), true);
        // Given no file or resource, when the system path has the library, then it loads.
        probe(classes, List.of("-Djava.library.path=" + library.getParent()), null, true);
        // Given no source, when the call loads, then the error names the property and file.
        probe(classes, List.of("-Djava.library.path=" + missing), null, false);
        Path jar = temporary.resolve("native.jar");
        try (var output = new JarOutputStream(Files.newOutputStream(jar))) {
            output.putNextEntry(new JarEntry("native/" + NativeLibrary.platform() + "/" + library.getFileName()));
            Files.copy(library, output);
            output.closeEntry();
        }
        // Given a jar resource, when no file source works, then its extracted library loads.
        probe(classes + java.io.File.pathSeparator + jar, List.of("-Djava.library.path=" + missing), null, true);
        // Given an absent platform, when loading, then the error names it and the property.
        probe(classes + java.io.File.pathSeparator + jar,
            List.of("-Dos.arch=absent-cpu", "-Djava.library.path=" + missing), null, false);
        Files.delete(jar);
        Files.delete(temporary);
        System.out.println("JAVA LOADER GREEN: property, environment, resource, system, missing");
    }

    private static void probe(String classes, List<String> options, String environment, boolean success)
        throws IOException, InterruptedException {
        var command = new ArrayList<String>();
        command.add(Path.of(System.getProperty("java.home"), "bin", "java").toString());
        command.add("--enable-native-access=ALL-UNNAMED");
        command.addAll(options);
        command.addAll(List.of("-cp", classes, LoaderTest.class.getName(),
            options.contains("-Dos.arch=absent-cpu") ? "load" : "probe"));
        var builder = new ProcessBuilder(command).redirectErrorStream(true);
        builder.environment().remove("RICEMATH_LINALG_SMALL_LIB");
        if (environment != null) builder.environment().put("RICEMATH_LINALG_SMALL_LIB", environment);
        var process = builder.start();
        if (!process.waitFor(10, TimeUnit.SECONDS)) {
            process.destroyForcibly();
            throw new AssertionError("Loader test exceeded 10 seconds");
        }
        String output = new String(process.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
        if (success) {
            if (process.exitValue() != 0 || !output.contains("LOADED")) throw new AssertionError(output);
        } else if (process.exitValue() == 0 || !output.contains("ricemath.linalg-small.lib")
            || !output.contains(System.mapLibraryName("ricemath_linalg_small_capi"))
            || (options.contains("-Dos.arch=absent-cpu") && !output.contains("absent-cpu"))) {
            throw new AssertionError(output);
        }
    }
}
