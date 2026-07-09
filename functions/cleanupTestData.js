const admin = require("firebase-admin");
const fs = require("fs");

// Initialize Firebase Admin SDK using the same service account
const serviceAccount = require("./fitflexclub-fa604-firebase-adminsdk-vnilf-96e6fa2303.json");
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();
const auth = admin.auth();

// Set to true to actually perform deletions
const isDryRun = !process.argv.includes('--execute');

async function cleanupTestData() {
  try {
    console.log("=== Starting Test Data Cleanup ===");
    if (isDryRun) {
      console.log("--> DRY RUN MODE: No data will actually be deleted or modified. Run with '--execute' to perform the cleanup.\n");
    }

    // 1. Get the list of non-trainer IDs
    console.log("1. Fetching non-trainer users (test data) from 'Users' collection...");
    const usersSnapshot = await db.collection("Users").get();
    
    const testUserIds = [];
    const testUsersData = [];

    usersSnapshot.forEach((doc) => {
      const data = doc.data();
      if (data.isTrainer === false || data.isTrainer === undefined) {
        testUserIds.push(doc.id);
        testUsersData.push({ id: doc.id, ...data });
      }
    });
    
    console.log(`Found ${testUserIds.length} test users (non-trainers) to clean up.\n`);

    // 2. Clean up 'trainer_clients' collection
    console.log("2. Cleaning up 'trainer_clients' collection...");
    const trainerClientsSnapshot = await db.collection("trainer_clients").get();
    
    const originalTrainerClientsData = [];
    let updatedTrainerClientsCount = 0;
    const trainerClientUpdatePromises = [];

    trainerClientsSnapshot.forEach((doc) => {
      const data = doc.data();
      const clients = data.clients || [];
      
      const originalLength = clients.length;
      // Filter out clients that are in our testUserIds set
      const updatedClients = clients.filter(client => !testUserIds.includes(client.id));

      if (updatedClients.length !== originalLength) {
        originalTrainerClientsData.push({ id: doc.id, ...data });
        updatedTrainerClientsCount++;
        const removedCount = originalLength - updatedClients.length;
        console.log(` - trainer_clients doc '${doc.id}' (${data.trainerName}): removing ${removedCount} test client(s).`);
        
        if (!isDryRun) {
          const updatePromise = db.collection("trainer_clients").doc(doc.id).update({
            clients: updatedClients
          });
          trainerClientUpdatePromises.push(updatePromise);
        }
      }
    });

    // Create Backups
    console.log("\n--> Preparing backups...");
    if (!isDryRun) {
      fs.writeFileSync("backup_Users.json", JSON.stringify(testUsersData, null, 2));
      console.log("    Saved backup of Users to 'backup_Users.json'.");
      
      fs.writeFileSync("backup_trainer_clients.json", JSON.stringify(originalTrainerClientsData, null, 2));
      console.log("    Saved backup of modified trainer_clients to 'backup_trainer_clients.json'.\n");
    } else {
      console.log("[DRY RUN] Would create 'backup_Users.json' and 'backup_trainer_clients.json'.\n");
    }

    // Execute Updates on trainer_clients
    if (!isDryRun) {
      await Promise.all(trainerClientUpdatePromises);
      console.log(`[EXECUTED] Updated ${updatedTrainerClientsCount} 'trainer_clients' documents.\n`);
    } else {
      console.log(`[DRY RUN] Would update ${updatedTrainerClientsCount} 'trainer_clients' documents.\n`);
    }

    // 3. Clean up 'Users' collection
    console.log("3. Cleaning up 'Users' collection...");
    const userDeletionPromises = testUserIds.map(userId => {
      if (!isDryRun) return db.collection("Users").doc(userId).delete();
    });

    if (!isDryRun) {
      await Promise.all(userDeletionPromises);
      console.log(`[EXECUTED] Deleted ${testUserIds.length} documents from 'Users' collection.\n`);
    } else {
      console.log(`[DRY RUN] Would delete ${testUserIds.length} documents from 'Users' collection.\n`);
    }

    // 4. Delete Auth Users
    console.log("4. Cleaning up Firebase Authentication...");
    if (!isDryRun) {
      // Firebase Admin SDK deleteUsers accepts up to 1000 uids at once
      const authResult = await auth.deleteUsers(testUserIds);
      console.log(`[EXECUTED] Deleted ${authResult.successCount} users from Auth.`);
      if (authResult.failureCount > 0) {
        console.log(`[WARNING] Failed to delete ${authResult.failureCount} users from Auth. (They might have been deleted already).`);
        // Optionally log errors if needed
        // authResult.errors.forEach(err => console.log(` - Error deleting user ${testUserIds[err.index]}:`, err.error.message));
      }
    } else {
      console.log(`[DRY RUN] Would attempt to delete ${testUserIds.length} users from Firebase Auth.\n`);
    }

    console.log("=== Cleanup Complete ===");

  } catch (error) {
    console.error("Error during cleanup:", error);
  }
}

cleanupTestData();
