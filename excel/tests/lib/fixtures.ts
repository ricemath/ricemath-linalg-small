import { readFileSync } from "node:fs";

/** One data row of `tests/fixtures/values.tsv`. */
export interface FixtureRow {
  fn: string;
  args: string;
  error: string;
  value: string;
}

/** Read the fixture file: `#` lines and the header are skipped, fields are tab separated. */
export function readFixtures(path: string): FixtureRow[] {
  const rows: FixtureRow[] = [];
  for (const line of readFileSync(path, "utf8").split("\n")) {
    if (line === "" || line.startsWith("#")) continue;
    const [fn = "", args = "", error = "", value = ""] = line.split("\t");
    if (fn === "function") continue;
    rows.push({ fn, args, error, value });
  }
  return rows;
}

/** Split a comma list; an empty text is an empty list. */
export function list(text: string): string[] {
  return text === "" ? [] : text.split(",");
}

/** Read a matrix argument text (`n;a;b` style fields are split by the caller) into a range. */
export function range(values: readonly string[], rows: number, columns: number): number[][] {
  const out: number[][] = [];
  for (let i = 0; i < rows; i++) {
    out.push(values.slice(i * columns, (i + 1) * columns).map(Number));
  }
  return out;
}
