import { glob } from 'astro/loaders';
import { defineCollection } from 'astro:content';
import { z } from 'astro/zod';

const markdownIn = (folder: string) => glob({ pattern: '*.md', base: `./src/content/${folder}` });

const work = defineCollection({
  loader: markdownIn('work'),
  schema: ({ image }) =>
    z.object({
      name: z.string(),
      title: z.string(),
      description: z.string().min(70).max(200),
      lead: z.string(),
      poster: image(),
      posterAlt: z.string(),
      role: z.string(),
      platforms: z.string(),
      stack: z.array(z.string()),
      results: z.array(z.string()).default([]),
      links: z.array(z.object({ label: z.string(), address: z.url() })).default([]),
      service: z.object({ label: z.string(), route: z.string() }),
      order: z.number(),
    }),
});

const services = defineCollection({
  loader: markdownIn('services'),
  schema: z.object({
    name: z.string(),
    title: z.string(),
    description: z.string().min(70).max(200),
    lead: z.string(),
    proof: z.array(z.object({ label: z.string(), route: z.string(), why: z.string() })).default([]),
    /** Posts by slug. One that is not published is left out of the page. */
    reading: z.array(z.string()).default([]),
    order: z.number(),
  }),
});

export const collections = { work, services };
