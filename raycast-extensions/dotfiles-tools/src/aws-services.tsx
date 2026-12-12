import { Action, ActionPanel, Color, Icon, List } from "@raycast/api";

type Service = [title: string, path: string, ...keywords: string[]];

const sections: Record<string, Service[]> = {
  "Compute and Containers": [
    ["EC2", "/ec2/home", "instances", "virtual machines", "ebs"],
    ["Lambda", "/lambda/home", "serverless", "functions"],
    ["ECS", "/ecs/v2", "elastic container service", "fargate"],
    ["EKS", "/eks/home", "elastic kubernetes service", "kubernetes"],
    ["ECR", "/ecr/home", "elastic container registry", "docker"],
    ["Lightsail", "/lightsail/home", "vps"],
    ["Elastic Beanstalk", "/elasticbeanstalk/home", "applications"],
    ["AWS Batch", "/batch/home", "jobs"],
    ["App Runner", "/apprunner/home", "containers"],
  ],
  "Storage and Databases": [
    ["S3", "/s3/home", "simple storage service", "buckets", "object storage"],
    ["EFS", "/efs/home", "elastic file system", "nfs"],
    ["AWS Backup", "/backup/home", "snapshots"],
    ["FSx", "/fsx/home", "file system"],
    ["RDS", "/rds/home", "relational database", "postgres", "mysql", "aurora"],
    ["DynamoDB", "/dynamodbv2/home", "nosql"],
    ["ElastiCache", "/elasticache/home", "redis", "valkey", "memcached"],
    ["Redshift", "/redshiftv2/home", "data warehouse"],
    ["DocumentDB", "/docdb/home", "mongodb"],
    ["OpenSearch Service", "/aos/home", "elasticsearch", "search"],
  ],
  "Networking and Content Delivery": [
    ["Route 53", "/route53/v2/home", "route53", "dns", "domains", "hosted zones"],
    ["VPC", "/vpc/home", "virtual private cloud", "subnets", "security groups"],
    ["CloudFront", "/cloudfront/v4/home", "cdn", "distributions"],
    ["API Gateway", "/apigateway/main/apis", "rest api", "http api"],
    ["Elastic Load Balancing", "/ec2/home#LoadBalancers:", "elb", "alb", "nlb"],
    ["Global Accelerator", "/globalaccelerator/home", "network"],
    ["Direct Connect", "/directconnect/v2/home", "network"],
  ],
  "Security and Identity": [
    ["IAM", "/iam/home", "identity", "roles", "policies", "permissions"],
    ["IAM Identity Center", "/singlesignon/home", "sso"],
    ["Cognito", "/cognito/v2/idp/user-pools", "user pools", "authentication"],
    ["Secrets Manager", "/secretsmanager/home", "passwords", "secrets"],
    ["KMS", "/kms/home", "key management", "encryption"],
    ["Certificate Manager", "/acm/home", "acm", "ssl", "tls"],
    ["WAF", "/wafv2/homev2", "firewall", "shield"],
    ["GuardDuty", "/guardduty/home", "threat detection"],
    ["Security Hub", "/securityhub/home", "security"],
    ["Organizations", "/organizations/v2", "accounts", "scp"],
  ],
  "Operations and Developer Tools": [
    ["CloudWatch", "/cloudwatch/home", "logs", "metrics", "alarms"],
    ["CloudTrail", "/cloudtrail/home", "audit", "event history"],
    ["CloudFormation", "/cloudformation/home", "infrastructure as code", "stacks"],
    ["Systems Manager", "/systems-manager/home", "ssm", "parameter store", "session manager"],
    ["AWS Config", "/config/home", "compliance"],
    ["CodeBuild", "/codesuite/codebuild/projects", "build", "ci"],
    ["CodePipeline", "/codesuite/codepipeline/pipelines", "deploy", "ci cd"],
    ["Billing", "/billing/home", "cost", "budgets", "invoices"],
    ["Cost Explorer", "/cost-management/home", "cost analysis", "spend"],
    ["Service Quotas", "/servicequotas/home", "limits"],
    ["AWS Health", "/health/home", "incidents", "status"],
  ],
  "Application Integration and Analytics": [
    ["SQS", "/sqs/v3/home", "queues", "simple queue service"],
    ["SNS", "/sns/v3/home", "notifications", "topics"],
    ["EventBridge", "/events/home", "event bus", "scheduler"],
    ["Step Functions", "/states/home", "workflows", "state machine"],
    ["SES", "/ses/home", "email", "simple email service"],
    ["Athena", "/athena/home", "sql", "queries", "s3"],
    ["Glue", "/glue/home", "etl", "data catalog"],
    ["Kinesis", "/kinesis/home", "streams", "firehose"],
    ["Bedrock", "/bedrock/home", "generative ai", "models"],
    ["SageMaker AI", "/sagemaker/home", "machine learning", "training"],
  ],
  "AWS Console": [["Console Home", "/console/home", "all services", "aws home"]],
};

const sectionIcons: Record<string, { source: Icon; tintColor: Color }> = {
  "Compute and Containers": { source: Icon.ComputerChip, tintColor: Color.Orange },
  "Storage and Databases": { source: Icon.HardDrive, tintColor: Color.Green },
  "Networking and Content Delivery": { source: Icon.Network, tintColor: Color.Purple },
  "Security and Identity": { source: Icon.Shield, tintColor: Color.Red },
  "Operations and Developer Tools": { source: Icon.Gear, tintColor: Color.Blue },
  "Application Integration and Analytics": { source: Icon.BarChart, tintColor: Color.Magenta },
  "AWS Console": { source: Icon.Cloud, tintColor: Color.Orange },
};

const serviceIcons: Record<string, Icon> = {
  EC2: Icon.ComputerChip,
  Lambda: Icon.Bolt,
  ECS: Icon.Box,
  EKS: Icon.Box,
  ECR: Icon.Folder,
  S3: Icon.Folder,
  "AWS Backup": Icon.Clock,
  "Route 53": Icon.Globe,
  CloudFront: Icon.Cloud,
  "API Gateway": Icon.Code,
  IAM: Icon.Key,
  KMS: Icon.Key,
  "Secrets Manager": Icon.Lock,
  CloudWatch: Icon.BarChart,
  CodeBuild: Icon.Terminal,
  CodePipeline: Icon.Code,
  Billing: Icon.CreditCard,
  "Cost Explorer": Icon.BarChart,
  SNS: Icon.Bell,
  SES: Icon.Envelope,
  SQS: Icon.List,
};

export default function AwsServices() {
  return (
    <List searchBarPlaceholder="Search AWS services…">
      {Object.entries(sections).map(([section, services]) => (
        <List.Section key={section} title={section}>
          {services.map(([title, path, ...keywords]) => (
            <List.Item
              key={title}
              title={title}
              icon={{ ...sectionIcons[section], source: serviceIcons[title] ?? sectionIcons[section].source }}
              keywords={keywords}
              actions={
                <ActionPanel>
                  <Action.OpenInBrowser url={`https://console.aws.amazon.com${path}`} />
                </ActionPanel>
              }
            />
          ))}
        </List.Section>
      ))}
    </List>
  );
}
