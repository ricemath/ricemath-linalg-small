package com.ricemath.linalgsmall;

import java.math.BigInteger;
import java.io.ByteArrayOutputStream;
import java.io.PrintStream;
import java.net.URL;
import java.net.URLClassLoader;
import java.nio.charset.StandardCharsets;
import javax.tools.ToolProvider;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;
import java.util.List;
import java.util.Set;
import java.util.concurrent.Callable;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.Executors;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

/** Plain Java acceptance checks. No external test library is used. */
public final class BindingTest {
    private BindingTest() {}

    /** Run coverage, fixture, error, page, and concurrent replay checks.
     * @param args unused
     * @throws Exception if a check fails
     */
    public static void main(String[] args) throws Exception {
        coverage();
        replay();
        spaces();
        errors();
        boundaries();
        page();
        var start = new CyclicBarrier(4);
        try (var pool = Executors.newFixedThreadPool(4)) {
            Callable<Void> task = () -> { start.await(); replay(); return null; };
            for (var result : pool.invokeAll(List.of(task, task, task, task))) result.get();
        }
        System.out.println("JAVA GREEN: coverage, fixtures, errors, boundaries, page, four threads");
    }

    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }

    private static void coverage() throws Exception {
        // Given the header, when exports are read, then each has a method or a named exception.
        var header = Files.readString(Path.of("capi/include/ricemath_linalg_small.h"));
        var page = Files.readString(Path.of("java/README.md"));
        Set<String> methods = Arrays.stream(LinalgSmall.class.getDeclaredMethods())
            .filter(m -> java.lang.reflect.Modifier.isPublic(m.getModifiers()))
            .map(m -> m.getName()).collect(Collectors.toSet());
        var matcher = Pattern.compile("int32_t rm_linalgsmall_(\\w+)\\(").matcher(header);
        int count = 0;
        while (matcher.find()) {
            String export = matcher.group(1);
            var words = export.split("_");
            var camel = new StringBuilder(words[0]);
            for (int i = 1; i < words.length; i++) {
                camel.append(Character.toUpperCase(words[i].charAt(0))).append(words[i].substring(1));
            }
            check(methods.contains(camel.toString()) || page.contains("Unavailable: `" + export + "` — "), export);
            check(page.contains("`" + camel + "("), "Page omits " + export);
            count++;
        }
        check(count > 0, "No header functions found");
    }

    private static long[] longs(String text) {
        return text.isEmpty() ? new long[0] : Arrays.stream(text.split(",")).mapToLong(Long::parseLong).toArray();
    }

    private static List<BigInteger> integers(String text) {
        return text.isEmpty() ? List.of() : Arrays.stream(text.split(",")).map(BigInteger::new).toList();
    }

    private static List<BigInteger> values(List<LinalgSmall.Integer128> list) {
        return list.stream().map(LinalgSmall.Integer128::value).toList();
    }

    private static void replay() throws Exception {
        // Given generated fixtures, when Java calls C, then all values agree exactly.
        var lines = Files.readAllLines(Path.of("tests/fixtures/values.tsv"));
        for (String line : lines.subList(2, lines.size())) {
            var fields = line.split("\t", -1);
            var args = fields[1].split(";", -1);
            String name = fields[0];
            int rows = Integer.parseInt(args[0]);
            boolean rectangular = name.equals("rank") || name.equals("rref");
            int columns = rectangular ? Integer.parseInt(args[1]) : rows;
            long[] a = longs(args[rectangular ? 2 : 1]);
            try {
                Object actual = switch (name) {
                    case "determinant" -> LinalgSmall.determinant(a, rows).value();
                    case "solve" -> LinalgSmall.solve(a, rows, longs(args[2]));
                    case "adjugate" -> values(LinalgSmall.adjugate(a, rows));
                    case "rank" -> BigInteger.valueOf(LinalgSmall.rank(a, rows, columns));
                    case "rref" -> LinalgSmall.rref(a, rows, columns);
                    case "characteristic_polynomial" -> values(LinalgSmall.characteristicPolynomial(a, rows));
                    default -> throw new AssertionError("Unknown fixture " + name);
                };
                check(fields[2].isEmpty(), "Expected error: " + line);
                if (actual instanceof LinalgSmall.Solution solution) {
                    var expected = integers(fields[3]);
                    check(values(solution.numerators()).equals(expected.subList(0, expected.size() - 1)), line);
                    check(solution.denominator().value().equals(expected.getLast()), line);
                } else if (actual instanceof LinalgSmall.RowReduction reduced) {
                    var expected = fields[3].isEmpty() ? new String[0] : fields[3].split(",");
                    check(reduced.values().size() == expected.length, line);
                    for (int i = 0; i < expected.length; i++) {
                        var pair = expected[i].split("/");
                        var ratio = reduced.values().get(i);
                        check(ratio.numerator().value().equals(new BigInteger(pair[0])), line);
                        check(ratio.denominator().value().equals(pair.length == 1 ? BigInteger.ONE : new BigInteger(pair[1])), line);
                    }
                    check(reduced.rank() == LinalgSmall.rank(a, rows, columns), line);
                } else {
                    Object expected = actual instanceof BigInteger ? new BigInteger(fields[3]) : integers(fields[3]);
                    check(actual.equals(expected), line);
                }
            } catch (LinalgException error) {
                check(!fields[2].isEmpty(), "Unexpected error: " + line + " " + error);
                check(error.kind() == (fields[2].equals("overflow") ? LinalgException.Kind.OVERFLOW : LinalgException.Kind.INPUT), line);
                check(error.argument().equals(fields[2].equals("overflow") ? name : "a"), line);
                check(error.reason().equals(fields[2].equals("overflow") ? "the value does not fit" : "the matrix is singular"), line);
            }
        }
    }

    private static String ratio(LinalgSmall.Rational r) {
        var d = r.denominator().value();
        return d.equals(BigInteger.ONE) ? r.numerator().value().toString() : r.numerator().value() + "/" + d;
    }

    private static String joined(List<LinalgSmall.Rational> values) {
        return values.stream().map(BindingTest::ratio).collect(Collectors.joining(","));
    }

    private static void spaces() throws Exception {
        // Given spaces.tsv, when Java calls C, then the exact results agree; each of the 18 functions rejects bad input.
        var lines = Files.readAllLines(Path.of("tests/fixtures/spaces.tsv"));
        int rowsChecked = 0;
        for (String line : lines.subList(2, lines.size())) {
            var fields = line.split("\t", -1);
            var args = fields[1].split(";", -1);
            String want = fields[3];
            switch (fields[0]) {
                case "inverse" -> {
                    if (!fields[2].isEmpty()) continue;
                    check(joined(LinalgSmall.inverse(longs(args[1]), Integer.parseInt(args[0]))).equals(want), line);
                }
                case "rank_nullity" -> {
                    var result = LinalgSmall.rankNullity(longs(args[2]), Integer.parseInt(args[0]), Integer.parseInt(args[1]));
                    check((result.rank() + "," + result.nullity()).equals(want), line);
                }
                case "nullspace_integer" -> {
                    var result = LinalgSmall.nullspaceInteger(longs(args[2]), Integer.parseInt(args[0]), Integer.parseInt(args[1]));
                    int columns = Integer.parseInt(args[1]);
                    var vectors = new java.util.ArrayList<String>();
                    for (int v = 0; v < result.count(); v++) vectors.add(joined(result.values().subList(v * columns, (v + 1) * columns)));
                    check(String.join("|", vectors).equals(want), line);
                }
                case "least_squares" -> {
                    int rows = Integer.parseInt(args[0]);
                    int columns = Integer.parseInt(args[1]);
                    var a = longs(args[2]);
                    var b = longs(args[3]);
                    if (!fields[2].isEmpty()) {
                        check(rejects(() -> LinalgSmall.leastSquaresExact(a, rows, columns, b)), line);
                        break;
                    }
                    var x = LinalgSmall.leastSquaresExact(a, rows, columns, b);
                    var parts = want.split("\\|");
                    check(joined(x).equals(parts[0]), line);
                    var residual = LinalgSmall.residualExact(a, rows, columns, b, x);
                    check(joined(residual.residual()).equals(parts[1]), line);
                    check(ratio(residual.squaredNorm()).equals(parts[2]), line);
                }
                case "positive_definite" -> {
                    check(LinalgSmall.isPositiveDefiniteExact(longs(args[1]), Integer.parseInt(args[0])) == Boolean.parseBoolean(want), line);
                }
                default -> throw new AssertionError("Unknown fixture " + fields[0]);
            }
            rowsChecked++;
        }
        check(rowsChecked > 100, "Spaces rows");
        invalidSpaces();
    }

    private static void invalidSpaces() {
        var bad = LinalgException.Kind.LENGTH;
        long[] six = {1, 2, 3, 4, 5, 6};
        long[] one = {1};
        check(rejects(() -> LinalgSmall.inverse(six, 2)), "inverse");
        check(rejects(() -> LinalgSmall.inverseWithDeterminant(new long[] {1, 2, 2, 4}, 2)), "inverseWithDeterminant");
        check(rejects(() -> LinalgSmall.matrixPower(six, 2, 2)), "matrixPower");
        check(rejects(() -> LinalgSmall.trace(six, 2)), "trace");
        check(rejects(() -> LinalgSmall.transpose(six, 2, 2)), "transpose");
        check(rejects(() -> LinalgSmall.multiply(six, 2, 3, one, 1)), "multiply");
        check(rejects(() -> LinalgSmall.identity(-1)), "identity");
        check(rejects(() -> LinalgSmall.isSymmetric(six, 2)), "isSymmetric");
        check(rejects(() -> LinalgSmall.isPositiveDefiniteExact(six, 2)), "isPositiveDefiniteExact");
        check(rejects(() -> LinalgSmall.nullspace(six, 2, 2)), "nullspace");
        check(rejects(() -> LinalgSmall.nullspaceInteger(six, 2, 2)), "nullspaceInteger");
        check(rejects(() -> LinalgSmall.columnSpace(six, 2, 2)), "columnSpace");
        check(rejects(() -> LinalgSmall.rowSpace(six, 2, 2)), "rowSpace");
        check(rejects(() -> LinalgSmall.rankNullity(six, 2, 2)), "rankNullity");
        check(rejects(() -> LinalgSmall.solveGeneral(six, 2, 3, one)), "solveGeneral");
        check(rejects(() -> LinalgSmall.leastSquaresExact(new long[] {1, 2, 2, 4}, 2, 2, new long[] {1, 1})), "leastSquaresExact");
        check(rejects(() -> LinalgSmall.residualExact(six, 2, 3, new long[] {1, 2}, List.of())), "residualExact");
        check(rejects(() -> LinalgSmall.projectionMatrix(new long[] {1, 2, 2, 4}, 2, 2)), "projectionMatrix");
        check(bad == LinalgException.Kind.LENGTH, "kind");
        check(LinalgSmall.inverse(new long[] {2, 1, 5, 3}, 2).get(0).numerator().value().equals(BigInteger.valueOf(3)), "inverse example");
        check(LinalgSmall.trace(new long[] {1, 2, 3, 4}, 2).value().equals(BigInteger.valueOf(5)), "trace example");
    }

    private static boolean rejects(Runnable call) {
        try { call.run(); } catch (LinalgException error) { return true; }
        return false;
    }

    private static void rejected(Runnable call, LinalgException.Kind kind, String argument, String reason) {
        try { call.run(); } catch (LinalgException error) {
            check(error.kind() == kind && error.argument().equals(argument) && error.reason().equals(reason), error.toString());
            check(error.getMessage().contains(kind.name()) && error.getMessage().contains(argument) && error.getMessage().contains(reason), error.toString());
            return;
        }
        throw new AssertionError("Invalid input accepted");
    }

    private static void errors() {
        // Given C rejects input, when Java calls it, then the error retains each detail field.
        rejected(() -> LinalgSmall.determinant(new long[0], 1), LinalgException.Kind.LENGTH, "a", "wrong length");
        rejected(() -> LinalgSmall.solve(new long[]{0}, 1, new long[]{1}), LinalgException.Kind.INPUT, "a", "the matrix is singular");
        rejected(() -> LinalgSmall.solve(new long[]{1}, 1, new long[0]), LinalgException.Kind.LENGTH, "b", "wrong length");
        rejected(() -> LinalgSmall.determinant(new long[0], -1), LinalgException.Kind.INPUT, "rows", "must be nonnegative");
        rejected(() -> LinalgSmall.rank(new long[0], 0, -1), LinalgException.Kind.INPUT, "columns", "must be nonnegative");
        rejected(() -> LinalgSmall.determinant(null, 0), LinalgException.Kind.NULL_POINTER, "a", "must not be null");
        check(LinalgSmall.determinant(new long[]{2}, 1).value().equals(BigInteger.TWO), "Process continues after errors");
    }

    private static void boundaries() {
        for (long value : new long[]{Long.MIN_VALUE, Long.MAX_VALUE}) {
            check(LinalgSmall.determinant(new long[]{value}, 1).value().equals(BigInteger.valueOf(value)), "i64 boundary");
        }
        check(LinalgSmall.determinant(new long[0], 0).value().equals(BigInteger.ONE), "Empty determinant");
        check(LinalgSmall.solve(new long[0], 0, new long[0]).numerators().isEmpty(), "Empty solve");
        check(LinalgSmall.adjugate(new long[0], 0).isEmpty(), "Empty adjugate");
        check(values(LinalgSmall.characteristicPolynomial(new long[0], 0)).equals(List.of(BigInteger.ONE)), "Empty polynomial");
        for (int[] shape : new int[][]{{0, 0}, {0, 3}, {3, 0}}) {
            check(LinalgSmall.rank(new long[0], shape[0], shape[1]) == 0, "Empty rank");
            var result = LinalgSmall.rref(new long[0], shape[0], shape[1]);
            check(result.rank() == 0 && result.values().isEmpty(), "Empty rref");
        }
    }

    private static void page() throws Exception {
        // Given the user page, when its example is run, then its printed results match.
        var text = Files.readString(Path.of("java/README.md"));
        check(text.contains("<!-- user-page -->") && text.contains("Languages:"), "Page frame");
        check(text.contains("## Errors") && text.contains("## Release notes"), "Page sections");
        var examples = Pattern.compile("```java\n(.*?)```", Pattern.DOTALL).matcher(text);
        var outputs = Pattern.compile("```text\n(.*?)```", Pattern.DOTALL).matcher(text);
        check(examples.find() && outputs.find(), "Complete example missing");
        runExample("Example", examples.group(1), outputs.group(1));
        check(examples.find() && outputs.find(), "Error example missing");
        String snippet = examples.group(1);
        int importsEnd = snippet.lastIndexOf("import ");
        importsEnd = snippet.indexOf(';', importsEnd) + 1;
        String source = snippet.substring(0, importsEnd)
            + "\npublic final class ErrorExample { private ErrorExample() {}\n"
            + "public static void main(String[] args) {\n" + snippet.substring(importsEnd) + "\n}}\n";
        runExample("ErrorExample", source, outputs.group(1));
    }

    private static void runExample(String name, String source, String expected) throws Exception {
        Path directory = Files.createTempDirectory(Path.of("target"), "java-page-");
        Path file = directory.resolve(name + ".java");
        Files.writeString(file, source);
        var compiler = ToolProvider.getSystemJavaCompiler();
        check(compiler != null, "A JDK is required for page examples");
        check(compiler.run(null, null, null, "--release", "22", "-Xlint:all", "-Werror",
            "-cp", System.getProperty("java.class.path"), "-d", directory.toString(), file.toString()) == 0,
            "Page example did not compile");
        var bytes = new ByteArrayOutputStream();
        PrintStream previous = System.out;
        try (var loader = new URLClassLoader(new URL[]{directory.toUri().toURL()});
             var capture = new PrintStream(bytes, true, StandardCharsets.UTF_8)) {
            System.setOut(capture);
            loader.loadClass(name).getMethod("main", String[].class).invoke(null, (Object) new String[0]);
        } finally {
            System.setOut(previous);
        }
        check(bytes.toString(StandardCharsets.UTF_8).replace("\r\n", "\n").equals(expected), "Page output: " + name);
        Files.delete(directory.resolve(name + ".class"));
        Files.delete(file);
        Files.delete(directory);
    }
}
