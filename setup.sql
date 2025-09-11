-- Setup Instructions for Mailjet Email Custom Tool
-- Execute these commands in your Snowflake environment

-- Adapt your role to Snowflake Intelligence Users if needed
SET MAILJET_API_KEY = '<mailjet API key>';
SET MAILJET_SECRET_KEY = '<mailjet secret key>';
SET SNOWFLAKE_INTELLIGENCE_ROLE = 'PUBLIC';
SET TARGET_DATABASE = 'SNOWFLAKE_INTELLIGENCE';
SET TARGET_SCHEMA = 'TOOLS';


-- 1. Create a database for custom tools (if not exists)
CREATE DATABASE IF NOT EXISTS IDENTIFIER($TARGET_DATABASE);
GRANT USAGE ON DATABASE IDENTIFIER($TARGET_DATABASE) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
USE DATABASE IDENTIFIER($TARGET_DATABASE);

-- 2. Create schema for custom procedures
CREATE SCHEMA IF NOT EXISTS IDENTIFIER($TARGET_SCHEMA);
GRANT USAGE ON SCHEMA IDENTIFIER($TARGET_SCHEMA) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
USE SCHEMA IDENTIFIER($TARGET_SCHEMA);


-- 3. Create Snowflake Secrets for Mailjet API Keys (RECOMMENDED METHOD)

-- Create the API key secret (requires appropriate privileges)
CREATE SECRET IF NOT EXISTS MAILJET_API_KEY
TYPE = GENERIC_STRING
SECRET_STRING = $MAILJET_API_KEY
COMMENT = 'API key for Mailjet email service';

-- Create the secret key secret (requires appropriate privileges)
CREATE SECRET IF NOT EXISTS MAILJET_SECRET_KEY
TYPE = GENERIC_STRING
SECRET_STRING = $MAILJET_SECRET_KEY
COMMENT = 'Secret key for Mailjet email service';

-- Grant access to the secrets to roles that will use the procedure
GRANT USAGE ON SECRET MAILJET_API_KEY TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
GRANT USAGE ON SECRET MAILJET_SECRET_KEY TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- Alternative: If you need to update existing secrets
-- ALTER SECRET MAILJET_API_KEY SET SECRET_STRING = 'your_new_mailjet_api_key_here';
-- ALTER SECRET MAILJET_SECRET_KEY SET SECRET_STRING = 'your_new_mailjet_secret_key_here';

-- 4. Grant PyPI repository access (required for packages)
-- Account administrator must grant this role
GRANT DATABASE ROLE SNOWFLAKE.PYPI_REPOSITORY_USER TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- 5. Create External Access Integration for Mailjet API
CREATE OR REPLACE NETWORK RULE mailjet_network_rule
  MODE = EGRESS
  TYPE = HOST_PORT
  VALUE_LIST = ('api.mailjet.com:443');

CREATE OR REPLACE EXTERNAL ACCESS INTEGRATION MAILJET_ACCESS_INTEGRATION
  ALLOWED_NETWORK_RULES = (mailjet_network_rule)
  ALLOWED_AUTHENTICATION_SECRETS = (MAILJET_API_KEY, MAILJET_SECRET_KEY)
  ENABLED = true
  COMMENT = 'External access integration for Mailjet email API';

-- Grant usage on the integration
GRANT USAGE ON INTEGRATION MAILJET_ACCESS_INTEGRATION TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- 6. Create the stored procedure
-- Note: The procedure includes a SECRETS clause that maps credentials to Mailjet secrets
CREATE OR REPLACE PROCEDURE MAILJET_SEND_EMAIL(
    TO_EMAIL STRING,
    TO_NAME STRING DEFAULT '',
    FROM_EMAIL STRING,
    FROM_NAME STRING DEFAULT '',
    SUBJECT STRING,
    TEXT_CONTENT STRING DEFAULT '',
    HTML_CONTENT STRING DEFAULT '',
    CC_EMAILS STRING DEFAULT '',
    BCC_EMAILS STRING DEFAULT ''
)
RETURNS STRING
LANGUAGE PYTHON
RUNTIME_VERSION = '3.11'
ARTIFACT_REPOSITORY = snowflake.snowpark.pypi_shared_repository
PACKAGES = ('snowflake-snowpark-python','mailjet-rest','snowflake-telemetry-python','opentelemetry-api')
EXTERNAL_ACCESS_INTEGRATIONS = (MAILJET_ACCESS_INTEGRATION)
SECRETS = ('mailjet_api_key' = MAILJET_API_KEY, 'mailjet_secret_key' = MAILJET_SECRET_KEY)
HANDLER = 'send_email'
COMMENT = 'Advanced email sending function using Mailjet API. Sends professional emails with support for HTML/text content, multiple recipients (CC/BCC), and comprehensive delivery tracking. Perfect for notifications, alerts, reports, and automated communications from Snowflake Intelligence agents. Provides detailed delivery status and error handling with structured JSON responses optimized for AI consumption.'
AS
$$
import json
from mailjet_rest import Client
import _snowflake
from snowflake import telemetry
from opentelemetry import trace
import re

