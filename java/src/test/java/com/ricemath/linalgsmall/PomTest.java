package com.ricemath.linalgsmall;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.regex.Pattern;
import javax.xml.XMLConstants;
import javax.xml.parsers.DocumentBuilderFactory;
import javax.xml.xpath.XPathFactory;

/** Check Maven metadata without Maven or network access. */
public final class PomTest {
    private PomTest() {}

    /** Given the POM, when read, then metadata is complete and its version matches Cargo.
     * @param args unused
     * @throws Exception if XML parsing or a check fails
     */
    public static void main(String[] args) throws Exception {
        var factory = DocumentBuilderFactory.newInstance();
        factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
        factory.setAttribute(XMLConstants.ACCESS_EXTERNAL_DTD, "");
        factory.setAttribute(XMLConstants.ACCESS_EXTERNAL_SCHEMA, "");
        var document = factory.newDocumentBuilder().parse(Path.of("java/pom.xml").toFile());
        var xpath = XPathFactory.newInstance().newXPath();
        for (String field : new String[]{"modelVersion", "groupId", "artifactId", "version",
            "name", "description", "url", "developers/developer/name", "scm/connection",
            "scm/developerConnection", "scm/url"}) {
            if (xpath.evaluate("/project/" + field, document).isBlank()) {
                throw new AssertionError("Missing Maven field: " + field);
            }
        }
        var version = Pattern.compile("(?m)^version = \"([^\"]+)\"")
            .matcher(Files.readString(Path.of("Cargo.toml")));
        if (!version.find() || !version.group(1).equals(xpath.evaluate("/project/version", document))) {
            throw new AssertionError("Maven and Cargo versions differ");
        }
        for (String[] check : new String[][]{
            {"groupId", "com.ricemath"}, {"artifactId", "ricemath-linalg-small"},
            {"url", "https://ricemath.com"}, {"properties/maven.compiler.release", "22"},
            {"licenses/license[1]/name", "MIT"}, {"licenses/license[2]/name", "Apache-2.0"}}) {
            if (!check[1].equals(xpath.evaluate("/project/" + check[0], document))) {
                throw new AssertionError("Wrong Maven field: " + check[0]);
            }
        }
        if (!xpath.evaluate("count(/project/dependencies/dependency)", document).equals("0")) {
            throw new AssertionError("The Java library must have no dependencies");
        }
        for (String goal : new String[]{"jar-no-fork", "jar"}) {
            if (!xpath.evaluate("boolean(/project/build/plugins/plugin/executions/execution/goals/goal[text()='"
                + goal + "'])", document).equals("true")) throw new AssertionError("Missing goal: " + goal);
        }
        System.out.println("JAVA POM GREEN: metadata, version, licences, sources, javadoc, no dependencies");
    }
}
