import { getApps, initializeApp } from "firebase-admin/app";
import {
  FieldValue,
  Firestore,
  Timestamp,
  getFirestore,
} from "firebase-admin/firestore";
import { RuleError } from "./round";
import { TableStore } from "./service";
import { Table, publicView } from "./table";

const TABLES = "marriageTables";
const PRIVATE = "private";
const STATE = "state";
const KEPT_AFTER_LAST_MOVE_MS = 7 * 24 * 60 * 60 * 1000;

/// The table document is what browsers may read. Everything hidden lives in
/// the state document beneath it, which the security rules close to them.
export class FirestoreTableStore implements TableStore {
  private readonly firestore: Firestore;

  constructor() {
    if (getApps().length === 0) initializeApp();
    this.firestore = getFirestore();
  }

  async create(table: Table): Promise<void> {
    const batch = this.firestore.batch();
    batch.create(this.viewOf(table.id), viewDocument(table));
    batch.create(this.stateOf(table.id), stateDocument(table));
    await batch.commit();
  }

  update<T>(
    id: string,
    change: (table: Table) => { answer: T; changed: boolean },
  ): Promise<T> {
    return this.firestore.runTransaction(async (transaction) => {
      const saved = await transaction.get(this.stateOf(id));
      if (!saved.exists) throw new RuleError("This table no longer exists.");
      const table = JSON.parse(saved.get("json") as string) as Table;
      const { answer, changed } = change(table);
      if (changed) {
        transaction.set(this.viewOf(id), viewDocument(table));
        transaction.set(this.stateOf(id), stateDocument(table));
      }
      return answer;
    });
  }

  private viewOf(id: string) {
    return this.firestore.collection(TABLES).doc(id);
  }

  private stateOf(id: string) {
    return this.viewOf(id).collection(PRIVATE).doc(STATE);
  }
}

// Hands and sets are lists of lists, which Firestore cannot hold as fields.
function viewDocument(table: Table) {
  return {
    version: table.version,
    view: JSON.stringify(publicView(table)),
    updatedAt: FieldValue.serverTimestamp(),
    expiresAt: expiry(),
  };
}

function stateDocument(table: Table) {
  return { json: JSON.stringify(table), expiresAt: expiry() };
}

// Nothing deletes on this date by itself: it is there for a Firestore TTL
// policy on `expiresAt` to clear tables nobody came back to.
function expiry(): Timestamp {
  return Timestamp.fromMillis(Date.now() + KEPT_AFTER_LAST_MOVE_MS);
}