def send_email(to_email, to_name='', from_email='', from_name='', subject='', text_content='', html_content='', cc_emails='', bcc_emails=''):
    """
    Sends email using Mailjet API with comprehensive error handling and tracking.
    
    Args:
        to_email (str): Primary recipient email address (required)
        to_name (str): Name of primary recipient (optional)
        from_email (str): Sender email address (required)
        from_name (str): Name of sender (optional)
        subject (str): Email subject line (required)
        text_content (str): Plain text email content (optional if html_content provided)
        html_content (str): HTML email content (optional if text_content provided)
        cc_emails (str): Comma-separated CC email addresses (optional)
        bcc_emails (str): Comma-separated BCC email addresses (optional)
    
    Returns:
        str: JSON string containing send status and details, limited to 16KB for Snowflake Intelligence
    """
    
    # Set essential span attributes for tracking
    telemetry.set_span_attribute("mailjet.email.to", to_email[:50])  # Truncate for privacy
    telemetry.set_span_attribute("mailjet.email.from", from_email[:50])
    telemetry.set_span_attribute("mailjet.email.subject", subject[:100])
    telemetry.set_span_attribute("mailjet.procedure.status", "started")
    
    try:
        # Validate required parameters
        if not to_email or not from_email or not subject:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_missing_params")
            return json.dumps({
                "error": "Missing required parameters: to_email, from_email, and subject are required",
                "status": "error",
                "help": "Ensure all required parameters are provided"
            })
        
        # Validate email format
        email_pattern = r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'
        if not re.match(email_pattern, to_email):
            telemetry.set_span_attribute("mailjet.procedure.status", "error_invalid_email")
            return json.dumps({
                "error": f"Invalid email format: {to_email}",
                "status": "error"
            })
        
        if not re.match(email_pattern, from_email):
            telemetry.set_span_attribute("mailjet.procedure.status", "error_invalid_sender")
            return json.dumps({
                "error": f"Invalid sender email format: {from_email}",
                "status": "error"
            })
        
        # Validate content
        if not text_content and not html_content:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_no_content")
            return json.dumps({
                "error": "Either text_content or html_content must be provided",
                "status": "error"
            })
        
        # Initialize Mailjet Client using Snowflake Secrets
        try:
            api_key = _snowflake.get_generic_secret_string('mailjet_api_key')
            secret_key = _snowflake.get_generic_secret_string('mailjet_secret_key')
        except Exception as secret_error:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_secret_retrieval")
            return json.dumps({
                "error": f"Failed to retrieve Mailjet credentials from Snowflake Secrets: {str(secret_error)}",
                "status": "error",
                "help": "Ensure the MAILJET_API_KEY and MAILJET_SECRET_KEY secrets exist and are mapped correctly"
            })
        
        if not api_key or not secret_key:
            telemetry.set_span_attribute("mailjet.procedure.status", "error_empty_credentials")
            return json.dumps({
                "error": "Mailjet credentials not found in Snowflake Secrets",
                "status": "error",
                "help": "Create the secrets using: CREATE SECRET MAILJET_API_KEY TYPE = GENERIC_STRING SECRET_STRING = 'your_api_key'"
            })
        
        # Initialize Mailjet client
        mailjet = Client(auth=(api_key, secret_key), version='v3.1')
        
        # Parse additional recipients
        def parse_email_list(email_string):
            if not email_string or not email_string.strip():
                return []
            emails = [email.strip() for email in email_string.split(',') if email.strip()]
            # Validate each email
            valid_emails = []
            for email in emails:
                if re.match(email_pattern, email):
                    valid_emails.append({"Email": email})
                else:
                    telemetry.set_span_attribute("mailjet.warning.invalid_cc_bcc", email)
            return valid_emails
        
        cc_list = parse_email_list(cc_emails)
        bcc_list = parse_email_list(bcc_emails)
        
        # Prepare email data
        email_data = {
            'Messages': [
                {
                    "From": {
                        "Email": from_email,
                        "Name": from_name if from_name else from_email
                    },
                    "To": [
                        {
                            "Email": to_email,
                            "Name": to_name if to_name else to_email
                        }
                    ],
                    "Subject": subject
                }
            ]
        }
        
        # Add content
        message = email_data['Messages'][0]
        if text_content:
            message["TextPart"] = text_content
        if html_content:
            message["HTMLPart"] = html_content
        
        # Add CC/BCC if provided
        if cc_list:
            message["Cc"] = cc_list
            telemetry.set_span_attribute("mailjet.email.cc_count", len(cc_list))
        
        if bcc_list:
            message["Bcc"] = bcc_list
            telemetry.set_span_attribute("mailjet.email.bcc_count", len(bcc_list))
        
        # Send email within a custom span for precise timing
        tracer = trace.get_tracer("mailjet.send.tracer")
        
        with tracer.start_as_current_span("mailjet_api_send") as send_span:
            try:
                # Essential custom span attributes
                send_span.set_attribute("email.to", to_email[:50])
                send_span.set_attribute("email.subject", subject[:100])
                send_span.set_attribute("email.has_html", bool(html_content))
                send_span.set_attribute("email.has_text", bool(text_content))
                
                # Execute the actual send
                result = mailjet.send.create(data=email_data)
                
                # Set result attributes on custom span
                send_span.set_attribute("send.status_code", result.status_code)
                send_span.set_attribute("send.success", result.status_code == 200)
                
                if result.status_code != 200:
                    send_span.set_attribute("send.error_response", str(result.json())[:200])
                    raise Exception(f"Mailjet API error: {result.status_code} - {result.json()}")
                
            except Exception as send_error:
                # Handle errors within the custom span
                send_span.set_attribute("send.success", False)
                send_span.set_attribute("send.error_type", type(send_error).__name__)
                # Re-raise the exception to be handled by the outer try-catch
                raise
        
        # Process successful response
        response_data = result.json()
        telemetry.set_span_attribute("mailjet.send.message_count", len(response_data.get('Messages', [])))
        
        # Format response for Snowflake Intelligence
        formatted_response = {
            "status": "success",
            "message_id": None,
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "delivery_status": "sent",
            "timestamp": None,
            "details": {}
        }
        
        # Extract message details
        if response_data.get('Messages') and len(response_data['Messages']) > 0:
            message_info = response_data['Messages'][0]
            formatted_response["message_id"] = message_info.get('To', [{}])[0].get('MessageID')
            formatted_response["delivery_status"] = message_info.get('Status', 'sent')
            
            # Add recipient details
            if message_info.get('To'):
                formatted_response["details"]["recipients"] = len(message_info['To'])
            if cc_list:
                formatted_response["details"]["cc_count"] = len(cc_list)
            if bcc_list:
                formatted_response["details"]["bcc_count"] = len(bcc_list)
        
        # Ensure response stays within size limits
        max_size = 16384  # 16KB
        response_json = json.dumps(formatted_response, ensure_ascii=False)
        
        if len(response_json) > max_size:
            # Truncate details if response is too large
            formatted_response["details"] = {"note": "Details truncated for size limit"}
            response_json = json.dumps(formatted_response, ensure_ascii=False)
        
        # Final success tracking
        telemetry.set_span_attribute("mailjet.procedure.status", "success")
        telemetry.set_span_attribute("mailjet.response.size", len(response_json))
        
        return response_json
        
    except Exception as e:
        # Error tracking
        telemetry.set_span_attribute("mailjet.procedure.status", "error")
        telemetry.set_span_attribute("mailjet.error.type", type(e).__name__)
        
        # Return error information in a structured format
        error_response = {
            "error": str(e),
            "to": to_email,
            "from": from_email,
            "subject": subject,
            "status": "error"
        }
        return json.dumps(error_response)
$$;

-- Grant usage on the specific procedure
GRANT USAGE ON PROCEDURE SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_EMAIL(STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING, STRING) TO ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);

-- 9. Test the procedure
USE ROLE IDENTIFIER($SNOWFLAKE_INTELLIGENCE_ROLE);
CALL SNOWFLAKE_INTELLIGENCE.TOOLS.MAILJET_SEND_EMAIL(
    'test@example.com',
    'Test Recipient',
    'noreply@yourcompany.com',
    'Snowflake Intelligence',
    'Test Email from Snowflake',
    'This is a test email sent from Snowflake Intelligence using the Mailjet custom tool.',
    '<h1>Test Email</h1><p>This is a <strong>test email</strong> sent from Snowflake Intelligence using the Mailjet custom tool.</p>'
)
->> 
WITH rs AS (
    SELECT parse_json($1) AS J FROM $1
)
SELECT
    rs.j:"status"::string AS status,
    rs.j:"message_id"::string AS message_id,
    rs.j:"to"::string AS recipient,
    rs.j:"from"::string AS sender,
    rs.j:"subject"::string AS subject,
    rs.j:"delivery_status"::string AS delivery_status,
    rs.j:"details" AS details
FROM rs;
