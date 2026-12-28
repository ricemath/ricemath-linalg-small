import com.ricemath.linalgsmall.kotlin.Linalg
import com.ricemath.linalgsmall.kotlin.LinalgException
import com.ricemath.linalgsmall.kotlin.Rational
import java.io.File
import com.ricemath.linalgsmall.LinalgException as JavaException
import java.math.BigInteger

private fun check(condition: Boolean, message: String) {
    if (!condition) throw AssertionError(message)
}

private val header = "capi/include/ricemath_linalg_small.h"
private val wrapper = "kotlin/src/main/kotlin/com/ricemath/linalgsmall/kotlin/Linalg.kt"
private val page = "kotlin/README.md"

private fun camel(export: String): String {
    val words = export.split("_")
    return words[0] + words.drop(1).joinToString("") { it.replaceFirstChar(Char::uppercaseChar) }
}

/** Names of the C functions in the header, without the prefix. */
internal fun headerNames(text: String): List<String> =
    Regex("""int32_t rm_(?:linalgsmall|python)_(\w+)\(""").findAll(text).map { it.groupValues[1] }.toList()

/** Check one list of names; return the names with no call and no reason line. */
internal fun uncovered(names: List<String>, source: String, tsv: String): List<String> {
    val reasons = tsv.lines().filter { it.isNotBlank() && !it.startsWith("#") }.map { it.substringBefore('\t') }.toSet()
    return names.filter { name ->
        val c = camel(name)
        !source.contains("Java.$c(") && name !in reasons && "rm_linalgsmall_$name" !in reasons && "rm_python_$name" !in reasons
    }
}

private fun coverage() {
    // Given the headers, when the names are read, then each has a call or a reason line.
    val names = headerNames(File(header).readText())
    check(names.isNotEmpty(), "No header functions found")
    val source = File(wrapper).readText()
    val tsv = File("kotlin/not-in-this-package.tsv").readText()
    val missing = uncovered(names, source, tsv)
    check(missing.isEmpty(), "No Kotlin call and no reason line for: $missing")
    val pageText = File(page).readText()
    for (name in names) check(pageText.contains("`${camel(name)}("), "Page omits $name")
    // Given a name with no call, when the check runs, then it names the function.
    check(uncovered(listOf("no_such_call"), source, tsv) == listOf("no_such_call"), "Check does not name a missing function")
    println("coverage: ${names.size} header functions checked")
}

private fun longs(text: String): LongArray =
    if (text.isEmpty()) LongArray(0) else text.split(",").map { it.toLong() }.toLongArray()

private fun integers(text: String): List<BigInteger> =
    if (text.isEmpty()) emptyList() else text.split(",").map { BigInteger(it) }

private fun ratio(r: Rational): String {
    val d = r.denominator().value()
    return if (d == BigInteger.ONE) r.numerator().value().toString() else "${r.numerator().value()}/$d"
}

private fun joined(values: List<Rational>) = values.joinToString(",") { ratio(it) }

private fun rejects(call: () -> Unit): Boolean {
    try { call() } catch (_: LinalgException) { return true }
    return false
}

private fun replayValues() {
    val lines = File("tests/fixtures/values.tsv").readLines()
    var rows = 0
    for (line in lines.drop(2)) {
        val fields = line.split("\t")
        val args = fields[1].split(";")
        val name = fields[0]
        val n = args[0].toInt()
        val rectangular = name == "rank" || name == "rref"
        val columns = if (rectangular) args[1].toInt() else n
        val a = longs(args[if (rectangular) 2 else 1])
        try {
            val actual: Any = when (name) {
                "determinant" -> Linalg.determinant(a, n).value()
                "solve" -> Linalg.solve(a, n, longs(args[2]))
                "adjugate" -> Linalg.adjugate(a, n).map { it.value() }
                "rank" -> BigInteger.valueOf(Linalg.rank(a, n, columns))
                "rref" -> Linalg.rref(a, n, columns)
                "characteristic_polynomial" -> Linalg.characteristicPolynomial(a, n).map { it.value() }
                else -> throw AssertionError("Unknown fixture $name")
            }
            check(fields[2].isEmpty(), "Expected error: $line")
            when (actual) {
                is Linalg_Solution -> {
                    val expected = integers(fields[3])
                    check(actual.numerators().map { it.value() } == expected.dropLast(1), line)
                    check(actual.denominator().value() == expected.last(), line)
                }
                is Linalg_RowReduction -> {
                    val expected = if (fields[3].isEmpty()) emptyList() else fields[3].split(",")
                    check(actual.values().size == expected.size, line)
                    for ((i, e) in expected.withIndex()) {
                        val pair = e.split("/")
                        val r = actual.values()[i]
                        check(r.numerator().value() == BigInteger(pair[0]), line)
                        check(r.denominator().value() == (if (pair.size == 1) BigInteger.ONE else BigInteger(pair[1])), line)
                    }
                    check(actual.rank() == Linalg.rank(a, n, columns), line)
                }
                is BigInteger -> check(actual == BigInteger(fields[3]), line)
                else -> check(actual == integers(fields[3]), line)
            }
        } catch (error: LinalgException) {
            check(fields[2].isNotEmpty(), "Unexpected error: $line $error")
            val overflow = fields[2] == "overflow"
            check(error.kind() == (if (overflow) JavaException.Kind.OVERFLOW else JavaException.Kind.INPUT), line)
            check(error.argument() == (if (overflow) name else "a"), line)
            check(error.reason() == (if (overflow) "the value does not fit" else "the matrix is singular"), line)
        }
        rows++
    }
    check(rows > 0, "No values rows")
}

