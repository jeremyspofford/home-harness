# The upstream bridge with one local fix: some districts (ours) leave
# student.uniqueId empty, so the bridge skipped the student and made no
# entities. Fall back to student.studentId. The build fails if upstream changed
# that line, so the patch is never silently lost; drop it once fixed upstream.
FROM ghcr.io/legrego/myride-ha-bridge:latest
USER root
RUN f=/app/src/student-tracker.js \
 && grep -q 'const { uniqueId, firstName, lastName, runInfo = \[\], homeAddress, locationName } = student;' "$f" \
 && sed -i 's|const { uniqueId, firstName, lastName, runInfo = \[\], homeAddress, locationName } = student;|const { firstName, lastName, runInfo = [], homeAddress, locationName } = student; const uniqueId = student.uniqueId ?? student.studentId; /* LOCAL PATCH */|' "$f" \
 && grep -q 'LOCAL PATCH' "$f"
USER bridge
