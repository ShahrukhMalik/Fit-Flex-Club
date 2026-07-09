const admin = require("firebase-admin");

// Initialize Firebase Admin SDK using the same service account
const serviceAccount = require("./fitflexclub-fa604-firebase-adminsdk-vnilf-96e6fa2303.json");
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function checkStructure() {
  try {
    console.log("--- Checking trainer_clients collection structure ---");
    const trainerClientsSnapshot = await db.collection("trainer_clients").limit(1).get();
    if (!trainerClientsSnapshot.empty) {
      console.log("Sample trainer_clients doc ID:", trainerClientsSnapshot.docs[0].id);
      console.log("Sample trainer_clients doc data:", JSON.stringify(trainerClientsSnapshot.docs[0].data(), null, 2));
    } else {
      console.log("The trainer_clients collection is empty.");
    }

    console.log("\n--- Checking Users collection structure ---");
    const usersSnapshot = await db.collection("Users").limit(1).get();
    if (!usersSnapshot.empty) {
      console.log("Sample Users doc ID:", usersSnapshot.docs[0].id);
      console.log("Sample Users doc data:", JSON.stringify(usersSnapshot.docs[0].data(), null, 2));
    } else {
      console.log("The Users collection is empty.");
    }

  } catch (error) {
    console.error("Error fetching data structure:", error);
  }
}

checkStructure();
