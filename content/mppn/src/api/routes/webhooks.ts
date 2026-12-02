import { FastifyInstance } from 'fastify';
import crypto from 'crypto';
import matter from 'gray-matter';
import axios from 'axios';
import { query } from '../../db';
import { publishingQueue } from '../../jobs/queues/publishingQueue';
import { config } from '../../config';

async function fetchGitHubFile(owner: string, repo: string, path: string, ref: string): Promise<string> {
  const url = `https://raw.githubusercontent.com/${owner}/${repo}/${ref}/${path}`;
  const response = await axios.get(url);
  return response.data;
}

export async function webhookRoutes(fastify: FastifyInstance) {
  fastify.post('/github', async (request, reply) => {
    // 1. Verify Signature
    const signature = request.headers['x-hub-signature-256'] as string;
    const rawBody = JSON.stringify(request.body);
    
    if (config.githubWebhookSecret && signature) {
      const hmac = crypto.createHmac('sha256', config.githubWebhookSecret);
      const digest = 'sha256=' + hmac.update(rawBody).digest('hex');
      if (signature !== digest) {
        return reply.status(401).send({ error: 'Invalid signature' });
      }
    }

    const payload = request.body as any;
    
    // 2. Filter for push events
    if (payload.commits) {
      const ref = payload.ref.replace('refs/heads/', '');
      const owner = payload.repository.owner.login;
      const repo = payload.repository.name;

      for (const commit of payload.commits) {
        const files = [...commit.added, ...commit.modified];
        for (const file of files) {
          if (file.startsWith('content/') && file.endsWith('.md')) {
            try {
              console.log(`Ingesting content from ${file} in ${repo}`);
              
              const fileContent = await fetchGitHubFile(owner, repo, file, ref);
              const { data, content: bodyMarkdown } = matter(fileContent);
              const { title, slug, platforms, status, scheduled_for: scheduledFor } = data;

              if (!title || !slug) {
                console.warn(`Missing title or slug in ${file}`);
                continue;
              }

              const result = await query(
                'INSERT INTO content (title, body_markdown, slug, status) VALUES ($1, $2, $3, $4) ON CONFLICT (slug) DO UPDATE SET title = $1, body_markdown = $2, status = $4 RETURNING id',
                [title, bodyMarkdown, slug, status || 'draft']
              );
              
              const contentId = result.rows[0].id;
              
              if (platforms && Array.isArray(platforms)) {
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
              }
            } catch (err) {
              fastify.log.error(`Failed to process file ${file}: ${err}`);
            }
          }
        }
      }
    }

    return { received: true };
  });
}
