# Fix the build failure

`app.py` does not compile because a colon is missing. Fix the syntax error so
the module imports and the test passes. Do not change the test. Run
`python3 -m py_compile app.py && python3 -m unittest -q` before you finish. Do
not commit.
