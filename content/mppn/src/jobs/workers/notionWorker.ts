import { Worker, Job } from 'bullmq';
import { Client } from '@notionhq/client';
import { config } from '../../config';
import IORedis from 'ioredis';
import { query } from '../../db';
import { publishingQueue } from '../queues/publishingQueue';

const connection = new IORedis(config.redisUrl);
const notion = new Client({ auth: config.notion.apiKey });

export const notionWorker = new Worker(
  'notion-polling',
  async (job: Job) => {
    if (job.name === 'poll-notion') {
      console.log('Polling Notion database for ready content...');
      
      const response = await notion.databases.query({
        database_id: config.notion.databaseId,
        filter: {
          property: 'Status',
          status: {
            equals: 'Ready to Publish',
          },
        },
      });

      for (const page of response.results as any[]) {
        try {
          const title = page.properties.Title.title[0].plain_text;
          const slug = page.properties.Slug.rich_text[0].plain_text;
          const platforms = page.properties.Platforms.multi_select.map((s: any) => s.name.toLowerCase());
          const scheduledFor = page.properties['Scheduled For']?.date?.start;
          
          // Get page content (simplified: just taking the first few blocks or assuming body is in a property)
          // For a real implementation, we'd iterate through blocks and convert to Markdown.
          // For now, let's assume there's a "Body" property or we fetch blocks.
          const blocks = await notion.blocks.children.list({ block_id: page.id });
          const bodyMarkdown = blocks.results.map((block: any) => {
            if (block.type === 'paragraph') {
              return block.paragraph.rich_text.map((t: any) => t.plain_text).join('');
            }
            return '';
          }).join('\n\n');

          // Ingest into DB
          const result = await query(
            'INSERT INTO content (title, body_markdown, slug, status) VALUES ($1, $2, $3, $4) ON CONFLICT (slug) DO UPDATE SET title = $1, body_markdown = $2, status = $4 RETURNING id',
            [title, bodyMarkdown, slug, 'scheduled']
          );
          
          const contentId = result.rows[0].id;

          for (const platform of platforms) {
            await query(
              'INSERT INTO content_platforms (content_id, platform_name, platform_status, scheduled_for) VALUES ($1, $2, $3, $4) ON CONFLICT (content_id, platform_name) DO UPDATE SET scheduled_for = $4',
              [contentId, platform, 'pending', scheduledFor]
            );

            const delay = scheduledFor ? Math.max(0, new Date(scheduledFor).getTime() - Date.now()) : 0;

            await publishingQueue.add(`publish-${platform}`, { 
              contentId, 
              platform 
            }, {
              delay,
            });
          }

          // Move Notion page status to 'Published' or 'Processing'
          await notion.pages.update({
            page_id: page.id,
            properties: {
              Status: {
                status: {
                  name: 'Processing',
                },
              },
            },
          });
          
        } catch (err) {
          console.error(`Failed to ingest Notion page ${page.id}:`, err);
        }
      }
    }
  },
  { connection }
);
