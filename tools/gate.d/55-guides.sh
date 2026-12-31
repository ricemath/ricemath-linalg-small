# Guides: the examples of docs/guide/ run, and their output equals the page.
step "guides: rust examples and python examples run and match the pages"
python3 -I tools/check_guides.py --self-test
mkdir -p target/guide-out
for ex in guide_solve guide_determinant guide_rank guide_inverse guide_characteristic_polynomial; do
  cargo run --offline --locked --quiet --example "$ex" > "target/guide-out/$ex.txt"
done
python3 -I tools/check_guides.py --outputs target/guide-out --python target/python-wheel/pyrmathlinalgsmall-*.whl
