import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { SNSClient, PublishCommand } from '@aws-sdk/client-sns';
import { IsString, IsOptional, IsObject } from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class SendNotificationDto {
  @ApiProperty()  @IsString() title:   string;
  @ApiProperty()  @IsString() body:    string;
  @ApiPropertyOptional() @IsOptional() @IsString()  museumId?: string;
  @ApiPropertyOptional() @IsOptional() @IsObject()  data?:     Record<string, string>;
}

@Injectable()
export class NotificationsService {
  private readonly logger = new Logger(NotificationsService.name);
  private readonly sns: SNSClient;
  private readonly topicArn: string;

  constructor(private readonly config: ConfigService) {
    this.sns      = new SNSClient({ region: config.get('AWS_REGION', 'us-east-1') });
    this.topicArn = config.get<string>('SNS_TOPIC_ARN', '');
  }

  async sendToTopic(dto: SendNotificationDto) {
    if (!this.topicArn) {
      this.logger.warn('SNS_TOPIC_ARN not configured — skipping notification');
      return { sent: false };
    }
    try {
      const result = await this.sns.send(new PublishCommand({
        TopicArn: this.topicArn,
        Subject:  dto.title,
        Message:  JSON.stringify({
          default: dto.body,
          GCM: JSON.stringify({ notification: { title: dto.title, body: dto.body }, data: dto.data ?? {} }),
          APNS: JSON.stringify({ aps: { alert: { title: dto.title, body: dto.body } }, data: dto.data ?? {} }),
        }),
        MessageStructure: 'json',
        MessageAttributes: dto.museumId ? {
          museumId: { DataType: 'String', StringValue: dto.museumId },
        } : undefined,
      }));
      return { sent: true, messageId: result.MessageId };
    } catch (err) {
      this.logger.error('SNS publish failed', err);
      return { sent: false, error: err.message };
    }
  }
}
