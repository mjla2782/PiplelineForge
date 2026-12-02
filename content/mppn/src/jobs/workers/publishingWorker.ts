import { Worker, Job } from 'bullmq';
import { config } from '../../config';
import IORedis from 'ioredis';
import { query } from '../../db';
import { WordPressAdapter } from '../../adapters/WordPressAdapter';
import { ButtondownAdapter } from '../../adapters/ButtondownAdapter';
import { MailchimpAdapter } from '../../adapters/MailchimpAdapter';
import { LinkedInAdapter } from '../../adapters/LinkedInAdapter';
import { TwitterAdapter } from '../../adapters/TwitterAdapter';
import { PlatformAdapter } from '../../adapters/types';

const connection = new IORedis(config.redisUrl);

const adapters: Record<string, PlatformAdapter> = {
  wordpress: new WordPressAdapter(config.wordpress),
  buttondown: new ButtondownAdapter(config.buttondown),
  mailchimp: new MailchimpAdapter(config.mailchimp),
  linkedin: new LinkedInAdapter(config.linkedin),
  twitter: new TwitterAdapter(config.twitter),
};

export const publishingWorker = new Worker(
  'publishing',
  async (job: Job) => {
    const { contentId, platform } = job.data;
    console.log(`Processing job ${job.id} for content ${contentId} on platform ${platform}`);

    // 1. Fetch content from DB
    const contentResult = await query('SELECT * FROM content WHERE id = $1', [contentId]);
    if (contentResult.rows.length === 0) {
      throw new Error(`Content ${contentId} not found`);
    }

    const content = contentResult.rows[0];
    const adapter = adapters[platform];

    if (!adapter) {
      throw new Error(`No adapter found for platform ${platform}`);
    }

    // 2. Publish using the adapter
    const result = await adapter.publish({
      title: content.title,
      bodyMarkdown: content.body_markdown,
      slug: content.slug,
    });

    // 3. Update content_platforms table
    if (result.success) {
      await query(
        'UPDATE content_platforms SET platform_status = $1, external_id = $2, updated_at = NOW() WHERE content_id = $3 AND platform_name = $4',
        ['published', result.externalId, contentId, platform]
      );
      
      // Update main content status if all platforms are published? 
      // (Simplified for now: just update this platform)
    } else {
      await query(
        'UPDATE content_platforms SET platform_status = $1, metadata = jsonb_set(metadata, \'{error}\', $2::jsonb), updated_at = NOW() WHERE content_id = $3 AND platform_name = $4',
        ['failed', JSON.stringify(result.error), contentId, platform]
      );
      throw new Error(`Publishing failed: ${result.error}`);
    }

    return { success: true };
  },
  { connection }
);

publishingWorker.on('completed', (job) => {
  console.log(`Job ${job.id} completed successfully`);
});

publishingWorker.on('failed', (job, err) => {
  console.error(`Job ${job?.id} failed with error: ${err.message}`);
});
