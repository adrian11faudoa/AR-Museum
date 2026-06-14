import { registerAs } from '@nestjs/config';

export default registerAs('aws', () => ({
  region:                 process.env.AWS_REGION || 'us-east-1',
  s3Bucket:               process.env.S3_BUCKET,
  cdnUrl:                 process.env.CDN_URL,
  cloudfrontDistributionId: process.env.CLOUDFRONT_DISTRIBUTION_ID,
  cognitoUserPoolId:      process.env.COGNITO_USER_POOL_ID,
  cognitoClientId:        process.env.COGNITO_CLIENT_ID,
  rekognitionProjectArn:  process.env.REKOGNITION_PROJECT_ARN,
  rekognitionCollection:  process.env.REKOGNITION_COLLECTION,
  kinesisStreamName:      process.env.KINESIS_STREAM_NAME,
  sqsInteractionsUrl:     process.env.SQS_INTERACTIONS_URL,
  snsTopicArn:            process.env.SNS_TOPIC_ARN,
}));
