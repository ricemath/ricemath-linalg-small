Read the plan and source rules first.
Check the package names and the supplied shared workflow inputs.
Add pinned workflow calls and LF checkout rules.
Start with a failing repository test. Check portability and run the gate.
The new tests failed on the missing callers and LF attributes. Added both callers at the supplied commit. No publish job exists. Existing C string tests use byte arrays.
The focused Rust tests and workspace Clippy pass. With Python absent, only the header tool check skips. With Git absent too, its checkout check also skips with a reason. The project gate is running.
