# SkillForge Guild
### Salesforce Internal Talent Marketplace & Resource Management System

SkillForge Guild is a Salesforce-based Internal Talent Marketplace designed to help organizations manage consultants, track employee skills, identify skill gaps, allocate resources to projects, and improve workforce utilization.

The platform brings resource management, talent matching, allocation approvals, and automated notifications together in one Salesforce application.

---

## Problem Statement

Organizations often face challenges in managing employee availability, tracking verified skills, assigning consultants to projects, and monitoring resource utilization.

Traditional resource allocation processes can involve manual tracking, delayed approvals, and difficulty identifying the right consultants for open project requirements.

**SkillForge Guild addresses these challenges** by providing a centralized Salesforce platform for intelligent talent matching, resource allocation, skill-gap analysis, and automated workforce management.

## Key Features

### 1. RMG Command Center
- Centralized resource management dashboard.
- Workforce utilization and allocation KPIs.
- Consultant directory and availability tracking.
- Open requisition monitoring.

### 2. Consultant 360 Profile
- Centralized consultant information.
- Verified skill badges.
- Project assignment history.
- Consultant bandwidth and availability details.

### 3. Smart Talent Matching
- Matches consultants with project requirements.
- Evaluates verified skills and skill relevance.
- Considers consultant availability and bandwidth.
- Helps resource managers identify suitable candidates.

### 4. Allocation Management
- Creates proposed consultant allocations.
- Tracks allocation percentages and project assignments.
- Supports allocation approval and rejection.
- Helps prevent resource overbooking.

### 5. Skill Gap Analysis
- Compares consultant skills with project requirements.
- Identifies missing or expired skills.
- Recommends areas for employee upskilling.

### 6. Client & Project Portfolio
- Manages client engagements.
- Tracks project requirements and open positions.
- Provides project and portfolio visibility.

### 7. Bandwidth Management
- Calculates consultant utilization.
- Tracks available capacity.
- Updates allocation status automatically.

### 8. Notification Center
- Centralized notification tracking.
- Email notifications for important workflow events.
- Notification history and status logging.
- Gmail API integration through Apex.

## Salesforce Automation

The application includes 10 Salesforce Flows to automate important resource management processes.

| Flow | Purpose |
|---|---|
| Consultant Bandwidth Status Automation | Updates consultant allocation status. |
| Automatic Consultant Roll-Off Update | Updates consultant availability after roll-off. |
| Skill Expiry Notification | Notifies about expiring skills. |
| Automatic Open Seats Management | Manages open project positions. |
| Assignment Approval Notification | Sends allocation approval notifications. |
| Assignment Rejection Notification | Sends allocation rejection notifications. |
| Consultant Roll-Off Reminder | Reminds about upcoming roll-offs. |
| Skill Gap Notification | Notifies about identified skill gaps. |
| Requisition Closure Automation | Automates requisition closure. |
| Allocation Overbooking Prevention | Helps prevent over-allocation. |

## Technology Stack

| Technology | Purpose |
|---|---|
| Salesforce Platform | CRM and application platform |
| Apex | Backend business logic |
| Lightning Web Components (LWC) | User interface |
| Salesforce Flows | Workflow automation |
| SOQL | Salesforce data retrieval |
| Custom Objects | Structured business data |
| Gmail API | Email notification integration |
| Salesforce Developer Edition | Development and testing |

## Salesforce Data Model

The application uses six core custom objects:

| Custom Object | Purpose |
|---|---|
| Consultant Profile | Stores consultant information and availability. |
| Skill Badge | Stores verified consultant skills. |
| Client Engagement | Maintains client and project information. |
| Role Requisition | Stores project role requirements. |
| Allocation Assignment | Tracks consultant project allocations. |
| Notification Log | Maintains notification history. |

## Project Structure

```text
SkillForge-Guild/
│
├── config/
├── force-app/
│   └── main/
│       └── default/
│           ├── applications/
│           ├── classes/
│           ├── flexipages/
│           ├── flows/
│           ├── layouts/
│           ├── lwc/
│           ├── objects/
│           ├── permissionsets/
│           └── tabs/
│
├── manifest/
│   └── package.xml
│
├── scripts/
├── .forceignore
├── .gitignore
├── package.json
├── sfdx-project.json
└── README.md
```

## Prerequisites

Before setting up the project, install:

- Salesforce CLI
- Visual Studio Code
- Salesforce Extension Pack
- Git
- A Salesforce Developer Edition org

## Setup and Installation

### 1. Clone the Repository

```bash
git clone https://github.com/<YOUR-GITHUB-USERNAME>/SkillForge-Guild.git
```

### 2. Open the Project

```bash
cd SkillForge-Guild
code .
```

### 3. Authorize Your Salesforce Org

```bash
sf org login web --alias SkillForge
```

Sign in using your Salesforce Developer Edition account.

### 4. Deploy Salesforce Metadata

Deploy the project metadata to your authorized Salesforce org:

```bash
sf project deploy start --manifest manifest/package.xml --target-org SkillForge
```

### 5. Run Apex Tests

```bash
sf apex run test --target-org SkillForge --result-format human --wait 30
```

### 6. Open Salesforce

```bash
sf org open --target-org SkillForge
```

After deployment, assign the required permission sets to users and configure any required integrations.

## Gmail API Configuration

The project includes Gmail API integration for email notifications.

To enable this integration in another Salesforce org:

1. Configure a Google Cloud project.
2. Enable the Gmail API.
3. Configure OAuth consent and the required OAuth credentials.
4. Configure the Salesforce Auth Provider, External Credential, and Named Credential.
5. Grant the required permissions to the Salesforce user.
6. Test the email integration.

**Important:** OAuth credentials, client secrets, access tokens, and refresh tokens must be configured securely. They should never be committed to GitHub.

## Testing

The project includes Apex test classes for validating backend functionality and business logic.

Testing areas include:

- Consultant bandwidth calculations.
- Allocation management and approval.
- Skill-gap analysis.
- Consultant matching.
- Notification handling.
- Workflow automation.

Scheduled Flow actions should also be verified in the target Salesforce org.

## Future Enhancements

- AI-assisted consultant recommendations.
- Advanced workforce analytics.
- Enhanced skill verification.
- Training and certification recommendations.
- Integration with external recruitment and learning platforms.

## Project Objective

The objective of SkillForge Guild is to simplify internal workforce management by connecting employee skills, project requirements, and resource availability through a centralized Salesforce application.

## Author
**SkillForge Guild**
Salesforce Development Project
---

*This repository contains Salesforce metadata and source code. Salesforce org data, user records, and external OAuth credentials are not included.*