private typealias Linalg_Solution = com.ricemath.linalgsmall.kotlin.Solution
private typealias Linalg_RowReduction = com.ricemath.linalgsmall.kotlin.RowReduction

private fun replaySpaces() {
    val lines = File("tests/fixtures/spaces.tsv").readLines()
    var checked = 0
    for (line in lines.drop(2)) {
        val fields = line.split("\t")
        val args = fields[1].split(";")
        val want = fields[3]
        when (fields[0]) {
            "inverse" -> {
                if (fields[2].isNotEmpty()) continue
                check(joined(Linalg.inverse(longs(args[1]), args[0].toInt())) == want, line)
            }
            "rank_nullity" -> {
                val r = Linalg.rankNullity(longs(args[2]), args[0].toInt(), args[1].toInt())
                check("${r.rank()},${r.nullity()}" == want, line)
            }
            "nullspace_integer" -> {
                val r = Linalg.nullspaceInteger(longs(args[2]), args[0].toInt(), args[1].toInt())
                val columns = args[1].toInt()
                val vectors = (0 until r.count().toInt()).map { joined(r.values().subList(it * columns, (it + 1) * columns)) }
                check(vectors.joinToString("|") == want, line)
            }
            "least_squares" -> {
                val rows = args[0].toInt()
                val columns = args[1].toInt()
                val a = longs(args[2])
                val b = longs(args[3])
                if (fields[2].isNotEmpty()) {
                    check(rejects { Linalg.leastSquaresExact(a, rows, columns, b) }, line)
                } else {
                    val x = Linalg.leastSquaresExact(a, rows, columns, b)
                    val parts = want.split("|")
                    check(joined(x) == parts[0], line)
                    val residual = Linalg.residualExact(a, rows, columns, b, x)
                    check(joined(residual.residual()) == parts[1], line)
                    check(ratio(residual.squaredNorm()) == parts[2], line)
                }
            }
            "positive_definite" ->
                check(Linalg.isPositiveDefiniteExact(longs(args[1]), args[0].toInt()) == want.toBoolean(), line)
            else -> throw AssertionError("Unknown fixture ${fields[0]}")
        }
        checked++
    }
    check(checked > 100, "Spaces rows")
}

private fun replay() {
    // Given the data of the Java tests, when Kotlin calls the library, then the results agree exactly.
    replayValues()
    replaySpaces()
    println("replay: exact integer and fraction results agree (tolerance 0, as in the Java test)")
    println("replay: no float data in the fixtures; double and float forms are not in this library")
    val names = headerNames(File(header).readText())
    val replayed = setOf("determinant", "solve", "adjugate", "rank", "rref", "characteristic_polynomial", "inverse",
        "rank_nullity", "nullspace_integer", "leastSquaresExact", "residual_exact", "is_positive_definite_exact", "least_squares_exact")
    for (name in names) {
        if (name !in replayed) println("replay: no replay data for $name: the fixtures hold no row for it; checked by the error test only")
    }
}

private fun rejected(kind: JavaException.Kind, argument: String, reason: String, call: () -> Unit) {
    try { call() } catch (error: LinalgException) {
        check(error.kind() == kind && error.argument() == argument && error.reason() == reason, error.toString())
        check(error.message!!.contains(kind.name) && error.message!!.contains(argument) && error.message!!.contains(reason), error.toString())
        return
    }
    throw AssertionError("Invalid input accepted")
}

