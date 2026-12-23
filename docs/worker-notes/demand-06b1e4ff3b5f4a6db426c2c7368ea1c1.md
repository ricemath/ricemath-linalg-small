Read the plan and source rules first.
Check the package names and the supplied shared workflow inputs.
Add pinned workflow calls and LF checkout rules.
Start with a failing repository test. Check portability and run the gate.
The new tests failed on the missing callers and LF attributes. Added both callers at the supplied commit. No publish job exists. Existing C string tests use byte arrays.
The focused Rust tests and workspace Clippy pass. With Python absent, only the header tool check skips. With Git absent too, its checkout check also skips with a reason. The project gate is running.
The first restricted-PATH probe failed because the Git wrapper needs Python. Repeating with system Git passed. All 16 library integration tests passed with an empty PATH; only the two repository tool checks printed skip reasons.
The full offline gate exited 0 and ended with GATE GREEN. The focused tests took less than one second. The shared platform jobs require their remote runners and were not run here. Work is complete; no publish job was added.
Final review found a remote wheel blocker outside the edit scope. The backend always calls /usr/bin/env and rebuilds instead of using the staged C library. This blocks native Windows and defeats the manylinux staging. Recorded the scope question in NEEDS_OWNER.json. Local criteria and the gate pass; remote wheel compatibility needs the owner decision.
