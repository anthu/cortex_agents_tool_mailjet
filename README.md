# Mailjet Email Custom Tool for Snowflake Intelligence

This repository contains a custom tool implementation for Snowflake Intelligence that enables email sending capabilities using the Mailjet API. The tool is implemented as a Snowflake stored procedure that can be integrated into Snowflake Intelligence agents to send professional emails, notifications, and automated communications.

## Overview

The Mailjet Email custom tool allows Snowflake Intelligence agents to send emails directly from within Snowflake workflows. This extends the agent's capabilities to include external communication, making it perfect for notifications, alerts, reports, and automated customer communications.

## Features

- Professional email sending using Mailjet's reliable API
- SECRETS clause integration for secure API credential mapping
- Native Python secret access using `_snowflake` module for optimal security
- Support for both HTML and plain text email content
- Multiple recipient support (To, CC, BCC)
- Email validation and error handling
- Response size optimization to comply with Snowflake Intelligence 16KB limit
- Comprehensive delivery tracking and status reporting
- Compatible with Snowflake Intelligence custom tool requirements

## Prerequisites

1. **Mailjet Account**: Sign up at [Mailjet](https://www.mailjet.com) and obtain API credentials
2. **Snowflake Account**: Access to a Snowflake account with privileges to create stored procedures
3. **Snowflake Intelligence**: Access to Snowflake Intelligence features
4. **Python Runtime**: Snowflake Python runtime version 3.11 or higher
5. **Verified Sender Domain**: Mailjet requires sender email domain verification for production use

## Installation

### Step 1: Copy Setup Script to Workspaces in Snowflake

1. Download or copy the contents of [`setup.sql`](setup.sql)
2. Open Snowsight and navigate to **Worksheets**
3. Create a new worksheet and paste the entire setup script
4. Proceed to Step 2 to review and modify the variables before execution

### Step 2: Review Script Variables
Review and update the following variables at the top of setup.sql:
- `MAILJET_API_KEY`: Your Mailjet API key from [mailjet.com](https://www.mailjet.com). Replace the placeholder value with your actual API key.
- `MAILJET_SECRET_KEY`: Your Mailjet secret key from [mailjet.com](https://www.mailjet.com). Replace the placeholder value with your actual secret key.
- `SNOWFLAKE_INTELLIGENCE_ROLE`: The role that will have access to the custom tool. Default is `'PUBLIC'`, but you should change this to the specific role used by your Snowflake Intelligence agents.
- `TARGET_DATABASE`: The database where the procedure will be created. Default is `'SNOWFLAKE_INTELLIGENCE'`.
- `TARGET_SCHEMA`: The schema within the database where the procedure will be created. Default is `'TOOLS'`.

### Step 3: Add to Snowflake Intelligence Agent

1. Sign in to Snowsight
2. Navigate to **AI & ML** > **Agents**
3. Select the agent you want to enhance
4. Click **Edit**
5. Go to the **Tools** section
6. Find **Custom tools** and click **+ Add**
7. Configure the custom tool:
   - **Name**: `Mailjet Email Sender`
   - **Resource Type**: `Procedure`
   - **Custom Tool Identifier**: Select `MAILJET_SEND_EMAIL`
   - **Warehouse**: Select an appropriate warehouse
   - **Query Timeout (Seconds)**: 180
8. Parameter Configurations and Instructions see next section

### Step 4: Instructions and Descriptions:

> [!TIP]
> For simplified configuration you can **delete** the optional parameters from the Tool configuration.

1. **Tool Description**
```
MAILJET_SEND_EMAIL is an advanced email sending function that enables professional email communications directly from Snowflake Intelligence. Use this function to send notifications, alerts, reports, and automated communications via email.

The function provides comprehensive email capabilities including HTML/text content, multiple recipients, and delivery tracking. It is ideal for:
- Sending automated notifications and alerts
- Delivering reports and data summaries via email
- Customer communications and follow-ups
- System status updates and monitoring alerts
- Marketing communications and newsletters
- Transactional emails (confirmations, receipts)

Do not use this function when:
- Email content contains sensitive personal data without proper authorization
- Sending bulk emails without proper opt-in consent
- The recipient hasn't consented to receive emails
- For testing purposes in production (use test mode instead)
```

2. **TO_EMAIL (STRING, REQUIRED):**
```
The primary recipient's email address. Must be a valid email format (user@domain.com).
This is the main recipient who will receive the email. Ensure the email address is 
correct and belongs to someone who has consented to receive emails from your organization.
Example: "customer@example.com", "support@company.com"
```

3. **TO_NAME (STRING, OPTIONAL):**
```
The display name for the primary recipient. This appears in the "To" field of the email
client alongside the email address. If not provided, the email address will be used.
Examples: "John Smith", "Customer Support Team", "Jane Doe"
```

4. **FROM_EMAIL (STRING, REQUIRED):**
```
The sender's email address. Must be a valid email format and should be from a domain
that you have verified with Mailjet. This appears as the sender in the recipient's
email client. Use a professional, recognizable email address.
Examples: "noreply@company.com", "notifications@app.com", "support@business.com"
```

5. **FROM_NAME (STRING, OPTIONAL):**
```
The display name for the sender. This appears in the "From" field of the email client
alongside the sender email address. Use a recognizable name or organization name.
If not provided, the email address will be used as the display name.
Examples: "Company Name", "Support Team", "Notification System"
```

6. **SUBJECT (STRING, REQUIRED):**
```
The email subject line. Should be clear, concise, and descriptive of the email content.
Keep it under 50 characters for optimal display across email clients. Avoid spam
trigger words and use actionable language when appropriate.
Examples: "Your Report is Ready", "Alert: System Status Update", "Welcome to Our Service"
```

7. **TEXT_CONTENT (STRING, OPTIONAL):**
```
The plain text version of the email content. This is displayed in email clients that
don't support HTML or when the recipient prefers plain text. Either text_content or
html_content must be provided (or both for best compatibility).
Should be well-formatted with line breaks and be readable without HTML formatting.
```

8. **HTML_CONTENT (STRING, OPTIONAL):**
```
The HTML version of the email content. Allows for rich formatting, images, links, and
styling. Either html_content or text_content must be provided (or both for best
compatibility). Use responsive HTML design for mobile compatibility.
Keep HTML simple and avoid complex CSS that might not render properly in all email clients.
```

9. **CC_EMAILS (STRING, OPTIONAL):**
```
Comma-separated list of email addresses to include in CC (Carbon Copy). These recipients
will receive the email and can see that others received it too. Use for transparency
when multiple people need to be aware of the communication.
Format: "email1@domain.com,email2@domain.com,email3@domain.com"
Set to empty string ('') if no CC recipients are needed.
```

10. **BCC_EMAILS (STRING, OPTIONAL):**
```
Comma-separated list of email addresses to include in BCC (Blind Carbon Copy). These
recipients will receive the email but won't be visible to other recipients. Use for
privacy when sending to multiple recipients or for record-keeping purposes.
Format: "email1@domain.com,email2@domain.com,email3@domain.com"
Set to empty string ('') if no BCC recipients are needed.
```

## Usage Examples

### Basic Email Notification
```sql
CALL MAILJET_SEND_EMAIL(
    'customer@example.com',
    'noreply@company.com',
    'Your Order Has Been Shipped',
    'John Smith',
    'Company Notifications',
    'Dear John, your order #12345 has been shipped and will arrive within 2-3 business days.',
    '<h2>Order Shipped!</h2><p>Dear John,</p><p>Your order <strong>#12345</strong> has been shipped and will arrive within 2-3 business days.</p>'
);
```

### System Alert with Multiple Recipients
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'admin@company.com',
    FROM_EMAIL => 'alerts@company.com',
    SUBJECT => 'ALERT: High CPU Usage Detected',
    TO_NAME => 'System Administrator',
    FROM_NAME => 'System Monitor',
    TEXT_CONTENT => 'High CPU usage detected on server cluster. Immediate attention required.',
    HTML_CONTENT => '<h1>🚨 ALERT</h1><p><strong>High CPU usage</strong> detected on server cluster.<br>Immediate attention required.</p>',
    CC_EMAILS => 'devops@company.com,manager@company.com'
);
```

### Report Delivery
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'stakeholder@company.com',
    FROM_EMAIL => 'reports@company.com',
    SUBJECT => 'Weekly Sales Report - ' || CURRENT_DATE(),
    TO_NAME => 'Business Stakeholder',
    FROM_NAME => 'Automated Reports',
    HTML_CONTENT => '<h1>Weekly Sales Report</h1><p>Please find your weekly sales summary attached.</p><table><tr><th>Metric</th><th>Value</th></tr><tr><td>Total Sales</td><td>$45,230</td></tr></table>',
    BCC_EMAILS => 'archive@company.com'
);
```

### Customer Welcome Email
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'newcustomer@email.com',
    FROM_EMAIL => 'welcome@company.com',
    SUBJECT => 'Welcome to Our Platform!',
    TO_NAME => 'New Customer',
    FROM_NAME => 'Welcome Team',
    TEXT_CONTENT => 'Welcome! We are excited to have you on board. Get started by logging into your account.',
    HTML_CONTENT => '<div style="font-family: Arial;"><h1>Welcome!</h1><p>We are <strong>excited</strong> to have you on board.</p><a href="https://app.company.com/login" style="background: #007cba; color: white; padding: 10px 20px; text-decoration: none;">Get Started</a></div>'
);
```

### Using in Snowflake Intelligence

Once configured, users can interact with the agent using natural language:

- "Send an email to customer@example.com about their order status"
- "Email the weekly report to all stakeholders"
- "Send a welcome email to our new user"
- "Alert the team about the system maintenance window"

## Response Format

The procedure returns a JSON string with the following structure:

```json
{
  "status": "success",
  "message_id": "123456789012345678",
  "to": "recipient@example.com",
  "from": "sender@company.com",
  "subject": "Email Subject",
  "delivery_status": "sent",
  "timestamp": "2024-01-15T10:30:00Z",
  "details": {
    "recipients": 1,
    "cc_count": 2,
    "bcc_count": 1
  }
}
```

### Error Response Format

```json
{
  "error": "Error description",
  "to": "recipient@example.com",
  "from": "sender@company.com",
  "subject": "Email Subject",
  "status": "error"
}
```

## Troubleshooting

### Common Issues

1. **"Mailjet credentials not found" Error**
   - Ensure the `MAILJET_API_KEY` and `MAILJET_SECRET_KEY` secrets exist and are properly configured
   - Verify you have READ privileges on both secrets
   - Check that the API credentials are valid and active in your Mailjet account

2. **"Invalid email format" Error**
   - Verify all email addresses follow the correct format (user@domain.com)
   - Check for extra spaces or special characters in email addresses
   - Ensure domain names are valid and properly formatted

3. **"Procedure does not exist" Error**
   - Check that the procedure was created successfully
   - Verify you have the necessary privileges to execute the procedure
   - Ensure you're using the correct database and schema

4. **Email Not Delivered**
   - Verify the sender domain is verified in your Mailjet account
   - Check Mailjet's sending limits and account status
   - Ensure recipient email addresses are valid and not blocked
   - Review Mailjet's delivery logs for detailed information

5. **"Either text_content or html_content must be provided" Error**
   - Ensure at least one content parameter (text_content or html_content) is provided
   - Both parameters can be provided for better email client compatibility

## Security Considerations

- **Domain Verification**: Ensure your sender domains are verified with Mailjet
- **API Key Security**: Store API credentials securely using Snowflake Secrets
- **Email Validation**: The tool validates email formats but doesn't verify if addresses exist
- **Content Filtering**: Be mindful of email content to avoid spam filters
- **Consent Management**: Ensure recipients have consented to receive emails
- **Rate Limiting**: Respect Mailjet's API rate limits and sending quotas

## Best Practices

1. **Email Content**:
   - Provide both HTML and text versions for maximum compatibility
   - Keep HTML simple and mobile-friendly
   - Use clear, actionable subject lines
   - Include unsubscribe links where required by law

2. **Recipient Management**:
   - Validate email addresses before sending
   - Maintain clean recipient lists
   - Respect unsubscribe requests
   - Use appropriate To/CC/BCC based on privacy needs

3. **Performance**:
   - Batch similar emails when possible
   - Monitor sending quotas and limits
   - Use appropriate error handling
   - Consider email scheduling for large volumes

4. **Compliance**:
   - Follow GDPR, CAN-SPAM, and other applicable regulations
   - Include required legal information in emails
   - Maintain proper consent records
   - Provide easy unsubscribe mechanisms
