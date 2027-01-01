/** A post as Firestore sends it. */
export const document = (id, fields = {}) => ({
  document: {
    name: `projects/p/databases/(default)/documents/posts/${id}`,
    updateTime: '2026-04-27T10:00:00Z',
    fields: {
      isPublished: { booleanValue: true },
      slug: { stringValue: id.toLowerCase() },
      title: { stringValue: `Title of ${id}` },
      summary: { stringValue: 'A summary' },
      contentMarkdown: { stringValue: '# Title\n\nWords' },
      publishedAt: { timestampValue: '2026-04-23T06:40:44Z' },
      tags: { arrayValue: { values: [{ stringValue: 'Flutter' }] } },
      coverImageUrl: { stringValue: 'https://aabhashrai.com/blog-media/a.jpg' },
      ...fields,
    },
  },
  readTime: '2026-12-29T04:14:52.061283Z',
});

/** Answers as Firestore would, noting what was asked. */
export const firestore = (documents, count = documents.length) => {
  const asked = [];
  const ask = async (method, body) => {
    asked.push({ method, body });
    return method === 'runQuery'
      ? documents.length ? documents : [{ readTime: '2026-12-29T04:14:52.061283Z' }]
      : [{ result: { aggregateFields: { n: { integerValue: String(count) } } } }];
  };
  return { ask, asked };
};
