import dotenv from 'dotenv';
import { z } from 'zod';

dotenv.config();

const envSchema = z.object({
  PORT: z.string().default('3000'),
  DATABASE_URL: z.string(),
  REDIS_URL: z.string(),
  NODE_ENV: z.enum(['development', 'production', 'test']).default('development'),
  
  WORDPRESS_API_URL: z.string().optional(),
  WORDPRESS_USERNAME: z.string().optional(),
  WORDPRESS_APP_PASSWORD: z.string().optional(),
  
  BUTTONDOWN_API_KEY: z.string().optional(),
  
  MAILCHIMP_API_KEY: z.string().optional(),
  MAILCHIMP_SERVER_PREFIX: z.string().optional(),
  MAILCHIMP_LIST_ID: z.string().optional(),

  LINKEDIN_ACCESS_TOKEN: z.string().optional(),
  LINKEDIN_AUTHOR_ID: z.string().optional(),

  TWITTER_ACCESS_TOKEN: z.string().optional(),

  NOTION_API_KEY: z.string().optional(),
  NOTION_DATABASE_ID: z.string().optional(),

  GITHUB_WEBHOOK_SECRET: z.string().optional(),
});

const env = envSchema.parse(process.env);

export const config = {
  port: parseInt(env.PORT, 10),
  databaseUrl: env.DATABASE_URL,
  redisUrl: env.REDIS_URL,
  isProduction: env.NODE_ENV === 'production',
  
  wordpress: {
    apiUrl: env.WORDPRESS_API_URL || '',
    username: env.WORDPRESS_USERNAME || '',
    applicationPassword: env.WORDPRESS_APP_PASSWORD || '',
  },
  buttondown: {
    apiKey: env.BUTTONDOWN_API_KEY || '',
  },
  mailchimp: {
    apiKey: env.MAILCHIMP_API_KEY || '',
    serverPrefix: env.MAILCHIMP_SERVER_PREFIX || '',
    listId: env.MAILCHIMP_LIST_ID || '',
  },
  linkedin: {
    accessToken: env.LINKEDIN_ACCESS_TOKEN || '',
    authorId: env.LINKEDIN_AUTHOR_ID || '',
  },
  twitter: {
    accessToken: env.TWITTER_ACCESS_TOKEN || '',
  },
  notion: {
    apiKey: env.NOTION_API_KEY || '',
    databaseId: env.NOTION_DATABASE_ID || '',
  },
  githubWebhookSecret: env.GITHUB_WEBHOOK_SECRET || '',
};
