// The Flutter blog used these names, so a reader's likes carry over.
const remembered = (store: () => Storage) => ({
  get: (key: string) => {
    try {
      return store().getItem(key);
    } catch {
      return null;
    }
  },
  set: (key: string, value: string) => {
    try {
      store().setItem(key, value);
    } catch {
      // A browser that blocks storage simply forgets.
    }
  },
});

const forGood = remembered(() => localStorage);
const forThisVisit = remembered(() => sessionStorage);

function idIn(store: typeof forGood, key: string): string {
  const known = store.get(key);
  if (known) return known;
  const id = crypto.randomUUID().replaceAll('-', '');
  store.set(key, id);
  return id;
}

export const browserId = () => idIn(forGood, 'blog.browserId');
export const sessionId = () => idIn(forThisVisit, 'blog.sessionId');
export const hasLiked = (slug: string) => forGood.get(`blog.liked.${slug}`) === 'true';
export const rememberLike = (slug: string) => forGood.set(`blog.liked.${slug}`, 'true');
export const hasViewed = (slug: string) => forThisVisit.get(`blog.viewed.${slug}`) === 'true';
export const rememberView = (slug: string) => forThisVisit.set(`blog.viewed.${slug}`, 'true');
