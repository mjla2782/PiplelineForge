import axios from 'axios';
import { PlatformAdapter, ContentData, PublishingResult } from './types';

export interface LinkedInConfig {
  accessToken: string;
  authorId: string; // The URN of the person or organization (e.g., 'urn:li:person:abcdef')
}

export class LinkedInAdapter implements PlatformAdapter {
  constructor(private config: LinkedInConfig) {}

  async publish(content: ContentData): Promise<PublishingResult> {
    try {
      // Using LinkedIn's /v2/ugcPosts API
      const response = await axios.post(
        'https://api.linkedin.com/v2/ugcPosts',
        {
          author: this.config.authorId,
          lifecycleState: 'PUBLISHED',
          specificContent: {
            'com.linkedin.ugc.ShareContent': {
              shareCommentary: {
                text: `${content.title}\n\n${content.bodyMarkdown}`,
              },
              shareMediaCategory: 'NONE',
            },
          },
          visibility: {
            'com.linkedin.ugc.MemberNetworkVisibility': 'PUBLIC',
          },
        },
        {
          headers: {
            Authorization: `Bearer ${this.config.accessToken}`,
            'X-Restli-Protocol-Version': '2.0.0',
            'Content-Type': 'application/json',
          },
        }
      );

      return {
        success: true,
        externalId: response.data.id,
      };
    } catch (error: any) {
      console.error('LinkedIn publishing failed:', error.response?.data || error.message);
      return {
        success: false,
        error: error.response?.data?.message || error.message,
      };
    }
  }
}
