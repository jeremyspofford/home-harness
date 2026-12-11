// Local fixes to the upstream bridge, applied at image build (see Dockerfile).
// Each `find` must occur exactly once in the upstream file, or the build fails,
// so a fix is never silently lost when upstream changes. Drop a fix once
// upstream has it.
const fs = require("node:fs");

const FILE = "/app/src/student-tracker.js";

const PATCHES = [
  {
    // Some districts (ours) leave student.uniqueId empty, so the bridge skipped
    // the student and made no entities. Fall back to student.studentId.
    name: "uniqueId fallback",
    find: "const { uniqueId, firstName, lastName, runInfo = [], homeAddress, locationName } = student;",
    replace:
      "const { firstName, lastName, runInfo = [], homeAddress, locationName } = student; const uniqueId = student.uniqueId ?? student.studentId; /* LOCAL PATCH */",
  },
  {
    // A run listed with no bus assigned (empty activeVehicle) held "current"
    // through its window and grace, hiding the run that has a bus (seen
    // 2026-12-11: a 13:02 run with no bus kept the 15:35 dropoff from being
    // tracked until 13:58). When another run has a bus, choose among those only.
    name: "skip runs with no bus",
    find: "  if (runInfo.length === 1) return runInfo[0];\n\n  const runs = runInfo.map((run) => {",
    replace:
      "  if (runInfo.length === 1) return runInfo[0];\n\n" +
      "  /* LOCAL PATCH: skip runs with no bus assigned when another run has one */\n" +
      "  const assigned = runInfo.filter((run) => run && run.activeVehicle);\n" +
      "  const pool = assigned.length > 0 ? assigned : runInfo;\n" +
      "  if (pool.length === 1) return pool[0];\n\n" +
      "  const runs = pool.map((run) => {",
  },
  {
    name: "skip runs with no bus (fallback)",
    find: "  if (past.length > 0) return past[0].run;\n\n  return runInfo[0];\n}",
    replace: "  if (past.length > 0) return past[0].run;\n\n  return pool[0];\n}",
  },
];

let src = fs.readFileSync(FILE, "utf8");
for (const { name, find, replace } of PATCHES) {
  const count = src.split(find).length - 1;
  if (count !== 1) {
    console.error(`Patch "${name}": expected 1 match in ${FILE}, found ${count}. Upstream changed; update image/apply-patches.js.`);
    process.exit(1);
  }
  src = src.replace(find, () => replace);
  console.log(`Patched: ${name}`);
}
fs.writeFileSync(FILE, src);
