import {
  addDoc,
  collection,
  doc,
  getCount,
  getDocs,
  getFirestore,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  Timestamp,
  where,
} from 'firebase/firestore/lite';

import { app } from '../../../shared/firebase';

export type Database = typeof import('./database');

export interface Comment {
  name: string;
  message: string;
  at: Date | null;
}

const firestore = getFirestore(app);
const approved = where('status', '==', 'approved');
const part = (post: string, name: 'comments' | 'likes' | 'views') => collection(firestore, 'posts', post, name);
const counted = async (source: Parameters<typeof getCount>[0]) => (await getCount(source)).data().count;

export const countLikes = (post: string) => counted(part(post, 'likes'));
export const countViews = (post: string) => counted(part(post, 'views'));

export async function readComments(post: string): Promise<Comment[]> {
  const found = await getDocs(query(part(post, 'comments'), approved, orderBy('createdAt', 'desc')));
  return found.docs.map((entry) => {
    const { authorName, message, createdAt } = entry.data();
    return { name: String(authorName), message: String(message), at: createdAt instanceof Timestamp ? createdAt.toDate() : null };
  });
}

export const addView = (post: string, session: string) =>
  setDoc(doc(part(post, 'views'), session), { sessionId: session, createdAt: serverTimestamp() });

export const addLike = (post: string, browser: string) =>
  setDoc(doc(part(post, 'likes'), browser), { clientId: browser, createdAt: serverTimestamp() });

export const addComment = (post: string, name: string, message: string) =>
  addDoc(part(post, 'comments'), { authorName: name, message, createdAt: serverTimestamp(), status: 'pending' });
