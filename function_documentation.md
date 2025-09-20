# Mailjet Email Functions Documentation for Orchestration Agents

## Function Suite Overview
The Mailjet email integration provides **four specialized functions** for different email sending scenarios, each optimized for specific use cases and designed for comprehensive email communication needs.

### Available Functions:
1. **MAILJET_SEND_EMAIL** - Comprehensive function supporting both HTML and text content
2. **MAILJET_SEND_TEXT_EMAIL** - Specialized for plain text emails
3. **MAILJET_SEND_HTML_EMAIL** - Specialized for rich HTML emails  
4. **MAILJET_SEND_TEMPLATE_EMAIL** - Specialized for template-based emails

---

## 1. MAILJET_SEND_EMAIL (Comprehensive Function)

### Function Overview
**MAILJET_SEND_EMAIL** is the original comprehensive email sending function that enables professional email communications directly from Snowflake Intelligence. Use this function when you need maximum flexibility with both HTML and text content support.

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
    HTML_CONTENT => '<h1 style="color: red;">CRITICAL ALERT</h1><p><strong>Database connection failure</strong> detected.<br>Immediate attention required.</p>',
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
    HTML_CONTENT => '<h2>Data Quality Alert</h2><p><strong>Data quality check failed</strong> for table <code>SALES_DATA</code>.</p><p>Missing records detected for the last 2 hours.</p><p>Please investigate immediately.</p>'
);
```

## When to Use This Function

### Use MAILJET_SEND_EMAIL when:
- Sending automated notifications and alerts
- Delivering reports and data summaries via email
- Customer communications and follow-ups
- System status updates and monitoring alerts
- Transactional emails (confirmations, receipts)
- Welcome emails and onboarding communications
- Data pipeline notifications and error alerts
- Scheduled report distributions

### Avoid using when:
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

---

## 2. MAILJET_SEND_TEXT_EMAIL (Plain Text Specialist)

### Function Overview
**MAILJET_SEND_TEXT_EMAIL** is specialized for sending clean, accessible plain text emails. Optimized for simple notifications, alerts, and text-only communications with enhanced accessibility support.

### Function Signature
```sql
MAILJET_SEND_TEXT_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    SUBJECT STRING,
    TEXT_CONTENT STRING,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
) RETURNS STRING
```

### Key Features
- **Optimized for accessibility** - Works with all email clients
- **Lightweight and fast** - No HTML processing overhead
- **Clean and simple** - Focus on content, not formatting
- **Required text content** - Ensures you always provide the message

### Usage Examples

#### Simple Alert Notification
```sql
CALL MAILJET_SEND_TEXT_EMAIL(
    'admin@company.com',
    'alerts@company.com',
    'System Alert: High CPU Usage',
    'ALERT: CPU usage has exceeded 90% for the past 5 minutes on server prod-db-01. 
    
Please investigate immediately.

Current CPU: 94%
Server: prod-db-01
Time: 2024-01-15 14:30:00 UTC',
    'System Administrator',
    'Monitoring System'
);
```

#### Data Pipeline Notification
```sql
CALL MAILJET_SEND_TEXT_EMAIL(
    'data-team@company.com',
    'pipeline@company.com',
    'Daily ETL Process Completed',
    'Daily ETL process has completed successfully.

Summary:
- Records processed: 1,234,567
- Duration: 45 minutes
- Status: SUCCESS
- Next run: Tomorrow at 02:00 UTC

No action required.',
    'Data Team',
    'ETL Pipeline'
);
```

### When to Use MAILJET_SEND_TEXT_EMAIL
- System alerts and monitoring notifications
- Simple status updates and confirmations
- Accessibility-first communications
- Email clients with limited HTML support
- Quick, lightweight notifications

---

## 3. MAILJET_SEND_HTML_EMAIL (Rich Content Specialist)

### Function Overview
**MAILJET_SEND_HTML_EMAIL** is specialized for sending visually appealing HTML emails with rich formatting. Designed for newsletters, formatted reports, and professional communications requiring visual elements.

### Function Signature
```sql
MAILJET_SEND_HTML_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    SUBJECT STRING,
    HTML_CONTENT STRING,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    TEXT_CONTENT STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
) RETURNS STRING
```

### Key Features
- **Rich HTML formatting** - Full styling and layout control
- **Optional text fallback** - Recommended for accessibility
- **Professional appearance** - Designed for branded communications
- **Responsive design support** - Works across devices

### Usage Examples

#### Weekly Report Email
```sql
CALL MAILJET_SEND_HTML_EMAIL(
    'stakeholders@company.com',
    'reports@company.com',
    'Weekly Business Report - Week 3',
    '<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <h1 style="color: #0066cc; border-bottom: 2px solid #0066cc;">Weekly Report</h1>
        <table style="width: 100%; border-collapse: collapse; margin: 20px 0;">
            <tr style="background: #f0f8ff;">
                <th style="padding: 10px; border: 1px solid #ddd;">Metric</th>
                <th style="padding: 10px; border: 1px solid #ddd;">This Week</th>
                <th style="padding: 10px; border: 1px solid #ddd;">Change</th>
            </tr>
            <tr>
                <td style="padding: 10px; border: 1px solid #ddd;">Revenue</td>
                <td style="padding: 10px; border: 1px solid #ddd;">$125,450</td>
                <td style="padding: 10px; border: 1px solid #ddd; color: green;">+12%</td>
            </tr>
        </table>
        <p>Best regards,<br><strong>Business Intelligence Team</strong></p>
    </div>',
    'Business Stakeholders',
    'BI Reports',
    'Weekly Report: Revenue $125,450 (+12%), Orders 1,234 (+8%). Full details in HTML version.'
);
```

#### Welcome Email
```sql
CALL MAILJET_SEND_HTML_EMAIL(
    'newuser@email.com',
    'welcome@company.com',
    'Welcome to Our Platform!',
    '<div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background: linear-gradient(135deg, #667eea 0%, #764ba2 100%); color: white; padding: 40px; border-radius: 10px;">
        <h1 style="text-align: center; margin-bottom: 30px;">Welcome Aboard!</h1>
        <p style="font-size: 18px; line-height: 1.6;">We are thrilled to have you join our community!</p>
        <div style="background: rgba(255,255,255,0.1); padding: 20px; border-radius: 5px; margin: 20px 0;">
            <h3>Get Started:</h3>
            <ul>
                <li>Complete your profile</li>
                <li>Explore our features</li>
                <li>Join our community</li>
            </ul>
        </div>
        <div style="text-align: center; margin: 30px 0;">
            <a href="https://app.company.com/onboarding" style="background: #ff6b6b; color: white; padding: 15px 30px; text-decoration: none; border-radius: 25px; font-weight: bold;">Start Your Journey</a>
        </div>
    </div>',
    'New User',
    'Welcome Team',
    'Welcome! We are excited to have you join our platform. Get started at: https://app.company.com/onboarding'
);
```

### When to Use MAILJET_SEND_HTML_EMAIL
- Marketing emails and newsletters
- Formatted reports with tables and charts
- Welcome emails and onboarding
- Branded communications
- Rich content with images and styling

---

## 4. MAILJET_SEND_TEMPLATE_EMAIL (Template Specialist)

### Function Overview
**MAILJET_SEND_TEMPLATE_EMAIL** is specialized for sending emails using predefined Mailjet templates. Ensures consistent branding for automated campaigns and professional communications.

### Function Signature
```sql
MAILJET_SEND_TEMPLATE_EMAIL(
    TO_EMAIL STRING,
    FROM_EMAIL STRING,
    TEMPLATE_ID INTEGER,
    TEMPLATE_VARIABLES OBJECT DEFAULT NULL,
    TO_NAME STRING DEFAULT '',
    FROM_NAME STRING DEFAULT '',
    SUBJECT_OVERRIDE STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
) RETURNS STRING
```

### Key Features
- **Consistent branding** - Uses pre-designed templates
- **Dynamic content** - Populate variables in templates
- **Professional design** - Leverages Mailjet's template system
- **Subject override** - Customize subject while keeping template design
- **Variable substitution** - Pass data to populate template placeholders

### Template Variables
Pass variables using Snowflake's `OBJECT_CONSTRUCT` function:
```sql
OBJECT_CONSTRUCT(
    'name', 'John Smith',
    'company', 'Acme Corp',
    'amount', '$1,234.56',
    'date', '2024-01-15'
)
```

### Usage Examples

#### Order Confirmation Template
```sql
CALL MAILJET_SEND_TEMPLATE_EMAIL(
    'customer@email.com',
    'orders@company.com',
    987654,  -- Your Mailjet template ID
    OBJECT_CONSTRUCT(
        'customer_name', 'John Smith',
        'order_number', 'ORD-12345',
        'order_total', '$299.99',
        'shipping_address', '123 Main St, City, State 12345',
        'estimated_delivery', 'January 20, 2024'
    ),
    'John Smith',
    'Order Processing Team'
);
```

#### Password Reset Template
```sql
CALL MAILJET_SEND_TEMPLATE_EMAIL(
    'user@email.com',
    'security@company.com',
    456789,  -- Password reset template ID
    OBJECT_CONSTRUCT(
        'user_name', 'Jane Doe',
        'reset_link', 'https://app.company.com/reset?token=abc123xyz',
        'expiry_time', '1 hour',
        'support_email', 'support@company.com'
    ),
    'Jane Doe',
    'Security Team',
    'Reset Your Password - Action Required'
);
```

#### Monthly Newsletter Template
```sql
CALL MAILJET_SEND_TEMPLATE_EMAIL(
    'subscriber@email.com',
    'newsletter@company.com',
    111222,  -- Newsletter template ID
    OBJECT_CONSTRUCT(
        'subscriber_name', 'Alex Johnson',
        'month', 'January 2024',
        'featured_article_title', 'Top 10 Data Trends',
        'featured_article_url', 'https://blog.company.com/data-trends-2024',
        'unsubscribe_url', 'https://company.com/unsubscribe?id=abc123'
    ),
    'Alex Johnson',
    'Newsletter Team'
);
```

### Template Setup in Mailjet
1. **Create templates** in your Mailjet dashboard
2. **Define variables** using `{{var:variable_name}}` syntax
3. **Note the template ID** from Mailjet (numeric)
4. **Test templates** before using in production

### When to Use MAILJET_SEND_TEMPLATE_EMAIL
- Consistent branded communications
- Transactional emails (orders, confirmations)
- Automated campaigns and sequences
- Professional newsletters
- Multi-language template support

---

## Function Selection Guide

### Quick Decision Matrix

| Use Case | Recommended Function | Why |
|----------|---------------------|-----|
| System alerts | `MAILJET_SEND_TEXT_EMAIL` | Fast, accessible, lightweight |
| Data reports | `MAILJET_SEND_HTML_EMAIL` | Rich formatting for tables/charts |
| Order confirmations | `MAILJET_SEND_TEMPLATE_EMAIL` | Consistent branding, dynamic data |
| Welcome emails | `MAILJET_SEND_HTML_EMAIL` or `MAILJET_SEND_TEMPLATE_EMAIL` | Rich design or branded templates |
| Simple notifications | `MAILJET_SEND_TEXT_EMAIL` | Clean and simple |
| Marketing emails | `MAILJET_SEND_TEMPLATE_EMAIL` | Professional templates |
| Mixed content needs | `MAILJET_SEND_EMAIL` | Maximum flexibility |

### Performance Characteristics
- **Text emails**: Fastest processing, smallest payload
- **HTML emails**: Medium processing, rich formatting
- **Template emails**: Template lookup overhead, consistent design
- **Comprehensive**: Most flexible, slightly more processing

### Best Practices Summary
1. **Choose the right tool** - Use specialized functions for better performance
2. **Provide fallbacks** - Include text content for HTML emails
3. **Test templates** - Verify template IDs and variables before production
4. **Monitor usage** - Track email delivery and performance
5. **Follow compliance** - Ensure proper consent and unsubscribe options
