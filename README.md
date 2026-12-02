<img width="969" height="660" alt="image" src="https://github.com/user-attachments/assets/daf0514e-2555-446c-8188-fc6fba85fcb4" />
https://happytaildeakin.netlify.app/#/

# Vue 3 + Vite

This template should help get you started developing with Vue 3 in Vite. The template uses Vue 3 `<script setup>` SFCs, check out the [script setup docs](https://v3.vuejs.org/api/sfc-script-setup.html#sfc-script-setup) to learn more.

Learn more about IDE Support for Vue in the [Vue Docs Scaling up Guide](https://vuejs.org/guide/scaling-up/tooling.html#ide-support).

# HappyTail – Responsive Vue SPA

HappyTail is a responsive single-page application built with Vue 3 and Vite. The UI was designed to be simple and friendly, with support for dark mode, variable text sizing, and a clean page structure. This project was part of SIT120 coursework and served as a hands-on exercise in modern frontend development using component-based architecture.

## Features

- Responsive layout (desktop & mobile)
- Dark mode toggle
- Adjustable text sizes (SM / MD / LG)
- Interactive UI components using Bootstrap 5
- Page navigation via Vue Router
- State management using Pinia
- Lightweight and fast thanks to Vite dev environment

## Tech Stack

- Vue 3
- Vite
- Bootstrap 5
- Pinia (state store)
- JavaScript
- HTML / CSS

## Running Locally

```bash
git clone https://github.com/jinyorjin/happytail.git
cd happytail
npm install
npm run dev
```

## AWS Infrastructure Deployment

HappyTail is a responsive Vue 3 single-page application built with Vite. This deployment demonstrates how to provision static website hosting with Terraform Infrastructure as Code (IaC) and publish a build with the AWS CLI.

**Live website** · [HappyTail on CloudFront](https://d3pijnroatdav1.cloudfront.net)

### Architecture

```mermaid
flowchart LR
    Browser["Website visitor"] -->|HTTPS| CDN["Amazon CloudFront"]
    CDN -->|OAC-signed HTTPS requests| S3["Private Amazon S3 bucket<br/>Melbourne (ap-southeast-4)"]
    Deploy["AWS CLI with IAM permissions"] -->|Upload Vite build| S3
```

- **Amazon S3** stores the Vite build in Melbourne (`ap-southeast-4`). Block Public Access is enabled, and object ACLs are disabled.
- **Amazon CloudFront** is global. It redirects HTTP to HTTPS using the default CloudFront certificate and serves `index.html` for the existing hash-based Vue Router URLs.
- **Origin Access Control (OAC)** signs requests to S3. The bucket policy grants `s3:GetObject` to the CloudFront service principal and limits it to this distribution's ARN. A separate IAM identity has the permissions needed to deploy files. [AWS guidance on CloudFront OAC](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-s3.html)

### Provision and publish

Run these PowerShell commands from the repository root with Terraform, Node.js, and the AWS CLI installed. Use your existing AWS profile or session.

```powershell
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan
# Review the plan before applying it.
terraform -chdir=terraform apply
terraform -chdir=terraform output
```

Build the Vue app and upload its assets before publishing `index.html`.

```powershell
npm ci
npm run build

$bucket = terraform -chdir=terraform output -raw s3_bucket_name
aws s3 sync .\dist "s3://$bucket/" --exclude "index.html" --region ap-southeast-4
aws s3 cp .\dist\index.html "s3://$bucket/index.html" --content-type "text/html" --cache-control "max-age=60" --region ap-southeast-4
```

### Troubleshooting and cleanup

During deployment, the AWS CLI returned `403 AccessDenied` because the deployment identity lacked S3 permissions. Granting the required bucket-scoped IAM permissions resolved the error and kept S3 private. For this upload flow, the identity needs `s3:ListBucket` on the bucket and `s3:PutObject` on its objects.

To retire the site, use the original Terraform state and AWS deployment account. Review the destroy plan and preview the object deletion. After confirming the target bucket, run the final two commands to empty it and remove the infrastructure. The site will go offline.

```powershell
terraform -chdir=terraform plan -destroy
$bucket = terraform -chdir=terraform output -raw s3_bucket_name
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($bucket)) { throw "Could not identify the deployment bucket." }
aws s3 rm "s3://$bucket/" --recursive --dryrun --region ap-southeast-4

aws s3 rm "s3://$bucket/" --recursive --region ap-southeast-4
terraform -chdir=terraform destroy
```

### Security and cost

Use least-privilege IAM permissions and keep AWS credentials, Terraform state, saved plans, and private variable files out of Git. Keep `terraform/.terraform.lock.hcl` in version control to reproduce the provider version. CloudFront uses caching, compression, and `PriceClass_100` to limit delivery costs. Australian visitors may be served from a more distant edge location, and AWS usage charges can still apply. [AWS CloudFront pricing](https://aws.amazon.com/cloudfront/pricing/)