private fun errors() {
    // Given C rejects input, when Kotlin calls it, then the error keeps each detail field.
    rejected(JavaException.Kind.LENGTH, "a", "wrong length") { Linalg.determinant(LongArray(0), 1) }
    rejected(JavaException.Kind.INPUT, "a", "the matrix is singular") { Linalg.solve(longArrayOf(0), 1, longArrayOf(1)) }
    rejected(JavaException.Kind.LENGTH, "b", "wrong length") { Linalg.solve(longArrayOf(1), 1, LongArray(0)) }
    rejected(JavaException.Kind.INPUT, "rows", "must be nonnegative") { Linalg.determinant(LongArray(0), -1) }
    rejected(JavaException.Kind.INPUT, "columns", "must be nonnegative") { Linalg.rank(LongArray(0), 0, -1) }
    val six = longArrayOf(1, 2, 3, 4, 5, 6)
    val one = longArrayOf(1)
    val singular = longArrayOf(1, 2, 2, 4)
    check(rejects { Linalg.inverse(six, 2) }, "inverse")
    check(rejects { Linalg.inverseWithDeterminant(singular, 2) }, "inverseWithDeterminant")
    check(rejects { Linalg.matrixPower(six, 2) }, "matrixPower")
    check(rejects { Linalg.trace(six, 2) }, "trace")
    check(rejects { Linalg.transpose(six, 2, 2) }, "transpose")
    check(rejects { Linalg.multiply(six, 2, 3, one, 1) }, "multiply")
    check(rejects { Linalg.identity(-1) }, "identity")
    check(rejects { Linalg.isSymmetric(six, 2) }, "isSymmetric")
    check(rejects { Linalg.isPositiveDefiniteExact(six, 2) }, "isPositiveDefiniteExact")
    check(rejects { Linalg.nullspace(six, 2, 2) }, "nullspace")
    check(rejects { Linalg.nullspaceInteger(six, 2, 2) }, "nullspaceInteger")
    check(rejects { Linalg.columnSpace(six, 2, 2) }, "columnSpace")
    check(rejects { Linalg.rowSpace(six, 2, 2) }, "rowSpace")
    check(rejects { Linalg.rankNullity(six, 2, 2) }, "rankNullity")
    check(rejects { Linalg.solveGeneral(six, 2, 3, one) }, "solveGeneral")
    check(rejects { Linalg.leastSquaresExact(singular, 2, 2, longArrayOf(1, 1)) }, "leastSquaresExact")
    check(rejects { Linalg.residualExact(six, 2, 3, longArrayOf(1, 2), emptyList()) }, "residualExact")
    check(rejects { Linalg.projectionMatrix(singular, 2, 2) }, "projectionMatrix")
    check(Linalg.determinant(longArrayOf(2), 1).value() == BigInteger.TWO, "Process continues after errors")
    check(Linalg.matrixPower(longArrayOf(1, 1, 0, 1), n = 2).map { ratio(it) } == listOf("1", "2", "0", "1"), "default power is 2")
    check(Linalg.solveGeneral(longArrayOf(1, 0, 0, 0), 2, 2, longArrayOf(0, 1)) == null, "no solution gives null")
    println("errors: ok")
}

private fun page() {
    // Given the page, when its example runs, then its printed result matches.
    val text = File(page).readText()
    check("<!-- user-page -->" in text && "Languages:" in text, "Page frame")
    check("<!-- package: in preparation -->" !in text, "Page says in preparation")
    for (section in listOf("## Install", "## Example", "## Functions", "## Errors", "## Release notes"))
        check("\n$section" in text, "Page lacks $section")
    val code = Regex("```kotlin\n(.*?)```", RegexOption.DOT_MATCHES_ALL).find(text)
    val out = Regex("```text\n(.*?)```", RegexOption.DOT_MATCHES_ALL).find(text)
    check(code != null && out != null, "Complete example missing")
    val dir = File("target/kotlin/page")
    dir.mkdirs()
    File(dir, "Example.kt").writeText(code!!.groupValues[1])
    File(dir, "expected.txt").writeText(out!!.groupValues[1])
    println("page: example written to target/kotlin/page for the gate to run")
}

fun main(args: Array<String>) {
    when (args.firstOrNull()) {
        "coverage" -> coverage()
        "replay" -> replay()
        "errors" -> errors()
        "page" -> page()
        else -> throw IllegalArgumentException("Use one test name: coverage, replay, errors or page")
    }
}
