# MAILJET_SEND_EMAIL Function Documentation for Orchestration Agents

## Function Overview
**MAILJET_SEND_EMAIL** is an advanced email sending function that enables professional email communications directly from Snowflake Intelligence. Use this function when you need to send notifications, alerts, reports, or any automated communications via email.

## Function Signature
```sql
MAILJET_SEND_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    SUBJECT STRING,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    TEXT_CONTENT STRING DEFAULT '',
    HTML_CONTENT STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
) RETURNS STRING
```

## Parameters

### TO_EMAIL (Required)
- **Type**: STRING
- **Description**: The primary recipient's email address
- **Validation**: Must be valid email format (user@domain.com)
- **Best Practices**: 
  - Ensure recipient has consented to receive emails
  - Verify email address accuracy
  - Use professional, recognizable addresses
- **Examples**: 
  - `"customer@example.com"`
  - `"support@company.com"`
  - `"john.smith@business.org"`

### TO_NAME (Optional)
- **Type**: STRING
- **Default**: '' (empty, uses email address)
- **Description**: Display name for the primary recipient
- **Best Practices**: Use proper names or titles for personalization
- **Examples**:
  - `"John Smith"`
  - `"Customer Support Team"`
  - `"Jane Doe, Manager"`

### FROM_EMAIL (Required)
- **Type**: STRING
- **Description**: The sender's email address
- **Requirements**: Must be from a Mailjet-verified domain
- **Best Practices**:
  - Use professional, recognizable sender addresses
  - Ensure domain is verified with Mailjet
  - Use consistent sender addresses for brand recognition
- **Examples**:
  - `"noreply@company.com"`
  - `"notifications@app.com"`
  - `"support@business.com"`

### FROM_NAME (Optional)
- **Type**: STRING
- **Default**: '' (empty, uses email address)
- **Description**: Display name for the sender
- **Best Practices**: Use recognizable organization or service names
- **Examples**:
  - `"Company Name"`
  - `"Support Team"`
  - `"Notification System"`

### SUBJECT (Required)
- **Type**: STRING
- **Description**: Email subject line
- **Best Practices**:
  - Keep under 50 characters for optimal display
  - Use clear, descriptive language
  - Avoid spam trigger words
  - Include actionable elements when appropriate
- **Examples**:
  - `"Your Report is Ready"`
  - `"Alert: System Status Update"`
  - `"Welcome to Our Service"`

### TEXT_CONTENT (Optional)
- **Type**: STRING
- **Default**: '' (empty)
- **Description**: Plain text version of email content
- **Requirements**: Either text_content or html_content must be provided
- **Best Practices**:
  - Format with proper line breaks
  - Keep readable without HTML formatting
  - Include all important information from HTML version
- **Use Cases**: Email clients that don't support HTML, accessibility

### HTML_CONTENT (Optional)
- **Type**: STRING
- **Default**: '' (empty)
- **Description**: HTML version of email content
- **Requirements**: Either html_content or text_content must be provided
- **Best Practices**:
  - Use responsive design for mobile compatibility
  - Keep HTML simple for email client compatibility
  - Include alt text for images
  - Test across different email clients
- **Features**: Rich formatting, images, links, styling

### CC_EMAILS (Optional)
- **Type**: STRING
- **Default**: '' (empty)
- **Format**: Comma-separated email addresses
- **Description**: Carbon Copy recipients (visible to all recipients)
- **Use Cases**: Transparency, multiple stakeholders, team notifications
- **Examples**:
  - `"manager@company.com,colleague@company.com"`
  - `"team@company.com"`

### BCC_EMAILS (Optional)
- **Type**: STRING
- **Default**: '' (empty)
- **Format**: Comma-separated email addresses
- **Description**: Blind Carbon Copy recipients (hidden from other recipients)
- **Use Cases**: Privacy protection, record keeping, compliance
- **Examples**:
  - `"archive@company.com,compliance@company.com"`
  - `"backup@company.com"`

## Return Value
Returns a JSON string with the following structure:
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

## Usage Examples

### 1. Simple Notification Email
```sql
CALL MAILJET_SEND_EMAIL(
    'customer@example.com',
    'noreply@company.com',
    'Order Confirmation #12345',
    'John Smith',
    'Company Notifications',
    'Thank you for your order. Your order #12345 has been confirmed.',
    '<h2>Order Confirmed!</h2><p>Thank you for your order.</p><p>Order #<strong>12345</strong> has been confirmed.</p>'
);
```

