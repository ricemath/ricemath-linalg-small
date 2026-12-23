Read the plan and repository rules first.
Check the Java binding and the C release matrix.
Add jar loading, Maven metadata, and the release workflow.
Prove the change with focused checks and the offline gate.
Added the failing workflow contract and extended the loader test for platform paths and missing platforms. Next add the loader and packaging code.
Added platform lookup, private extraction, and an arena shutdown hook that unloads before deletion. Added offline XML metadata checks and jar replay to the gate. Next write the six-runner workflow.
- 2026-12-23T10:50:52Z launcher: no commit for 60 s; 151 s elapsed. Files changed so far: docs/worker-notes/demand-92d33caba4644afb9691dcd7eadf643e.md, java/pom.xml, java/src/main/java/com/ricemath/linalgsmall/NativeLibrary.java, java/src/test/java/com/ricemath/linalgsmall/LoaderTest.java, tests/maven_workflow.rs, tools/gate.sh.
