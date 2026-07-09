const admin = require("firebase-admin");

// Initialize Firebase Admin SDK
// To run this locally, you typically need a service account key.
// Uncomment the lines below and provide the path to your service account key JSON file if needed.
const serviceAccount = require("./fitflexclub-fa604-firebase-adminsdk-vnilf-96e6fa2303.json");
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

// If you have GOOGLE_APPLICATION_CREDENTIALS environment variable set, 
// or if you are running this from a cloud environment, you can just use:
// admin.initializeApp();

const db = admin.firestore();

async function getNonTrainerIds() {
  try {
    console.log("Fetching documents from 'Users' collection...");
    
    // Note: Firestore does not natively support querying for documents where a field "does not exist".
    // Therefore, we fetch all documents in the collection and filter them in memory.
    // (If your collection is extremely large, this approach might need pagination or Dataflow).
    const usersSnapshot = await db.collection("Users").get();
    
    const targetIds = [];

    usersSnapshot.forEach((doc) => {
      const data = doc.data();
      
      // Check if isTrainer is explicitly false OR if it is not present (undefined)
      if (data.isTrainer === false || data.isTrainer === undefined) {
        targetIds.push(doc.id);
      }
    });

    console.log(`Found ${targetIds.length} documents where isTrainer is false or not present.`);
    console.log("Document IDs:");
    console.log(targetIds);
    
    // If you want to save the IDs to a file, you can uncomment the following lines:
    // const fs = require("fs");
    // fs.writeFileSync("non_trainer_ids.json", JSON.stringify(targetIds, null, 2));
    // console.log("Saved IDs to non_trainer_ids.json");

  } catch (error) {
    console.error("Error fetching users:", error);
  }
}

getNonTrainerIds();
