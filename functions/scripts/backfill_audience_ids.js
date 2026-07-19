/**
 * One-time backfill: stamp `audienceIds` on every existing announcement so the
 * new single-query feed
 *   where('audienceIds', arrayContainsAny: ['trainer_<id>', 'gym_<id>'])
 * can see historical posts.
 *
 * RUN ORDER (important):
 *   1. Deploy the app write-side change (AnnouncementModel.toJson now writes
 *      audienceIds) and deploy the new Firestore indexes.
 *   2. Run THIS script once to backfill existing docs.
 *   3. Only then ship the read-side switch (single audienceIds query).
 * Running it before step 1 is fine too; running the read switch before step 2
 * would hide every historical post.
 *
 * Idempotent: values are deterministic, so re-running is safe (it only writes
 * docs whose audienceIds are missing or wrong).
 *
 * Auth — pick ONE:
 *   A) Application Default Credentials (recommended, no key file to download):
 *        gcloud auth application-default login
 *        cd functions && node scripts/backfill_audience_ids.js
 *   B) Service-account key file (use a REAL path, not the placeholder):
 *        cd functions
 *        GOOGLE_APPLICATION_CREDENTIALS=/absolute/path/to/serviceAccount.json \
 *          node scripts/backfill_audience_ids.js
 *
 * The target project defaults to fitflexclub-fa604; override with
 * GOOGLE_CLOUD_PROJECT if needed.
 */
const admin = require("firebase-admin");

const projectId =
  process.env.GOOGLE_CLOUD_PROJECT ||
  process.env.GCLOUD_PROJECT ||
  "fitflexclub-fa604";

admin.initializeApp({ projectId });
const db = admin.firestore();
console.log(`Backfilling announcements.audienceIds for project ${projectId}...`);

function audienceIdsFor(data) {
  const ids = [];
  if (data.trainerId) ids.push(`trainer_${data.trainerId}`);
  if (data.gymId) ids.push(`gym_${data.gymId}`);
  return ids;
}

function sameSet(a, b) {
  return (
    Array.isArray(a) &&
    a.length === b.length &&
    b.every((v) => a.includes(v))
  );
}

async function backfill() {
  const pageSize = 300;
  let last = null;
  let processed = 0;
  let updated = 0;
  let skippedNoScope = 0;

  for (;;) {
    let query = db
      .collection("announcements")
      .orderBy(admin.firestore.FieldPath.documentId())
      .limit(pageSize);
    if (last) query = query.startAfter(last);

    const snap = await query.get();
    if (snap.empty) break;

    const batch = db.batch();
    let writes = 0;

    for (const doc of snap.docs) {
      processed++;
      const data = doc.data();
      const desired = audienceIdsFor(data);

      if (desired.length === 0) {
        // Malformed post with neither trainerId nor gymId; leave for manual review.
        skippedNoScope++;
        continue;
      }
      if (!sameSet(data.audienceIds, desired)) {
        batch.update(doc.ref, { audienceIds: desired });
        writes++;
        updated++;
      }
    }

    if (writes > 0) await batch.commit();

    last = snap.docs[snap.docs.length - 1];
    console.log(`  processed=${processed} updated=${updated}`);

    if (snap.size < pageSize) break;
  }

  console.log(
    `Backfill complete. processed=${processed} updated=${updated} ` +
      `skippedNoScope=${skippedNoScope}`
  );
}

backfill()
  .then(() => process.exit(0))
  .catch((err) => {
    console.error("Backfill failed:", err);
    process.exit(1);
  });
