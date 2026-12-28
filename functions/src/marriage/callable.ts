import { HttpsError, onCall } from "firebase-functions/v2/https";
import { FirestoreTableStore } from "./firestoreStore";
import { RuleError } from "./round";
import { Request, TableStore, fairRandom, serve } from "./service";

// The local emulator has no App Check provider to mint a token.
const isEmulated = process.env.FUNCTIONS_EMULATOR === "true";

let store: TableStore | undefined;

/// One function takes every move, so a single warm instance serves a table.
export const marriage = onCall(
  { region: "australia-southeast1", enforceAppCheck: !isEmulated },
  async (request) => {
    store ??= new FirestoreTableStore();
    const clock = { now: Date.now(), random: fairRandom };
    try {
      return await serve((request.data ?? {}) as Request, store, clock);
    } catch (error) {
      if (error instanceof RuleError) {
        throw new HttpsError("failed-precondition", error.message);
      }
      throw error;
    }
  },
);
