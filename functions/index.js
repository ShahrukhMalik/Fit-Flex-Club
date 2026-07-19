const { onSchedule } = require("firebase-functions/v2/scheduler");
const functions = require("firebase-functions");
const logger = require("firebase-functions/logger");
const admin = require("firebase-admin");

// Initialize Firebase Admin SDK
admin.initializeApp();

const db = admin.firestore();
const messaging = admin.messaging();


// Reactions are keyed by the reacting user's uid (one reaction per user), so a
// write is create / delete / emoji-change. Maintain the denormalised count with
// an atomic delta instead of re-reading the whole subcollection (which cost one
// read per existing reaction on every write). v2 Firestore triggers do not
// retry by default, so the increment is applied exactly once.
exports.onReactionWritten = functions.firestore.onDocumentWritten(
  "announcements/{announcementId}/reactions/{reactionId}",
  async (event) => {
    const { announcementId } = event.params;
    const existedBefore = event.data.before.exists;
    const existsAfter = event.data.after.exists;

    let delta = 0;
    if (!existedBefore && existsAfter) {
      delta = 1; // reaction added
    } else if (existedBefore && !existsAfter) {
      delta = -1; // reaction removed
    } else {
      return null; // emoji changed on an existing reaction -> count unchanged
    }

    try {
      await db.collection("announcements").doc(announcementId).update({
        reactionsCount: admin.firestore.FieldValue.increment(delta),
        updatedAt: Date.now(),
      });
    } catch (error) {
      // Announcement may have been deleted; nothing to update.
      console.error("Error updating reactionsCount:", error);
    }

    return null;
  }
);

exports.onCommentWritten = functions.firestore.onDocumentWritten(
  "announcements/{announcementId}/comments/{commentId}",
  async (event) => {
    const { announcementId } = event.params;
    const existedBefore = event.data.before.exists;
    const existsAfter = event.data.after.exists;

    let delta = 0;
    if (!existedBefore && existsAfter) {
      delta = 1; // comment added
    } else if (existedBefore && !existsAfter) {
      delta = -1; // comment removed
    } else {
      return null; // edited comment -> count unchanged
    }

    try {
      await db.collection("announcements").doc(announcementId).update({
        commentsCount: admin.firestore.FieldValue.increment(delta),
        updatedAt: Date.now(),
      });
    } catch (error) {
      console.error("Error updating commentsCount:", error);
    }

    return null;
  }
);

exports.onMessageCreated = functions.firestore.onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (snap, context) => {
    const messageData = snap.data;
    const { chatId } = snap.params;

    console.log(messageData);

    if (!messageData) {
      console.warn("Missing message data");
      return null;
    }

    // Fetch members from the chat document
    const chatRef = db.collection("chats").doc(chatId);
    const chatSnap = await chatRef.get();

    if (!chatSnap.exists) {
      console.error(`Chat ${chatId} not found.`);
      return null;
    }

    const chatData = chatSnap.data();
    const lastSenderId = chatData.lastSender;
    const members = chatData.members;

    if (!Array.isArray(members)) {
      console.error(`No valid members array in chat ${chatId}.`);
      return null;
    }

    // Get sender's username from users collection
    let senderUsername = "Someone";
    try {
      const senderDoc = await db.collection("Users").doc(lastSenderId).get();
      if (senderDoc.exists) {
        const senderData = senderDoc.data();
        senderUsername = senderData.username || "Someone";
      }
    } catch (err) {
      console.error("Error fetching sender username:", err);
    }
    console.log("Members", members);
    console.log("Sender Name :", senderUsername);

    // Loop through members and notify others
    const notifyPromises = members.map(async (member) => {
      const memberId = member.userId;
      if (memberId === lastSenderId) return;
      console.log("Member ID", memberId);
      try {
        const userDoc = await db.collection("Users").doc(memberId).get();
        if (!userDoc.exists) return;
        console.log("USER DOC", userDoc.data());
        const userData = userDoc.data();
        const fcmToken = userData.fcmToken;
        if (!fcmToken) return;

        console.log("Reciver FCM :", fcmToken);

        const message = {
          token: fcmToken,
          notification: {
            title: "New Message",
            body: `You got a new message from ${senderUsername}`,
          },
        };

        await messaging.send(message);
        console.log("Message Sent");
      } catch (error) {
        console.error(`Error notifying user ${memberId}:`, error);
      }
    });

    await Promise.all(notifyPromises);
    return null;
  }
);

// Give up on a recipient after this many failed sends (e.g. permanently
// invalid FCM token) so a doc can be cleaned up instead of retried forever.
const MAX_NOTIFICATION_ATTEMPTS = 3;

exports.sendNotificationsEvery5Min = onSchedule(
  "every 5 minutes",
  async (event) => {
    try {
      const snapshot = await db.collection("Notifications").get();

      if (snapshot.empty) {
        logger.info("No notification documents to process.");
        return;
      }

      for (const doc of snapshot.docs) {
        const data = doc.data();
        const clients = data.selectedClients;
        const title = data.notificationTitle;
        const body = data.notificationBody;

        // Drop malformed docs so they don't accumulate and get re-scanned.
        if (!clients || !Array.isArray(clients)) {
          logger.warn(`Deleting malformed notification doc: ${doc.id}`);
          await doc.ref.delete();
          continue;
        }

        const updatedClients = [...clients];

        for (let i = 0; i < clients.length; i++) {
          const client = clients[i];
          if (client.is_sent === true) continue;

          const attempts = client.attempts || 0;
          if (attempts >= MAX_NOTIFICATION_ATTEMPTS) continue; // exhausted

          if (!client.fcmToken) {
            // No token can ever succeed; mark exhausted so the doc is cleanable.
            updatedClients[i] = {
              ...client,
              attempts: MAX_NOTIFICATION_ATTEMPTS,
              remark: "no fcmToken",
            };
            continue;
          }

          const message = {
            token: client.fcmToken,
            notification: {
              title: title || "Notification",
              body: body || "You have a new update.",
            },
          };

          try {
            const response = await messaging.send(message);
            updatedClients[i] = {
              ...client,
              is_sent: true,
              notification_sent_at: Date.now(),
              attempts: attempts + 1,
              remark: `sent: ${response}`,
            };
          } catch (err) {
            logger.error(`Error sending to ${client.fcmToken}:`, err);
            updatedClients[i] = {
              ...client,
              is_sent: false,
              notification_sent_at: Date.now(),
              attempts: attempts + 1,
              remark: `error: ${err}`,
            };
          }
        }

        // A recipient is resolved once sent or out of retries. When every
        // recipient is resolved the doc has served its purpose -> delete it so
        // the collection stays bounded (this was the unbounded-growth leak).
        const allResolved = updatedClients.every(
          (c) =>
            c.is_sent === true ||
            (c.attempts || 0) >= MAX_NOTIFICATION_ATTEMPTS
        );

        if (allResolved) {
          await doc.ref.delete();
          logger.info(`Notification ${doc.id} fully processed; deleted.`);
        } else {
          await doc.ref.update({ selectedClients: updatedClients });
          logger.info(`Notification ${doc.id} updated; retries pending.`);
        }
      }
    } catch (error) {
      logger.error("Error processing notifications:", error);
    }
  }
);
