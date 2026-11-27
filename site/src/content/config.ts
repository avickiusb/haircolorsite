import { defineCollection, z } from 'astro:content';

const guides = defineCollection({
  type: 'content',
  schema: z.object({
    title: z.string(),
    description: z.string(),
    pubDate: z.coerce.date(),
    lastReviewed: z.coerce.date().optional(),
    author: z.string().default('HairColorConvert Editorial'),
    category: z.string().default('Basics'),
  }),
});

const pages = defineCollection({
  type: 'content',
  schema: z.object({
    title: z.string(),
    description: z.string(),
    lastReviewed: z.coerce.date().optional(),
  }),
});

export const collections = { guides, pages };