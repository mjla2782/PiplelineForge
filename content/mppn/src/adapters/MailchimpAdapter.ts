import axios from 'axios';
import { PlatformAdapter, ContentData, PublishingResult } from './types';
import { marked } from 'marked';

export interface MailchimpConfig {
  apiKey: string;
  serverPrefix: string;
  listId: string;
}

export class MailchimpAdapter implements PlatformAdapter {
  constructor(private config: MailchimpConfig) {}

  async publish(content: ContentData): Promise<PublishingResult> {
    try {
      const auth = Buffer.from(`any:${this.config.apiKey}`).toString('base64');
      const htmlContent = marked.parse(content.bodyMarkdown);

      // 1. Create a campaign
      const campaignResponse = await axios.post(
        `https://${this.config.serverPrefix}.api.mailchimp.com/3.0/campaigns`,
        {
          type: 'regular',
          recipients: {
            list_id: this.config.listId,
          },
          settings: {
            subject_line: content.title,
            title: content.title,
            from_name: 'PipelineForge', // Should be configurable
            reply_to: 'hello@pipelineforge.com', // Should be configurable
          },
        },
        {
          headers: {
            Authorization: `Basic ${auth}`,
          },
        }
      );

      const campaignId = campaignResponse.data.id;

      // 2. Set campaign content
      await axios.put(
        `https://${this.config.serverPrefix}.api.mailchimp.com/3.0/campaigns/${campaignId}/content`,
        {
          html: htmlContent,
        },
        {
          headers: {
            Authorization: `Basic ${auth}`,
          },
        }
      );

      // 3. Send the campaign
      await axios.post(
        `https://${this.config.serverPrefix}.api.mailchimp.com/3.0/campaigns/${campaignId}/actions/send`,
        {},
        {
          headers: {
            Authorization: `Basic ${auth}`,
          },
        }
      );

      return {
        success: true,
        externalId: campaignId,
      };
    } catch (error: any) {
      console.error('Mailchimp publishing failed:', error.response?.data || error.message);
      return {
        success: false,
        error: error.response?.data?.detail || error.message,
      };
    }
  }
}