### 2. System Alert with Team Notification
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'admin@company.com',
    FROM_EMAIL => 'alerts@company.com',
    SUBJECT => 'CRITICAL: Database Connection Issue',
    TO_NAME => 'System Administrator',
    FROM_NAME => 'System Monitor',
    TEXT_CONTENT => 'Database connection failure detected. Immediate attention required.',
    HTML_CONTENT => '<h1 style="color: red;">🚨 CRITICAL ALERT</h1><p><strong>Database connection failure</strong> detected.<br>Immediate attention required.</p>',
    CC_EMAILS => 'devops@company.com,manager@company.com'
);
```

### 3. Automated Report Delivery
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'stakeholder@company.com',
    FROM_EMAIL => 'reports@company.com',
    SUBJECT => 'Daily Sales Report - ' || CURRENT_DATE(),
    TO_NAME => 'Business Stakeholder',
    FROM_NAME => 'Automated Reports',
    HTML_CONTENT => '<h1>Daily Sales Report</h1><table border="1"><tr><th>Metric</th><th>Value</th></tr><tr><td>Total Sales</td><td>$12,450</td></tr><tr><td>Orders</td><td>87</td></tr></table>',
    BCC_EMAILS => 'archive@company.com,compliance@company.com'
);
```

### 4. Customer Welcome Email
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'newuser@email.com',
    FROM_EMAIL => 'welcome@company.com',
    SUBJECT => 'Welcome to Our Platform!',
    TO_NAME => 'New User',
    FROM_NAME => 'Welcome Team',
    TEXT_CONTENT => 'Welcome! We are excited to have you join our platform. Click the link to get started: https://app.company.com/onboarding',
    HTML_CONTENT => '<div style="font-family: Arial, sans-serif; max-width: 600px;"><h1 style="color: #007cba;">Welcome!</h1><p>We are <strong>excited</strong> to have you join our platform.</p><a href="https://app.company.com/onboarding" style="background: #007cba; color: white; padding: 12px 24px; text-decoration: none; border-radius: 4px;">Get Started</a></div>'
);
```

### 5. Data Quality Alert
```sql
CALL MAILJET_SEND_EMAIL(
    TO_EMAIL => 'data-team@company.com',
    FROM_EMAIL => 'data-monitor@company.com',
    SUBJECT => 'Data Quality Issue Detected',
    FROM_NAME => 'Data Quality Monitor',
    TEXT_CONTENT => 'Data quality check failed for table SALES_DATA. Missing records detected for the last 2 hours.',
    HTML_CONTENT => '<h2>⚠️ Data Quality Alert</h2><p><strong>Data quality check failed</strong> for table <code>SALES_DATA</code>.</p><p>Missing records detected for the last 2 hours.</p><p>Please investigate immediately.</p>'
);
```

## When to Use This Function

### ✅ Use MAILJET_SEND_EMAIL when:
- Sending automated notifications and alerts
- Delivering reports and data summaries via email
- Customer communications and follow-ups
- System status updates and monitoring alerts
- Transactional emails (confirmations, receipts)
- Welcome emails and onboarding communications
- Data pipeline notifications and error alerts
- Scheduled report distributions

### ❌ Avoid using when:
- Email content contains sensitive personal data without proper authorization
- Sending bulk marketing emails without proper opt-in consent
- The recipient hasn't consented to receive emails
- For testing purposes in production environments
- When real-time communication is required (use instant messaging instead)
- For internal team communication (use collaboration tools)

## Error Handling
The function returns structured error information in JSON format:
```json
{
  "error": "Error description",
  "to": "recipient@example.com",
  "from": "sender@company.com",
  "subject": "Email Subject",
  "status": "error"
}
```

### Common Error Types
- **Missing required parameters**: to_email, from_email, or subject not provided
- **Invalid email format**: Email addresses don't match valid format
- **No content provided**: Neither text_content nor html_content specified
- **Authentication failure**: Mailjet API credentials invalid or expired
- **Domain not verified**: Sender domain not verified with Mailjet
- **Rate limit exceeded**: Too many emails sent in short time period

## Performance Considerations
- Email sending typically takes 1-3 seconds per request
- Results are automatically limited to stay within Snowflake's 16KB return limit
- Large HTML content is automatically truncated if necessary
- Function includes built-in validation and optimization
- External API calls may add latency to response time
- Consider batching multiple emails for high-volume scenarios

## Security & Compliance
- Uses Snowflake's secure secret management for API credentials
- External access is controlled through Snowflake's access integration
- All network communication is encrypted (HTTPS)
- Email addresses are validated for format but not existence
- Supports compliance with email regulations (GDPR, CAN-SPAM)
- No email content is stored or logged by the function

## Best Practices for Agents
1. **Email Validation**: Always validate email addresses before sending
2. **Content Quality**: Provide both HTML and text versions when possible
3. **Subject Lines**: Use clear, descriptive subject lines
4. **Error Handling**: Check return status and handle errors appropriately
5. **Rate Limiting**: Be mindful of sending frequency and volume
6. **Personalization**: Use recipient names when available
7. **Compliance**: Ensure proper consent and include unsubscribe options
8. **Testing**: Test email formatting across different clients
